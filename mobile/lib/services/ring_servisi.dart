import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../core/constants/api_constants.dart';
import '../models/ring.dart';
import 'oturum_servisi.dart';

class RingServisi {
  RingServisi._();

  static Future<List<RingHatti>>? _hatlar;
  static Future<Map<String, List<LatLng>>>? _guzergahlar;

  static Future<List<RingHatti>> hatlar({bool yenile = false}) {
    if (yenile) _hatlar = null;
    return _hatlar ??= _hatlariGetir();
  }

  static Future<List<RingHatti>> _hatlariGetir() async {
    try {
      final liste = await OturumServisi.ornek.api.get(ApiSabitleri.ringHatlari) as List<dynamic>;
      return liste.map((e) => RingHatti.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      _hatlar = null;
      rethrow;
    }
  }

  static Future<Map<String, List<LatLng>>> guzergahlar() => _guzergahlar ??= _guzergahlariOku();

  static Future<Map<String, List<LatLng>>> _guzergahlariOku() async {
    try {
      return guzergahlariCoz(await rootBundle.loadString('assets/data/hat-guzergahlari.txt'));
    } catch (_) {
      return const {};
    }
  }

  static Future<Map<String, dynamic>> seferler(int hatId, {RingGunu? gun}) async {
    final sorgu = gun == null ? '' : '?gun=${gun.apiDegeri}';
    return await OturumServisi.ornek.api.get('${ApiSabitleri.ringSeferleri(hatId)}$sorgu') as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> siradaki(int durakId) async {
    return await OturumServisi.ornek.api.get(ApiSabitleri.ringSiradaki(durakId)) as Map<String, dynamic>;
  }
}
