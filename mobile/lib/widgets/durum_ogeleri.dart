import 'package:flutter/material.dart';

import '../services/api_istemcisi.dart';
import 'panel_ogeleri.dart';

// Tüm sayfa yüklenirken ortada dönen gösterge.
class YukleniyorGostergesi extends StatelessWidget {
  const YukleniyorGostergesi({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(semanticsLabel: 'Yükleniyor'));
  }
}

// Sayfanın bir bölümü yüklenirken kart içinde aynı gösterge.
class YukleniyorKarti extends StatelessWidget {
  const YukleniyorKarti({super.key});

  @override
  Widget build(BuildContext context) {
    return const PanelKart(
      child: Center(child: CircularProgressIndicator(semanticsLabel: 'Yükleniyor')),
    );
  }
}

// Kullanıcıya gösterilecek hata metni. Beklenmeyen (kod kaynaklı) hatalar ayrıntısız gösterilir.
String hataMesaji(Object hata) {
  if (hata is ApiHatasi) return hata.mesaj;
  return 'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.';
}

IconData _hataSimgesi(Object hata) {
  if (hata is! ApiHatasi) return Icons.error_outline;
  return switch (hata.tur) {
    HataTuru.internetYok => Icons.wifi_off,
    HataTuru.sunucuKapali => Icons.cloud_off,
    HataTuru.zamanAsimi => Icons.hourglass_empty,
    HataTuru.sunucu => hata.erisimEngellendi ? Icons.lock_outline : Icons.error_outline,
  };
}

// Tüm ekranlarda veri yüklenemediğinde aynı görünüm: hatanın türüne göre simge + mesaj + "Tekrar Dene".
class HataDurumu extends StatelessWidget {
  const HataDurumu({super.key, required this.hata, required this.baslik, this.tekrarDene});

  final Object hata;
  final String baslik;
  final VoidCallback? tekrarDene;

  @override
  Widget build(BuildContext context) {
    return BosDurum(
      ikon: _hataSimgesi(hata),
      baslik: baslik,
      aciklama: hataMesaji(hata),
      dugmeMetni: tekrarDene == null ? null : 'Tekrar Dene',
      dugmeyeBasilinca: tekrarDene,
    );
  }
}
