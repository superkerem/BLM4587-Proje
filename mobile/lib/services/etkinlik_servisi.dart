import '../core/constants/api_constants.dart';
import '../models/etkinlik.dart';
import 'oturum_servisi.dart';

class EtkinlikServisi {
  EtkinlikServisi._();

  // yaklasan: true yaklaşanlar, false geçmişler, null hepsi. topluluk boşsa filtre uygulanmaz.
  static Future<List<Etkinlik>> listele({bool? yaklasan, String? topluluk}) async {
    final parametreler = <String, String>{
      if (yaklasan != null) 'yaklasan': '$yaklasan',
      if (topluluk != null && topluluk.isNotEmpty) 'topluluk': topluluk,
    };
    final sorgu = parametreler.isEmpty ? '' : '?${Uri(queryParameters: parametreler).query}';
    final liste = await OturumServisi.ornek.api.get('${ApiSabitleri.etkinlikler}$sorgu') as List<dynamic>;
    return liste.map((e) => Etkinlik.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Etkinlik> getir(int id) async {
    final json = await OturumServisi.ornek.api.get('${ApiSabitleri.etkinlikler}/$id');
    return Etkinlik.fromJson(json as Map<String, dynamic>);
  }

  static Future<List<String>> topluluklar() async {
    final liste = await OturumServisi.ornek.api.get(ApiSabitleri.etkinlikTopluluklari) as List<dynamic>;
    return liste.cast<String>();
  }

  // Ekleme, güncelleme ve silme sadece Yönetici'ye açık; diğer kullanıcılara API 403 döner.
  static Future<Etkinlik> ekle(Map<String, dynamic> bilgiler) async {
    final json = await OturumServisi.ornek.api.post(ApiSabitleri.yonetimEtkinlikler, bilgiler);
    return Etkinlik.fromJson(json as Map<String, dynamic>);
  }

  static Future<Etkinlik> guncelle(int id, Map<String, dynamic> bilgiler) async {
    final json = await OturumServisi.ornek.api.put('${ApiSabitleri.yonetimEtkinlikler}/$id', bilgiler);
    return Etkinlik.fromJson(json as Map<String, dynamic>);
  }

  static Future<void> sil(int id) async {
    await OturumServisi.ornek.api.delete('${ApiSabitleri.yonetimEtkinlikler}/$id');
  }

  // Form verisini API'nin beklediği EtkinlikIstegi gövdesine çevirir.
  static Map<String, dynamic> govdeOlustur({
    required String baslik,
    required String aciklama,
    required String toplulukAdi,
    required DateTime? tarih,
    required String? saat,
    required String konum,
    required int? mekanId,
  }) {
    return {
      'baslik': baslik.trim(),
      'aciklama': aciklama.trim(),
      'toplulukAdi': toplulukAdi.trim(),
      'tarih': tarih == null ? '' : etkinlikTarihMetni(tarih),
      'saat': saat ?? '',
      'konum': konum.trim(),
      'mekanId': mekanId,
    };
  }
}
