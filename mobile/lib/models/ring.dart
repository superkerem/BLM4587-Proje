import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:latlong2/latlong.dart';

import '../core/turkiye_saati.dart';

enum RingGunu {
  haftaIci('hafta-ici', 'Hafta İçi'),
  cumartesi('cumartesi', 'Cumartesi'),
  pazar('pazar', 'Pazar');

  const RingGunu(this.apiDegeri, this.etiket);

  final String apiDegeri;
  final String etiket;

  static RingGunu tarihten(DateTime tarih) => switch (tarih.weekday) {
        DateTime.saturday => cumartesi,
        DateTime.sunday => pazar,
        _ => haftaIci,
      };

  static RingGunu bugun() => tarihten(TurkiyeSaati.simdi());
}

String ringSaatMetni(int dakika) => TurkiyeSaati.saatMetni(dakika % (24 * 60));

String kalanSureMetni(int dakika) {
  if (dakika <= 0) return 'Şimdi';
  if (dakika < 60) return '$dakika dk sonra';
  final saat = dakika ~/ 60;
  final kalan = dakika % 60;
  return kalan == 0 ? '$saat sa sonra' : '$saat sa $kalan dk sonra';
}

Color renkCoz(String? metin) {
  final hex = (metin ?? '').replaceFirst('#', '');
  final deger = int.tryParse(hex, radix: 16);
  if (hex.length != 6 || deger == null) return const Color(0xFF0E4A87);
  return Color(0xFF000000 | deger);
}

List<LatLng> polylineCoz(String metin) {
  final noktalar = <LatLng>[];
  var i = 0;
  var enlem = 0;
  var boylam = 0;

  int degerOku() {
    var sonuc = 0;
    var kaydirma = 0;
    int bayt;
    do {
      bayt = metin.codeUnitAt(i++) - 63;
      sonuc += (bayt % 32) * math.pow(2, kaydirma).toInt();
      kaydirma += 5;
    } while (bayt >= 0x20 && i < metin.length);
    final yarim = sonuc ~/ 2;
    return sonuc.isOdd ? -yarim - 1 : yarim;
  }

  while (i < metin.length) {
    enlem += degerOku();
    if (i >= metin.length) break;
    boylam += degerOku();
    noktalar.add(LatLng(enlem / 1e5, boylam / 1e5));
  }
  return noktalar;
}

Map<String, List<LatLng>> guzergahlariCoz(String dosya) {
  final sonuc = <String, List<LatLng>>{};
  for (final satir in dosya.split('\n')) {
    final temiz = satir.trimRight();
    final sekme = temiz.indexOf('\t');
    if (sekme <= 0) continue;
    final noktalar = polylineCoz(temiz.substring(sekme + 1));
    final gecerli = noktalar.every((n) => n.latitude.abs() <= 90 && n.longitude.abs() <= 180);
    if (noktalar.length >= 2 && gecerli) sonuc[temiz.substring(0, sekme)] = noktalar;
  }
  return sonuc;
}

class RingDuragi {
  const RingDuragi({
    required this.id,
    required this.sira,
    required this.ad,
    required this.konum,
    required this.dakikaFarki,
    required this.kampus,
    this.durakNo,
  });

  final int id;
  final int sira;
  final String ad;
  final int? durakNo;
  final LatLng konum;
  final int dakikaFarki;
  final bool kampus;

  String get kisaAd {
    final no = durakNo;
    if (no == null) return ad;
    final ek = ' ($no)';
    return ad.endsWith(ek) ? ad.substring(0, ad.length - ek.length) : ad;
  }

  factory RingDuragi.fromJson(Map<String, dynamic> json) => RingDuragi(
        id: json['id'] as int,
        sira: json['sira'] as int? ?? 0,
        ad: json['ad'] as String? ?? '',
        durakNo: json['durakNo'] as int?,
        konum: LatLng((json['enlem'] as num).toDouble(), (json['boylam'] as num).toDouble()),
        dakikaFarki: json['dakikaFarki'] as int? ?? 0,
        kampus: json['kampus'] as bool? ?? false,
      );
}

class RingHatti {
  const RingHatti({
    required this.id,
    required this.ad,
    required this.kod,
    required this.yon,
    required this.renk,
    required this.duraklar,
    required this.kalkislar,
    this.aciklama,
    this.km,
    this.dakika,
  });

  final int id;
  final String ad;
  final String kod;
  final String yon;
  final Color renk;
  final String? aciklama;
  final int? km;
  final int? dakika;
  final List<RingDuragi> duraklar;
  final Map<RingGunu, List<int>> kalkislar;

  String get grup => kod.split('-').first;

  RingDuragi? get ilkKampusDuragi {
    for (final durak in duraklar) {
      if (durak.kampus) return durak;
    }
    return null;
  }

  List<RingDuragi> get kampusDuraklari => duraklar.where((d) => d.kampus).toList();

  List<int> gununKalkislari(RingGunu gun) => kalkislar[gun] ?? const [];

  int? siradakiVaris(RingDuragi durak, int simdi, RingGunu gun) {
    for (final kalkis in gununKalkislari(gun)) {
      final varis = kalkis + durak.dakikaFarki;
      if (varis >= simdi) return varis;
    }
    return null;
  }

  static List<int> _dakikalar(dynamic liste) => (liste as List<dynamic>? ?? [])
      .map((e) => TurkiyeSaati.dakikayaCevir(e as String))
      .toList()
    ..sort();

  factory RingHatti.fromJson(Map<String, dynamic> json) {
    final kalkislar = json['kalkislar'] as Map<String, dynamic>? ?? const {};
    return RingHatti(
      id: json['id'] as int,
      ad: json['ad'] as String? ?? '',
      kod: json['kod'] as String? ?? '',
      yon: json['yon'] as String? ?? '',
      renk: renkCoz(json['renk'] as String?),
      aciklama: json['aciklama'] as String?,
      km: json['km'] as int?,
      dakika: json['dakika'] as int?,
      duraklar: (json['duraklar'] as List<dynamic>? ?? [])
          .map((e) => RingDuragi.fromJson(e as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.sira.compareTo(b.sira)),
      kalkislar: {
        RingGunu.haftaIci: _dakikalar(kalkislar['haftaIci']),
        RingGunu.cumartesi: _dakikalar(kalkislar['cumartesi']),
        RingGunu.pazar: _dakikalar(kalkislar['pazar']),
      },
    );
  }
}

class KampusKalkisi {
  const KampusKalkisi({required this.hat, required this.durak, required this.varis});

  final RingHatti hat;
  final RingDuragi durak;
  final int varis;
}

List<KampusKalkisi> kampustenSiradakiler(List<RingHatti> hatlar, int simdi, RingGunu gun, {int adet = 8}) {
  final liste = <KampusKalkisi>[];
  for (final hat in hatlar) {
    final durak = hat.ilkKampusDuragi;
    if (durak == null) continue;
    for (final kalkis in hat.gununKalkislari(gun)) {
      final varis = kalkis + durak.dakikaFarki;
      if (varis >= simdi) liste.add(KampusKalkisi(hat: hat, durak: durak, varis: varis));
    }
  }
  liste.sort((a, b) => a.varis.compareTo(b.varis));
  return liste.take(adet).toList();
}

int _grupSirasi(String grup) => int.tryParse(grup) ?? 9999;

List<MapEntry<String, List<RingHatti>>> hatGruplari(List<RingHatti> hatlar) {
  final gruplar = <String, List<RingHatti>>{};
  for (final hat in hatlar) {
    gruplar.putIfAbsent(hat.grup, () => []).add(hat);
  }
  final sirali = gruplar.entries.toList()
    ..sort((a, b) => _grupSirasi(a.key).compareTo(_grupSirasi(b.key)));
  for (final grup in sirali) {
    grup.value.sort((a, b) => a.kod.length != b.kod.length ? a.kod.length.compareTo(b.kod.length) : a.kod.compareTo(b.kod));
  }
  return sirali;
}
