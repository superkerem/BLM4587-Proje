import '../core/constants/api_constants.dart';
import '../models/yonetim.dart';
import 'oturum_servisi.dart';

class MasaYonetimiServisi {
  MasaYonetimiServisi._();

  static Future<List<YonetimMasasi>> listele() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.yonetimKutuphaneMasalari) as List<dynamic>;
    return liste.map((e) => YonetimMasasi.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<YonetimMasasi> ekle(Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.post(ApiSabitleri.yonetimKutuphaneMasalari, govde);
    return YonetimMasasi.fromJson(json as Map<String, dynamic>);
  }

  static Future<MasaIslemSonucu> guncelle(int id, Map<String, dynamic> govde) async {
    final json = await OturumServisi.ornek.api.put('${ApiSabitleri.yonetimKutuphaneMasalari}/$id', govde);
    return MasaIslemSonucu.fromJson(json as Map<String, dynamic>);
  }

  static Future<MasaIslemSonucu> durumDegistir(int id, bool aktifMi) async {
    final json = await OturumServisi.ornek.api.put(
      '${ApiSabitleri.yonetimKutuphaneMasalari}/$id/durum',
      {'aktifMi': aktifMi},
    );
    return MasaIslemSonucu.fromJson(json as Map<String, dynamic>);
  }

  static Map<String, dynamic> govdeOlustur({
    required String masaNo,
    required int kat,
    required int kapasite,
    required bool prizVarMi,
    required bool aktifMi,
  }) =>
      {
        'masaNo': masaNo.trim(),
        'kat': kat,
        'kapasite': kapasite,
        'prizVarMi': prizVarMi,
        'aktifMi': aktifMi,
      };
}
