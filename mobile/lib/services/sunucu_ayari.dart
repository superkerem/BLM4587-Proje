import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';

// API adresinin uygulama içinden seçilmesi. Release APK'da adres derlemeye gömülü kalmasın diye
// kullanıcının girdiği adres cihazda saklanır ve ApiSabitleri.kayitliAdres'e yazılır.
class SunucuAyari {
  SunucuAyari._();

  static const _anahtar = 'api_adresi';
  static const FlutterSecureStorage _depo = FlutterSecureStorage();

  // Açılışta bir kez çağrılır (main.dart).
  static Future<void> yukle() async {
    try {
      ApiSabitleri.kayitliAdres = await _depo.read(key: _anahtar);
    } catch (_) {
      // Depo okunamazsa varsayılan adresle devam edilir.
      ApiSabitleri.kayitliAdres = null;
    }
  }

  static Future<void> kaydet(String adres) async {
    final duzgun = duzenle(adres)!;
    await _depo.write(key: _anahtar, value: duzgun);
    ApiSabitleri.kayitliAdres = duzgun;
  }

  static Future<void> sifirla() async {
    await _depo.delete(key: _anahtar);
    ApiSabitleri.kayitliAdres = null;
  }

  // Sondaki "/" atılır; adres geçersizse null döner.
  static String? duzenle(String adres) {
    var metin = adres.trim();
    while (metin.endsWith('/')) {
      metin = metin.substring(0, metin.length - 1);
    }
    final uri = Uri.tryParse(metin);
    if (uri == null || !(uri.scheme == 'http' || uri.scheme == 'https') || uri.host.isEmpty) {
      return null;
    }
    if (uri.path.isNotEmpty || uri.hasQuery || uri.hasFragment) return null;
    return metin;
  }

  static String? dogrula(String? adres) {
    if (adres == null || adres.trim().isEmpty) return 'Sunucu adresi zorunludur.';
    if (duzenle(adres) == null) return 'Adres http://192.168.1.20:5135 biçiminde olmalıdır.';
    return null;
  }

  // Adreste AÜ Hub API'sinin çalışıp çalışmadığını GET /api/durum ile dener.
  // Başarılıysa null, değilse kullanıcıya gösterilecek mesajı döner.
  static Future<String?> baglantiyiDene(String adres, {http.Client? client}) async {
    final duzgun = duzenle(adres);
    if (duzgun == null) return dogrula(adres);

    final istemci = client ?? http.Client();
    try {
      final yanit = await istemci
          .get(Uri.parse('$duzgun${ApiSabitleri.durum}'), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (yanit.statusCode != 200) {
        return 'Sunucu yanıt verdi ama AÜ Hub API bulunamadı (${yanit.statusCode}).';
      }
      final json = jsonDecode(yanit.body);
      if (json is Map<String, dynamic> && json['ad'] == 'AÜ Hub API') return null;
      return 'Bu adreste AÜ Hub API çalışmıyor.';
    } on TimeoutException {
      return 'Sunucu 5 saniye içinde yanıt vermedi.';
    } on FormatException {
      return 'Bu adreste AÜ Hub API çalışmıyor.';
    } on http.ClientException {
      return 'Sunucuya ulaşılamadı. Adresi ve API\'nin açık olduğunu kontrol edin.';
    } finally {
      if (client == null) istemci.close();
    }
  }
}
