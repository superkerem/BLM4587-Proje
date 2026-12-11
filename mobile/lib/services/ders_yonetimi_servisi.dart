import '../core/constants/api_constants.dart';
import '../core/turkiye_saati.dart';
import '../models/yonetim.dart';
import 'oturum_servisi.dart';

class DersYonetimiServisi {
  DersYonetimiServisi._();

  static Future<List<YonetimDersi>> listele({int? gun, int? derslikId}) async {
    final parametreler = <String, String>{
      if (gun != null) 'gun': '$gun',
      if (derslikId != null) 'derslikId': '$derslikId',
    };
    final sorgu = parametreler.isEmpty ? '' : '?${Uri(queryParameters: parametreler).query}';
    final liste = await OturumServisi.ornek.api.get('${ApiSabitleri.yonetimDersler}$sorgu') as List<dynamic>;
    return liste.map((e) => YonetimDersi.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<DersSecenekleri> secenekler() async {
    final json = await OturumServisi.ornek.api.get(ApiSabitleri.yonetimDersSecenekleri);
    return DersSecenekleri.fromJson(json as Map<String, dynamic>);
  }

  static Future<YonetimDersi> getir(int id) async {
    final json = await OturumServisi.ornek.api.get('${ApiSabitleri.yonetimDersler}/$id');
    return YonetimDersi.fromJson(json as Map<String, dynamic>);
  }

  static Future<YonetimDersi> ekle(Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.post(ApiSabitleri.yonetimDersler, govde);
    return YonetimDersi.fromJson(json as Map<String, dynamic>);
  }

  static Future<YonetimDersi> guncelle(int id, Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.put('${ApiSabitleri.yonetimDersler}/$id', govde);
    return YonetimDersi.fromJson(json as Map<String, dynamic>);
  }

  static Future<void> sil(int id) async {
    await OturumServisi.ornek.api.delete('${ApiSabitleri.yonetimDersler}/$id');
  }

  static Map<String, dynamic> govdeOlustur({
    required String kod,
    required String dersAdi,
    required bool labMi,
    required String grup,
    required int? gun,
    required int? baslangic,
    required int? bitis,
    required int? derslikId,
    required int? akademisyenId,
  }) =>
      {
        'kod': kod.trim().toUpperCase(),
        'dersAdi': dersAdi.trim(),
        'labMi': labMi,
        'grup': grup.trim(),
        'gun': gun ?? 0,
        'baslangic': baslangic == null ? '' : TurkiyeSaati.saatMetni(baslangic),
        'bitis': bitis == null ? '' : TurkiyeSaati.saatMetni(bitis),
        'derslikId': derslikId,
        'akademisyenId': akademisyenId,
      };
}
