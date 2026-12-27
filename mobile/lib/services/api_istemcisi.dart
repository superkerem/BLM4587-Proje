import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_constants.dart';

// Hatanın nereden kaynaklandığı: ekranlar buna göre simge ve mesaj gösterir.
enum HataTuru { sunucu, internetYok, sunucuKapali, zamanAsimi }

// API'nin döndürdüğü { mesaj, hatalar } biçimindeki hata.
class ApiHatasi implements Exception {
  final int durumKodu;
  final String mesaj;
  final Map<String, String> alanHatalari;
  final HataTuru tur;

  const ApiHatasi(this.durumKodu, this.mesaj, [this.alanHatalari = const {}]) : tur = HataTuru.sunucu;

  // Sunucuya hiç ulaşılamadığında (durum kodu yok).
  const ApiHatasi.baglanti(this.tur, this.mesaj)
      : durumKodu = 0,
        alanHatalari = const {};

  bool get yetkisiz => durumKodu == 401;
  bool get erisimEngellendi => durumKodu == 403;
  bool get baglantiHatasi => tur != HataTuru.sunucu;

  @override
  String toString() => mesaj;
}

class ApiIstemcisi {
  ApiIstemcisi({http.Client? client}) : _client = client ?? http.Client();

  http.Client _client;

  set client(http.Client yeni) => _client = yeni;

  // Oturum servisi token'ı buraya verir; her istekte Authorization başlığına eklenir.
  String? token;

  // 401 gelince (token süresi doldu vb.) oturum servisi bilgilendirilir.
  void Function()? oturumSonlandi;

  Future<dynamic> get(String yol) => _gonder('GET', yol);

  Future<dynamic> post(String yol, Map<String, dynamic> govde) => _gonder('POST', yol, govde);

  Future<dynamic> put(String yol, Map<String, dynamic> govde) => _gonder('PUT', yol, govde);

  // 204 No Content döndüğünde gövde boş olur ve null döner.
  Future<dynamic> delete(String yol) => _gonder('DELETE', yol);

  Future<dynamic> _gonder(String metot, String yol, [Map<String, dynamic>? govde]) async {
    final uri = Uri.parse('${ApiSabitleri.baseUrl}$yol');
    final basliklar = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final http.Response yanit;
    try {
      final istek = switch (metot) {
        'POST' => _client.post(uri, headers: basliklar, body: jsonEncode(govde)),
        'PUT' => _client.put(uri, headers: basliklar, body: jsonEncode(govde)),
        'DELETE' => _client.delete(uri, headers: basliklar),
        _ => _client.get(uri, headers: basliklar),
      };
      yanit = await istek.timeout(ApiSabitleri.zamanAsimi);
    } on TimeoutException {
      throw _zamanAsimiHatasi;
    } on http.ClientException catch (hata) {
      throw _baglantiHatasi(hata);
    }

    return _yanitiIsle(yanit);
  }

  Future<dynamic> dosyaGonder(
    String yol, {
    required String alanAdi,
    required String dosyaAdi,
    required List<int> baytlar,
    Map<String, String> alanlar = const {},
  }) async {
    final istek = http.MultipartRequest('POST', Uri.parse('${ApiSabitleri.baseUrl}$yol'))
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(alanlar)
      ..files.add(http.MultipartFile.fromBytes(alanAdi, baytlar, filename: dosyaAdi));
    if (token != null) istek.headers['Authorization'] = 'Bearer $token';

    final http.Response yanit;
    try {
      final akis = await _client.send(istek).timeout(ApiSabitleri.zamanAsimi);
      yanit = await http.Response.fromStream(akis).timeout(ApiSabitleri.zamanAsimi);
    } on TimeoutException {
      throw _zamanAsimiHatasi;
    } on http.ClientException catch (hata) {
      throw _baglantiHatasi(hata);
    }

    return _yanitiIsle(yanit);
  }

  static const _zamanAsimiHatasi = ApiHatasi.baglanti(
    HataTuru.zamanAsimi,
    'Sunucu zamanında yanıt vermedi. Bağlantınızı kontrol edip tekrar deneyin.',
  );

  // Bağlantı hatasının metninden internetin mi yoksa sunucunun mu sorunlu olduğu anlaşılır.
  ApiHatasi _baglantiHatasi(http.ClientException hata) {
    final metin = hata.message.toLowerCase();
    const internetIsaretleri = ['failed host lookup', 'network is unreachable', 'no address associated', 'no route to host'];

    if (internetIsaretleri.any(metin.contains)) {
      return const ApiHatasi.baglanti(
        HataTuru.internetYok,
        'İnternet bağlantısı yok. Bağlantınızı kontrol edip tekrar deneyin.',
      );
    }

    return const ApiHatasi.baglanti(
      HataTuru.sunucuKapali,
      'Sunucuya ulaşılamıyor. Sunucu kapalı olabilir, biraz sonra tekrar deneyin.',
    );
  }

  dynamic _yanitiIsle(http.Response yanit) {
    final icerik = yanit.body.isEmpty ? null : _jsonCoz(yanit.body);

    if (yanit.statusCode >= 200 && yanit.statusCode < 300) {
      return icerik;
    }

    if (yanit.statusCode == 401 && token != null) {
      oturumSonlandi?.call();
    }

    throw _hataOlustur(yanit.statusCode, icerik);
  }

  dynamic _jsonCoz(String metin) {
    try {
      return jsonDecode(metin);
    } on FormatException {
      return null;
    }
  }

  ApiHatasi _hataOlustur(int durumKodu, dynamic icerik) {
    var mesaj = 'Beklenmeyen bir hata oluştu ($durumKodu).';
    final alanHatalari = <String, String>{};

    if (icerik is Map<String, dynamic>) {
      mesaj = icerik['mesaj'] as String? ?? mesaj;
      final hatalar = icerik['hatalar'];
      if (hatalar is Map<String, dynamic>) {
        hatalar.forEach((alan, liste) {
          if (liste is List && liste.isNotEmpty) {
            alanHatalari[alan.toLowerCase()] = liste.join('\n');
          }
        });
      }
    }

    return ApiHatasi(durumKodu, mesaj, alanHatalari);
  }
}
