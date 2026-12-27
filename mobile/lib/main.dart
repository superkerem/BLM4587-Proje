import 'dart:async';

import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'models/duyuru.dart';
import 'models/etkinlik.dart';
import 'models/kayip_esya.dart';
import 'models/yemekhane.dart';
import 'models/yonetim.dart';
import 'screens/ana_sayfa.dart';
import 'screens/erisim_engellendi_ekrani.dart';
import 'screens/giris_ekrani.dart';
import 'screens/kampus/derslik_bul_ekrani.dart';
import 'screens/kampus/etkinlik_detay_ekrani.dart';
import 'screens/kampus/etkinlikler_ekrani.dart';
import 'screens/kampus/harita_ekrani.dart';
import 'screens/kampus/kayip_esya_detay_ekrani.dart';
import 'screens/kampus/kayip_esya_ekrani.dart';
import 'screens/kampus/kayip_esya_form_ekrani.dart';
import 'screens/kampus/kutuphane_ekrani.dart';
import 'screens/kampus/ring_ekrani.dart';
import 'screens/kampus/yemekhane_ekrani.dart';
import 'screens/kayit_ekrani.dart';
import 'screens/profil_ekrani.dart';
import 'screens/sunucu_ayari_ekrani.dart';
import 'screens/yonetim/duyuru_form_ekrani.dart';
import 'screens/yonetim/ders_form_ekrani.dart';
import 'screens/yonetim/dersler_ekrani.dart';
import 'screens/yonetim/duyurular_ekrani.dart';
import 'screens/yonetim/etkinlik_form_ekrani.dart';
import 'screens/yonetim/etkinlikler_ekrani.dart';
import 'screens/yonetim/kantin_menusu_ekrani.dart';
import 'screens/yonetim/kantin_urunu_form_ekrani.dart';
import 'screens/yonetim/kullanicilar_ekrani.dart';
import 'screens/yonetim/masa_form_ekrani.dart';
import 'screens/yonetim/masalar_ekrani.dart';
import 'screens/yonetim/sinav_form_ekrani.dart';
import 'screens/yonetim/sinavlar_ekrani.dart';
import 'screens/yonetim/yemek_menusu_ekrani.dart';
import 'services/oturum_servisi.dart';
import 'services/sunucu_ayari.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SunucuAyari.yukle();
  await OturumServisi.ornek.oturumuYukle();
  runApp(const KampusPortaliApp());
  unawaited(OturumServisi.ornek.oturumuDogrula());
}

class KampusPortaliApp extends StatefulWidget {
  const KampusPortaliApp({super.key});

  @override
  State<KampusPortaliApp> createState() => _KampusPortaliAppState();
}

class _KampusPortaliAppState extends State<KampusPortaliApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _mesajKey = GlobalKey<ScaffoldMessengerState>();
  final _oturum = OturumServisi.ornek;
  late bool _girisYapildi = _oturum.girisYapildi;

  @override
  void initState() {
    super.initState();
    _oturum.addListener(_oturumDegisti);
  }

  @override
  void dispose() {
    _oturum.removeListener(_oturumDegisti);
    super.dispose();
  }

  void _oturumDegisti() {
    if (_girisYapildi != _oturum.girisYapildi) {
      _girisYapildi = _oturum.girisYapildi;
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    }

    // 401 ile oturum kapandıysa kullanıcıya neden giriş ekranına döndüğü söylenir.
    final mesaj = _oturum.cikisMesajiniAl();
    if (mesaj != null) {
      _mesajKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(mesaj), behavior: SnackBarBehavior.floating));
    }
  }

  Route<dynamic> _rotaOlustur(RouteSettings ayarlar) {
    final ad = ayarlar.name ?? '/';
    Widget ekran;

    if (ad.startsWith('/yonetim')) {
      if (!_oturum.girisYapildi) {
        ekran = const GirisEkrani();
      } else if (!_oturum.yoneticiMi) {
        ekran = const ErisimEngellendiEkrani();
      } else {
        ekran = switch (ad) {
          '/yonetim/kullanicilar' => const KullanicilarEkrani(),
          '/yonetim/duyurular' => const DuyurularEkrani(),
          '/yonetim/duyuru-form' => DuyuruFormEkrani(
              duyuru: ayarlar.arguments is Duyuru ? ayarlar.arguments as Duyuru : null,
            ),
          '/yonetim/etkinlikler' => const EtkinlikYonetimiEkrani(),
          '/yonetim/etkinlik-form' => EtkinlikFormEkrani(
              etkinlik: ayarlar.arguments is Etkinlik ? ayarlar.arguments as Etkinlik : null,
            ),
          '/yonetim/sinavlar' => const SinavlarEkrani(),
          '/yonetim/sinav-form' => SinavFormEkrani(
              sinavId: ayarlar.arguments is int ? ayarlar.arguments as int : null,
            ),
          '/yonetim/dersler' => const DerslerEkrani(),
          '/yonetim/ders-form' => DersFormEkrani(
              ders: ayarlar.arguments is YonetimDersi ? ayarlar.arguments as YonetimDersi : null,
            ),
          '/yonetim/masalar' => const MasalarEkrani(),
          '/yonetim/masa-form' => MasaFormEkrani(
              masa: ayarlar.arguments is YonetimMasasi ? ayarlar.arguments as YonetimMasasi : null,
            ),
          '/yonetim/yemek-menusu' => const YemekMenusuEkrani(),
          '/yonetim/kantin-menusu' => const KantinMenusuEkrani(),
          '/yonetim/kantin-urunu-form' => KantinUrunuFormEkrani(
              urun: ayarlar.arguments is KantinUrunu ? ayarlar.arguments as KantinUrunu : null,
              mekanId: ayarlar.arguments is int ? ayarlar.arguments as int : null,
            ),
          _ => const ErisimEngellendiEkrani(),
        };
      }
    } else if (ad.startsWith('/kampus')) {
      if (!_oturum.girisYapildi) {
        ekran = const GirisEkrani();
      } else {
        ekran = switch (ad) {
          '/kampus/harita' => HaritaEkrani(seciliMekanId: ayarlar.arguments is int ? ayarlar.arguments as int : null),
          '/kampus/ring' => RingEkrani(seciliHatId: ayarlar.arguments is int ? ayarlar.arguments as int : null),
          '/kampus/derslik-bul' => const DerslikBulEkrani(),
          '/kampus/kutuphane' => const KutuphaneEkrani(),
          '/kampus/yemekhane' => const YemekhaneEkrani(),
          '/kampus/etkinlikler' => const EtkinliklerEkrani(),
          '/kampus/etkinlikler/detay' => switch (ayarlar.arguments) {
              final Etkinlik etkinlik => EtkinlikDetayEkrani(etkinlik: etkinlik),
              _ => const EtkinliklerEkrani(),
            },
          '/kampus/kayip-esya' => const KayipEsyaEkrani(),
          '/kampus/kayip-esya/detay' => switch (ayarlar.arguments) {
              final KayipEsya esya => KayipEsyaDetayEkrani(esya: esya),
              _ => const KayipEsyaEkrani(),
            },
          '/kampus/kayip-esya/form' => KayipEsyaFormEkrani(
              esya: ayarlar.arguments is KayipEsya ? ayarlar.arguments as KayipEsya : null,
            ),
          _ => const AnaSayfa(),
        };
      }
    } else {
      ekran = switch (ad) {
        '/kayit' => const KayitEkrani(),
        '/profil' => _oturum.girisYapildi ? const ProfilEkrani() : const GirisEkrani(),
        '/ayarlar/sunucu' => const SunucuAyariEkrani(),
        '/erisim-engellendi' => const ErisimEngellendiEkrani(),
        _ => _oturum.girisYapildi ? const AnaSayfa() : const GirisEkrani(),
      };
    }

    return MaterialPageRoute(builder: (_) => ekran, settings: ayarlar);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AÜ Hub Mobil',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _mesajKey,
      theme: Tema.acik,
      home: ListenableBuilder(
        listenable: _oturum,
        builder: (context, _) => _oturum.girisYapildi ? const AnaSayfa() : const GirisEkrani(),
      ),
      onGenerateRoute: _rotaOlustur,
    );
  }
}
