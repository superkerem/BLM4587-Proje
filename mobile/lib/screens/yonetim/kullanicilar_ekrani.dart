import 'package:flutter/material.dart';

import '../../core/constants/api_constants.dart';
import '../../core/roller.dart';
import '../../core/tema.dart';
import '../../models/kullanici.dart';
import '../../services/api_istemcisi.dart';
import '../../services/oturum_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/rol_degistir_dugmesi.dart';
import '../erisim_engellendi_ekrani.dart';

class KullanicilarEkrani extends StatefulWidget {
  const KullanicilarEkrani({super.key});

  @override
  State<KullanicilarEkrani> createState() => _KullanicilarEkraniState();
}

class _KullanicilarEkraniState extends State<KullanicilarEkrani> {
  late Future<List<Kullanici>> _kullanicilar;

  @override
  void initState() {
    super.initState();
    _kullanicilar = _getir();
  }

  Future<List<Kullanici>> _getir() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.yonetimKullanicilar) as List<dynamic>;
    return liste.map((e) => Kullanici.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _yenile() async {
    if (!mounted) return;
    final yeni = _getir();
    setState(() => _kullanicilar = yeni);
    await yeni.catchError((_) => <Kullanici>[]);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Kullanici>>(
      future: _kullanicilar,
      builder: (context, durum) {
        final hata = durum.error;
        if (hata is ApiHatasi && hata.erisimEngellendi) {
          return const ErisimEngellendiEkrani();
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Yönetim Paneli')),
          body: RefreshIndicator(
            onRefresh: _yenile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                const SayfaBasligi(
                  baslik: 'Yönetim Paneli',
                  aciklama: 'Portal içeriği, kayıtlı kullanıcılar ve rolleri',
                ),
                const _YonetimModulleri(),
                const SizedBox(height: 24),
                const BolumBasligi('Kullanıcılar'),
                _icerik(durum),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _icerik(AsyncSnapshot<List<Kullanici>> durum) {
    final yukleniyor = durum.connectionState != ConnectionState.done;
    if (yukleniyor && !durum.hasData) {
      return const YukleniyorKarti();
    }

    if (!yukleniyor && durum.hasError) {
      return HataDurumu(hata: durum.error!, baslik: 'Kullanıcılar yüklenemedi', tekrarDene: _yenile);
    }

    final kullanicilar = durum.data!;
    if (kullanicilar.isEmpty) {
      return const BosDurum(
        ikon: Icons.people_outline,
        baslik: 'Kayıtlı kullanıcı yok',
        aciklama: 'Kayıt olan kullanıcılar burada listelenecek.',
      );
    }

    return PanelKart(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < kullanicilar.length; i++) ...[
            if (i > 0) const Divider(),
            _KullaniciSatiri(
              key: ValueKey(kullanicilar[i].id),
              kullanici: kullanicilar[i],
              rolDegisti: _yenile,
            ),
          ],
        ],
      ),
    );
  }
}

class _KullaniciSatiri extends StatelessWidget {
  const _KullaniciSatiri({super.key, required this.kullanici, required this.rolDegisti});

  final Kullanici kullanici;
  final VoidCallback rolDegisti;

  @override
  Widget build(BuildContext context) {
    final k = kullanici;
    final t = k.kayitTarihi;
    final kayit = '${t.day.toString().padLeft(2, '0')}.${t.month.toString().padLeft(2, '0')}.${t.year}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: k.yoneticiMi ? Renkler.vurgu : Renkler.arka,
            child: Text(
              k.ad.isEmpty ? '?' : k.ad[0].toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: k.yoneticiMi ? Colors.white : Renkler.yaziSoluk,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k.adSoyad, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  [k.email ?? '', if (k.ogrenciNo != null) 'No: ${k.ogrenciNo}', 'Kayıt: $kayit'].join(' · '),
                  style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Wrap(
            spacing: 4,
            children: [
              for (final rol in k.roller)
                rol == Roller.yonetici ? Rozet.yonetici(metin: rol) : Rozet.kullanici(metin: rol),
            ],
          ),
          RolDegistirDugmesi(kullanici: k, degisti: rolDegisti),
        ],
      ),
    );
  }
}

class _YonetimModulleri extends StatelessWidget {
  const _YonetimModulleri();

  @override
  Widget build(BuildContext context) {
    const kartlar = [
      _ModulKarti(
        ikon: Icons.campaign_outlined,
        baslik: 'Duyuru Yönetimi',
        aciklama: 'Ana sayfadaki duyuruları ekleyin, düzenleyin veya silin.',
        rota: '/yonetim/duyurular',
      ),
      _ModulKarti(
        ikon: Icons.celebration_outlined,
        baslik: 'Etkinlik Yönetimi',
        aciklama: 'Topluluk etkinliklerini tarih, saat ve bina bilgisiyle ekleyin.',
        rota: '/yonetim/etkinlikler',
      ),
      _ModulKarti(
        ikon: Icons.event_note_outlined,
        baslik: 'Sınav Takvimi',
        aciklama: 'Sınavların tarihini, saatini ve dersliklerini girin.',
        rota: '/yonetim/sinavlar',
      ),
      _ModulKarti(
        ikon: Icons.restaurant_menu_outlined,
        baslik: 'Yemek Menüsü',
        aciklama: "SKS'nin aylık öğle ve akşam menüsü Excel dosyalarını yükleyin.",
        rota: '/yonetim/yemek-menusu',
      ),
      _ModulKarti(
        ikon: Icons.storefront_outlined,
        baslik: 'Kantin Menüsü',
        aciklama: 'Kantin ürünlerini ve fiyatlarını ekleyin, düzenleyin veya silin.',
        rota: '/yonetim/kantin-menusu',
      ),
      _ModulKarti(
        ikon: Icons.view_week_outlined,
        baslik: 'Ders Programı',
        aciklama: 'Dersleri derslik ve akademisyen çakışması kontrolüyle ekleyin, düzenleyin veya silin.',
        rota: '/yonetim/dersler',
      ),
      _ModulKarti(
        ikon: Icons.table_restaurant_outlined,
        baslik: 'Kütüphane Masaları',
        aciklama: 'Masaları ekleyin, düzenleyin; bozuk ya da tadilattaki masaları kapatın.',
        rota: '/yonetim/masalar',
      ),
    ];

    return LayoutBuilder(
      builder: (context, kisitlar) {
        if (kisitlar.maxWidth < 520) {
          return Column(
            children: [
              for (var i = 0; i < kartlar.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                kartlar[i],
              ],
            ],
          );
        }

        return Column(
          children: [
            for (var i = 0; i < kartlar.length; i += 2) ...[
              if (i > 0) const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: kartlar[i]),
                    const SizedBox(width: 12),
                    Expanded(child: i + 1 < kartlar.length ? kartlar[i + 1] : const SizedBox.shrink()),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _ModulKarti extends StatelessWidget {
  const _ModulKarti({required this.ikon, required this.baslik, required this.aciklama, required this.rota});

  final IconData ikon;
  final String baslik;
  final String aciklama;
  final String rota;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(context, rota),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Renkler.vurguAcik,
                  borderRadius: BorderRadius.circular(Tema.kose),
                ),
                child: Icon(ikon, color: Renkler.vurgu),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(baslik, style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi)),
                    const SizedBox(height: 2),
                    Text(aciklama, style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Renkler.yaziSoluk),
            ],
          ),
        ),
      ),
    );
  }
}
