import '../core/constants/api_constants.dart';
import '../models/kullanici.dart';
import 'oturum_servisi.dart';

class KullaniciServisi {
  KullaniciServisi._();

  // Yalnızca Yönetici; API kişinin rolünü verilen tek rol yapar ve güncel bilgiyi döndürür.
  static Future<Kullanici> rolDegistir(int id, String rol) async {
    final json = await OturumServisi.ornek.api.put(ApiSabitleri.kullaniciRolu(id), {'rol': rol});
    return Kullanici.fromJson(json as Map<String, dynamic>);
  }
}
