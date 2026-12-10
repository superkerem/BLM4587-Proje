import 'package:flutter/material.dart';

import '../core/roller.dart';
import '../models/kullanici.dart';
import '../services/api_istemcisi.dart';
import '../services/kullanici_servisi.dart';
import '../services/oturum_servisi.dart';
import 'durum_ogeleri.dart';

// Kullanıcılar listesinde her satırın sonundaki "⋮" menüsü: Yönetici yap / Kullanıcı yap.
class RolDegistirDugmesi extends StatefulWidget {
  const RolDegistirDugmesi({super.key, required this.kullanici, required this.degisti});

  final Kullanici kullanici;
  final VoidCallback degisti;

  @override
  State<RolDegistirDugmesi> createState() => _RolDegistirDugmesiState();
}

class _RolDegistirDugmesiState extends State<RolDegistirDugmesi> {
  bool _kaydediliyor = false;

  bool get _kendisiMi => widget.kullanici.id == OturumServisi.ornek.kullanici?.id;

  Future<void> _rolSecildi(String yeniRol) async {
    final k = widget.kullanici;
    final yoneticiYap = yeniRol == Roller.yonetici;

    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(yoneticiYap ? 'Yönetici yapılsın mı?' : 'Yönetici yetkisi kaldırılsın mı?'),
        content: Text(
          yoneticiYap
              ? '${k.adSoyad} yönetim paneline erişebilecek ve içerikleri düzenleyebilecek.'
              : '${k.adSoyad} artık yönetim paneline giremeyecek.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Onayla')),
        ],
      ),
    );
    if (onay != true || !mounted) return;

    setState(() => _kaydediliyor = true);
    final mesajlar = ScaffoldMessenger.of(context);
    try {
      await KullaniciServisi.rolDegistir(k.id, yeniRol);
      mesajlar.showSnackBar(
        SnackBar(
          content: Text(
            '${k.adSoyad} artık ${yoneticiYap ? 'Yönetici' : 'Kullanıcı'}. '
            'Değişiklik, kişi çıkış yapıp tekrar giriş yaptığında geçerli olur.',
          ),
        ),
      );
      widget.degisti();
    } on ApiHatasi catch (hata) {
      mesajlar.showSnackBar(SnackBar(content: Text(hataMesaji(hata))));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_kaydediliyor) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    // Yönetici kendi yetkisini kaldıramaz (API de 400 döner); düğme pasif gösterilir.
    if (_kendisiMi) {
      return const IconButton(
        tooltip: 'Kendi rolünüzü değiştiremezsiniz',
        onPressed: null,
        icon: Icon(Icons.more_vert),
      );
    }

    final yoneticiMi = widget.kullanici.yoneticiMi;
    return PopupMenuButton<String>(
      tooltip: 'Rolü değiştir',
      onSelected: _rolSecildi,
      itemBuilder: (context) => [
        if (yoneticiMi)
          const PopupMenuItem(
            value: Roller.kullanici,
            child: ListTile(
              leading: Icon(Icons.person_outline),
              title: Text('Kullanıcı yap'),
              contentPadding: EdgeInsets.zero,
            ),
          )
        else
          const PopupMenuItem(
            value: Roller.yonetici,
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings_outlined),
              title: Text('Yönetici yap'),
              contentPadding: EdgeInsets.zero,
            ),
          ),
      ],
    );
  }
}
