import 'package:flutter/foundation.dart';

class ApiSabitleri {
  ApiSabitleri._();

  // flutter run --dart-define=API_URL=http://192.168.1.20:5135 ile değiştirilebilir.
  static const String _tanimliAdres = String.fromEnvironment('API_URL');

  // Uygulama içindeki "Sunucu Ayarı" ekranından kaydedilen adres; varsa her şeyden önce gelir.
  // Açılışta SunucuAyari.yukle() ile cihazdan okunur.
  static String? kayitliAdres;

  // Ayar yapılmadığında kullanılan adres: önce --dart-define, yoksa platforma göre yerel adres.
  static String get varsayilanAdres {
    if (_tanimliAdres.isNotEmpty) return _tanimliAdres;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5135';
    }
    return 'http://localhost:5135';
  }

  static String get baseUrl => kayitliAdres ?? varsayilanAdres;

  static const String durum = '/api/durum';
  static const String kayit = '/api/hesap/kayit';
  static const String giris = '/api/hesap/giris';
  static const String ben = '/api/hesap/ben';
  static const String profil = '/api/hesap/profil';
  static const String sifreDegistir = '/api/hesap/sifre-degistir';
  static const String yonetimKullanicilar = '/api/yonetim/kullanicilar';
  static String kullaniciRolu(int id) => '/api/yonetim/kullanicilar/$id/rol';
  static const String duyurular = '/api/duyurular';
  static const String kayipEsyalar = '/api/kayip-esyalar';
  static const String mekanlar = '/api/mekanlar';
  static const String dersProgrami = '/api/ders-programi';
  static const String derslerim = '/api/derslerim';
  static const String sinavlar = '/api/sinavlar';
  static const String yonetimSinavlar = '/api/yonetim/sinavlar';
  static const String yonetimDersler = '/api/yonetim/dersler';
  static const String yonetimDersSecenekleri = '/api/yonetim/dersler/secenekler';
  static const String yonetimKutuphaneMasalari = '/api/yonetim/kutuphane-masalari';
  static const String ringHatlari = '/api/ring/hatlar';
  static String ringSeferleri(int hatId) => '/api/ring/hatlar/$hatId/seferler';
  static String ringSiradaki(int durakId) => '/api/ring/duraklar/$durakId/siradaki';
  static const String kutuphaneMasalar = '/api/kutuphane/masalar';
  static const String kutuphaneDoluluk = '/api/kutuphane/doluluk';
  static const String rezervasyonlarim = '/api/kutuphane/rezervasyonlarim';
  static const String rezervasyonlar = '/api/kutuphane/rezervasyonlar';
  static const String yemekhaneMenu = '/api/yemekhane/menu';
  static const String yemekhaneHaftalik = '/api/yemekhane/haftalik';
  static const String kantinler = '/api/yemekhane/kantinler';
  static const String yemekhaneBinalari = '/api/yemekhane/binalar';
  static const String yonetimYemekMenuleri = '/api/yonetim/yemek-menuleri';
  static const String yonetimKantinUrunleri = '/api/yonetim/kantin-urunleri';
  static const String etkinlikler = '/api/etkinlikler';
  static const String etkinlikTopluluklari = '/api/etkinlikler/topluluklar';
  static const String yonetimEtkinlikler = '/api/yonetim/etkinlikler';

  static const Duration zamanAsimi = Duration(seconds: 15);
}
