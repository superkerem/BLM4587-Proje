import '../core/constants/api_constants.dart';
import '../models/yemekhane.dart';
import 'oturum_servisi.dart';

class YemekhaneServisi {
  YemekhaneServisi._();

  static Future<List<YemekMenusu>> haftalik(DateTime gun, OgunTuru ogun) async {
    final liste = await OturumServisi.ornek.api
        .get('${ApiSabitleri.yemekhaneHaftalik}?tarih=${gunMetni(gun)}&ogun=${ogun.apiDegeri}') as List<dynamic>;
    return liste.map((e) => YemekMenusu.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Kantin>> kantinler() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.kantinler) as List<dynamic>;
    return liste.map((e) => Kantin.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<YemekhaneBinasi>> binalar() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.yemekhaneBinalari) as List<dynamic>;
    return liste.map((e) => YemekhaneBinasi.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<MenuOnizlemesi> menuOnizle({
    required String dosyaAdi,
    required List<int> baytlar,
    required OgunTuru ogun,
  }) async {
    final json = await OturumServisi.ornek.api.dosyaGonder(
      '${ApiSabitleri.yonetimYemekMenuleri}/onizleme',
      alanAdi: 'dosya',
      dosyaAdi: dosyaAdi,
      baytlar: baytlar,
      alanlar: {'ogun': ogun.apiDegeri},
    );
    return MenuOnizlemesi.fromJson(json as Map<String, dynamic>);
  }

  static Future<({int eklenen, int guncellenen})> menuKaydet(OgunTuru ogun, List<MenuOnizlemeSatiri> satirlar) async {
    final json = await OturumServisi.ornek.api.post(ApiSabitleri.yonetimYemekMenuleri, {
      'ogun': ogun.apiDegeri,
      'menuler': [for (final satir in satirlar) satir.toJson()],
    }) as Map<String, dynamic>;
    return (eklenen: json['eklenen'] as int? ?? 0, guncellenen: json['guncellenen'] as int? ?? 0);
  }

  static Future<List<AylikMenuOzeti>> yukluMenuler() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.yonetimYemekMenuleri) as List<dynamic>;
    return liste.map((e) => AylikMenuOzeti.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<int> ayiSil(AylikMenuOzeti ozet) async {
    final json = await OturumServisi.ornek.api.delete(
      '${ApiSabitleri.yonetimYemekMenuleri}?yil=${ozet.yil}&ay=${ozet.ay}&ogun=${ozet.ogun.apiDegeri}',
    ) as Map<String, dynamic>?;
    return json?['silinen'] as int? ?? 0;
  }

  static Map<String, dynamic> urunGovdesi({
    required int? mekanId,
    required UrunKategorisi? kategori,
    required String ad,
    required String fiyat,
    required bool mevcutMu,
  }) =>
      {
        'mekanId': mekanId,
        'kategori': kategori?.apiDegeri ?? '',
        'ad': ad.trim(),
        'fiyat': fiyat.trim(),
        'mevcutMu': mevcutMu,
      };

  static Future<KantinUrunu> urunEkle(Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.post(ApiSabitleri.yonetimKantinUrunleri, govde);
    return KantinUrunu.fromJson(json as Map<String, dynamic>);
  }

  static Future<KantinUrunu> urunGuncelle(int id, Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.put('${ApiSabitleri.yonetimKantinUrunleri}/$id', govde);
    return KantinUrunu.fromJson(json as Map<String, dynamic>);
  }

  static Future<KantinUrunu> durumDegistir(int id) async {
    final json = await OturumServisi.ornek.api.post('${ApiSabitleri.yonetimKantinUrunleri}/$id/durum', {});
    return KantinUrunu.fromJson(json as Map<String, dynamic>);
  }

  static Future<void> urunSil(int id) async {
    await OturumServisi.ornek.api.delete('${ApiSabitleri.yonetimKantinUrunleri}/$id');
  }
}
