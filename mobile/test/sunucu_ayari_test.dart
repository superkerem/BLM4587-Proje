import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/services/sunucu_ayari.dart';

void main() {
  group('Sunucu adresi', () {
    test('sondaki eğik çizgi atılır', () {
      expect(SunucuAyari.duzenle(' http://192.168.1.20:5135/ '), 'http://192.168.1.20:5135');
    });

    test('http/https olmayan ya da yol içeren adres geçersizdir', () {
      expect(SunucuAyari.duzenle('192.168.1.20:5135'), isNull);
      expect(SunucuAyari.duzenle('ftp://sunucu'), isNull);
      expect(SunucuAyari.duzenle('http://sunucu/api'), isNull);
      expect(SunucuAyari.dogrula(''), 'Sunucu adresi zorunludur.');
      expect(SunucuAyari.dogrula('http://10.0.2.2:5135'), isNull);
    });
  });

  group('Bağlantı denemesi', () {
    test('api/durum AÜ Hub API dönerse başarılıdır', () async {
      late Uri istenen;
      final istemci = MockClient((istek) async {
        istenen = istek.url;
        return http.Response('{"ad":"AÜ Hub API","sunucuZamani":"2026-12-25T10:00:00Z"}', 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      });

      final sonuc = await SunucuAyari.baglantiyiDene('http://10.0.2.2:5135/', client: istemci);

      expect(sonuc, isNull);
      expect(istenen.toString(), 'http://10.0.2.2:5135/api/durum');
    });

    test('başka bir sunucu ya da ulaşılamayan adres hata mesajı döner', () async {
      final baskaSunucu = MockClient((_) async => http.Response('<html></html>', 404));
      final kapali = MockClient((_) async => throw http.ClientException('Connection refused'));

      expect(await SunucuAyari.baglantiyiDene('http://localhost:8080', client: baskaSunucu), contains('404'));
      expect(await SunucuAyari.baglantiyiDene('http://localhost:5135', client: kapali), contains('ulaşılamadı'));
    });
  });
}
