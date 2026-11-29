import '../core/tema.dart';

enum OgunTuru {
  ogle('Ogle', 'Öğle'),
  aksam('Aksam', 'Akşam');

  const OgunTuru(this.apiDegeri, this.etiket);

  final String apiDegeri;
  final String etiket;

  static OgunTuru coz(String? deger) => deger == aksam.apiDegeri ? aksam : ogle;
}

enum UrunKategorisi {
  sicakIcecek('SicakIcecek', 'Sıcak İçecekler'),
  sogukIcecek('SogukIcecek', 'Soğuk İçecekler'),
  yiyecek('Yiyecek', 'Yiyecekler'),
  atistirmalik('Atistirmalik', 'Atıştırmalıklar'),
  tatli('Tatli', 'Tatlılar');

  const UrunKategorisi(this.apiDegeri, this.etiket);

  final String apiDegeri;
  final String etiket;

  static UrunKategorisi? coz(String? deger) {
    for (final kategori in values) {
      if (kategori.apiDegeri == deger) return kategori;
    }
    return null;
  }
}

DateTime _gunCoz(String metin) {
  final tarih = DateTime.parse(metin);
  return DateTime(tarih.year, tarih.month, tarih.day);
}

String gunMetni(DateTime gun) =>
    '${gun.year}-${gun.month.toString().padLeft(2, '0')}-${gun.day.toString().padLeft(2, '0')}';

class MenuYemegi {
  const MenuYemegi({required this.etiket, required this.ad, this.kalori});

  final String etiket;
  final String ad;
  final int? kalori;
}

class YemekMenusu {
  const YemekMenusu({
    required this.id,
    required this.tarih,
    required this.ogun,
    required this.corba,
    required this.anaYemek,
    this.corbaKalori,
    this.anaYemekKalori,
    this.yanYemek,
    this.yanYemekKalori,
    this.tatli,
    this.tatliKalori,
    this.vejetaryenSecenek,
    this.kalori,
  });

  final int id;
  final DateTime tarih;
  final OgunTuru ogun;
  final String corba;
  final int? corbaKalori;
  final String anaYemek;
  final int? anaYemekKalori;
  final String? yanYemek;
  final int? yanYemekKalori;
  final String? tatli;
  final int? tatliKalori;
  final String? vejetaryenSecenek;
  final int? kalori;

  List<MenuYemegi> get yemekler => [
        MenuYemegi(etiket: 'Çorba', ad: corba, kalori: corbaKalori),
        MenuYemegi(etiket: 'Ana Yemek', ad: anaYemek, kalori: anaYemekKalori),
        if (yanYemek?.isNotEmpty ?? false) MenuYemegi(etiket: 'Yan Yemek', ad: yanYemek!, kalori: yanYemekKalori),
        if (tatli?.isNotEmpty ?? false) MenuYemegi(etiket: 'Tatlı / Meyve', ad: tatli!, kalori: tatliKalori),
      ];

  factory YemekMenusu.fromJson(Map<String, dynamic> json) => YemekMenusu(
        id: json['id'] as int,
        tarih: _gunCoz(json['tarih'] as String),
        ogun: OgunTuru.coz(json['ogun'] as String?),
        corba: json['corba'] as String? ?? '',
        corbaKalori: json['corbaKalori'] as int?,
        anaYemek: json['anaYemek'] as String? ?? '',
        anaYemekKalori: json['anaYemekKalori'] as int?,
        yanYemek: json['yanYemek'] as String?,
        yanYemekKalori: json['yanYemekKalori'] as int?,
        tatli: json['tatli'] as String?,
        tatliKalori: json['tatliKalori'] as int?,
        vejetaryenSecenek: json['vejetaryenSecenek'] as String?,
        kalori: json['kalori'] as int?,
      );
}

class MenuOnizlemeSatiri {
  const MenuOnizlemeSatiri({
    required this.satir,
    required this.tarih,
    required this.corba,
    required this.anaYemek,
    required this.uyarilar,
    required this.hataliMi,
    required this.mevcutMu,
    required this.varsayilanSecili,
    this.corbaKalori,
    this.anaYemekKalori,
    this.yanYemek,
    this.yanYemekKalori,
    this.tatli,
    this.tatliKalori,
    this.kalori,
  });

  final int satir;
  final DateTime tarih;
  final String corba;
  final int? corbaKalori;
  final String anaYemek;
  final int? anaYemekKalori;
  final String? yanYemek;
  final int? yanYemekKalori;
  final String? tatli;
  final int? tatliKalori;
  final int? kalori;
  final List<String> uyarilar;
  final bool hataliMi;
  final bool mevcutMu;
  final bool varsayilanSecili;

  List<MenuYemegi> get yemekler => [
        if (corba.isNotEmpty) MenuYemegi(etiket: 'Çorba', ad: corba, kalori: corbaKalori),
        if (anaYemek.isNotEmpty) MenuYemegi(etiket: 'Ana Yemek', ad: anaYemek, kalori: anaYemekKalori),
        if (yanYemek?.isNotEmpty ?? false) MenuYemegi(etiket: 'Yan Yemek', ad: yanYemek!, kalori: yanYemekKalori),
        if (tatli?.isNotEmpty ?? false) MenuYemegi(etiket: 'Tatlı', ad: tatli!, kalori: tatliKalori),
      ];

  Map<String, dynamic> toJson() => {
        'tarih': gunMetni(tarih),
        'corba': corba,
        'corbaKalori': corbaKalori,
        'anaYemek': anaYemek,
        'anaYemekKalori': anaYemekKalori,
        'yanYemek': yanYemek,
        'yanYemekKalori': yanYemekKalori,
        'tatli': tatli,
        'tatliKalori': tatliKalori,
        'kalori': kalori,
      };

  factory MenuOnizlemeSatiri.fromJson(Map<String, dynamic> json) => MenuOnizlemeSatiri(
        satir: json['satir'] as int,
        tarih: _gunCoz(json['tarih'] as String),
        corba: json['corba'] as String? ?? '',
        corbaKalori: json['corbaKalori'] as int?,
        anaYemek: json['anaYemek'] as String? ?? '',
        anaYemekKalori: json['anaYemekKalori'] as int?,
        yanYemek: json['yanYemek'] as String?,
        yanYemekKalori: json['yanYemekKalori'] as int?,
        tatli: json['tatli'] as String?,
        tatliKalori: json['tatliKalori'] as int?,
        kalori: json['kalori'] as int?,
        uyarilar: (json['uyarilar'] as List<dynamic>? ?? []).cast<String>(),
        hataliMi: json['hataliMi'] as bool? ?? false,
        mevcutMu: json['mevcutMu'] as bool? ?? false,
        varsayilanSecili: json['varsayilanSecili'] as bool? ?? false,
      );
}

class MenuOnizlemesi {
  const MenuOnizlemesi({required this.baslik, required this.ogun, required this.satirlar});

  final String baslik;
  final OgunTuru ogun;
  final List<MenuOnizlemeSatiri> satirlar;

  factory MenuOnizlemesi.fromJson(Map<String, dynamic> json) => MenuOnizlemesi(
        baslik: json['baslik'] as String? ?? '',
        ogun: OgunTuru.coz(json['ogun'] as String?),
        satirlar: (json['satirlar'] as List<dynamic>? ?? [])
            .map((e) => MenuOnizlemeSatiri.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class AylikMenuOzeti {
  const AylikMenuOzeti({
    required this.yil,
    required this.ay,
    required this.ogun,
    required this.gunSayisi,
    required this.ilkGun,
    required this.sonGun,
  });

  final int yil;
  final int ay;
  final OgunTuru ogun;
  final int gunSayisi;
  final DateTime ilkGun;
  final DateTime sonGun;

  String get ayAdi => '${TurkceTarih.aylar[ay - 1]} $yil';

  factory AylikMenuOzeti.fromJson(Map<String, dynamic> json) => AylikMenuOzeti(
        yil: json['yil'] as int,
        ay: json['ay'] as int,
        ogun: OgunTuru.coz(json['ogun'] as String?),
        gunSayisi: json['gunSayisi'] as int? ?? 0,
        ilkGun: _gunCoz(json['ilkGun'] as String),
        sonGun: _gunCoz(json['sonGun'] as String),
      );
}

class KantinUrunu {
  const KantinUrunu({
    required this.id,
    required this.mekanId,
    required this.ad,
    required this.kategori,
    required this.fiyat,
    required this.mevcutMu,
  });

  final int id;
  final int mekanId;
  final String ad;
  final UrunKategorisi? kategori;
  final double fiyat;
  final bool mevcutMu;

  String get fiyatMetni => '${fiyatGirdisi(fiyat)} ₺';

  static String fiyatGirdisi(double fiyat) => fiyat.toStringAsFixed(2).replaceAll('.', ',');

  factory KantinUrunu.fromJson(Map<String, dynamic> json) => KantinUrunu(
        id: json['id'] as int,
        mekanId: json['mekanId'] as int? ?? 0,
        ad: json['ad'] as String? ?? '',
        kategori: UrunKategorisi.coz(json['kategori'] as String?),
        fiyat: (json['fiyat'] as num? ?? 0).toDouble(),
        mevcutMu: json['mevcutMu'] as bool? ?? true,
      );
}

class Kantin {
  const Kantin({required this.id, required this.ad, required this.urunler});

  final int id;
  final String ad;
  final List<KantinUrunu> urunler;

  List<MapEntry<UrunKategorisi, List<KantinUrunu>>> get kategoriler => [
        for (final kategori in UrunKategorisi.values)
          if (urunler.any((u) => u.kategori == kategori))
            MapEntry(kategori, urunler.where((u) => u.kategori == kategori).toList()),
      ];

  factory Kantin.fromJson(Map<String, dynamic> json) => Kantin(
        id: json['id'] as int,
        ad: json['ad'] as String? ?? 'Kantin',
        urunler: (json['urunler'] as List<dynamic>? ?? [])
            .map((e) => KantinUrunu.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class YemekhaneBinasi {
  const YemekhaneBinasi({required this.id, required this.ad});

  final int id;
  final String ad;

  factory YemekhaneBinasi.fromJson(Map<String, dynamic> json) =>
      YemekhaneBinasi(id: json['id'] as int, ad: json['ad'] as String? ?? 'Yemekhane');
}
