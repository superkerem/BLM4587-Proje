import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/duyuru.dart';
import 'package:mobile/models/etkinlik.dart';
import 'package:mobile/models/kayip_esya.dart';
import 'package:mobile/models/kullanici.dart';
import 'package:mobile/models/mekan.dart';
import 'package:mobile/models/yemekhane.dart';

// API'nin döndürdüğü JSON örnekleri modellere doğru çevriliyor mu?
void main() {
  group('Duyuru.fromJson', () {
    test('alanları okur, tarihi UTC olarak doğru çözer', () {
      final duyuru = Duyuru.fromJson({
        'id': 3,
        'baslik': 'Final takvimi açıklandı',
        'icerik': 'Sınav programı yayınlandı.',
        'onemliMi': true,
        'yayinTarihi': '2026-12-14T09:30:00Z',
        'yazarAdi': 'Sistem Yöneticisi',
      });

      expect(duyuru.id, 3);
      expect(duyuru.baslik, 'Final takvimi açıklandı');
      expect(duyuru.onemliMi, isTrue);
      expect(duyuru.yayinTarihi.toUtc(), DateTime.utc(2026, 12, 14, 9, 30));
      expect(duyuru.yazarAdi, 'Sistem Yöneticisi');
    });

    test('eksik alanlarda varsayılan değerleri kullanır', () {
      final duyuru = Duyuru.fromJson({'id': 1});

      expect(duyuru.baslik, '');
      expect(duyuru.onemliMi, isFalse);
      expect(duyuru.yazarAdi, 'Yönetim');
    });
  });

  group('KayipEsya.fromJson', () {
    test('UTC gece yarısı tarihini gün kaydırmadan alır', () {
      final esya = KayipEsya.fromJson({
        'id': 1,
        'baslik': 'Mavi şemsiye',
        'aciklama': 'Amfide unutulmuş.',
        'bulunanYer': 'Amfi 2',
        'bulunmaTarihi': '2026-12-15T00:00:00Z',
        'teslimEdildiMi': false,
        'bildirenId': 7,
        'bildirenAdi': 'Deneme Kişi',
      });

      expect(esya.bulunmaTarihi, DateTime(2026, 12, 15));
      expect(esya.tarihMetni, '15.12.2026');
      expect(esya.bildirenId, 7);
      expect(esya.teslimEdildiMi, isFalse);
    });
  });

  group('Kullanici', () {
    final json = {
      'id': 5,
      'ad': 'Ayşe',
      'soyad': 'Yılmaz',
      'email': 'ayse@ankara.edu.tr',
      'ogrenciNo': '22290001',
      'roller': ['Kullanici'],
      'kayitTarihi': '2026-11-01T10:00:00Z',
    };

    test('fromJson ad soyad ve rolü okur', () {
      final kullanici = Kullanici.fromJson(json);

      expect(kullanici.adSoyad, 'Ayşe Yılmaz');
      expect(kullanici.yoneticiMi, isFalse);
      expect(Kullanici.fromJson({...json, 'roller': ['Yonetici']}).yoneticiMi, isTrue);
    });

    test('toJson ile kaydedilip tekrar okununca aynı kalır', () {
      final ilk = Kullanici.fromJson(json);
      final tekrar = Kullanici.fromJson(ilk.toJson());

      expect(tekrar.id, ilk.id);
      expect(tekrar.email, ilk.email);
      expect(tekrar.roller, ilk.roller);
      expect(tekrar.kayitTarihi.toUtc(), DateTime.utc(2026, 11, 1, 10));
    });
  });

  group('Etkinlik.fromJson', () {
    test('gün ve saati Türkiye saatiyle birleştirir', () {
      final etkinlik = Etkinlik.fromJson({
        'id': 9,
        'baslik': 'Final Haftası Çalışma Maratonu',
        'aciklama': 'Ücretsiz çay ve kahve.',
        'toplulukAdi': 'Öğrenci Konseyi',
        'tarih': '2026-12-23T14:00:00Z',
        'gun': '2026-12-23',
        'saat': '17:00',
        'konum': 'Point Cafe',
        'mekanId': 12,
        'mekanAdi': 'Point Cafe',
        'gectiMi': false,
      });

      expect(etkinlik.tarih, DateTime(2026, 12, 23, 17, 0));
      expect(etkinlik.haritadaVarMi, isTrue);
      expect(etkinlikTarihMetni(etkinlik.tarih), '2026-12-23');
    });
  });

  group('Mekan.fromJson', () {
    test('bina çokgenini okur', () {
      final mekan = Mekan.fromJson({
        'id': 2,
        'ad': 'Bilgisayar Mühendisliği Bölümü',
        'tur': 'Fakulte',
        'enlem': 39.781847,
        'boylam': 32.819948,
        'geometri': {
          'type': 'Polygon',
          'coordinates': [
            [
              [32.8196, 39.7818],
              [32.8202, 39.7818],
              [32.8202, 39.7820],
              [32.8196, 39.7818],
            ],
          ],
        },
        'derslikler': [
          {'id': 1, 'ad': 'Derslik 1', 'not': null},
        ],
      });

      expect(mekan.tur, MekanTuru.fakulte);
      expect(mekan.parcalar, hasLength(1));
      expect(mekan.parcalar.first.dis.first.latitude, 39.7818);
      expect(mekan.derslikler.single.ad, 'Derslik 1');
    });

    test('ring durağı gibi nokta mekanlarda bina şekli olmaz', () {
      final durak = Mekan.fromJson({
        'id': 37,
        'ad': 'Yurtlar Ring Durağı',
        'tur': 'RingDuragi',
        'enlem': 39.7783,
        'boylam': 32.8166,
        'geometri': {
          'type': 'Point',
          'coordinates': [32.8166, 39.7783],
        },
        'derslikler': [],
      });

      expect(durak.tur, MekanTuru.ringDuragi);
      expect(durak.parcalar, isEmpty);
      expect(durak.konum.latitude, 39.7783);
    });

    test('bilinmeyen tür Diğer sayılır, adsız mekan anlaşılır', () {
      final mekan = Mekan.fromJson({
        'id': 30,
        'ad': null,
        'tur': 'Otopark',
        'enlem': 39.78,
        'boylam': 32.82,
        'geometri': null,
      });

      expect(mekan.tur, MekanTuru.diger);
      expect(mekan.adsizMi, isTrue);
    });
  });

  group('Yemekhane modelleri', () {
    test('YemekMenusu boş yan yemek ve tatlıyı listelemez', () {
      final menu = YemekMenusu.fromJson({
        'id': 1,
        'tarih': '2026-12-16',
        'ogun': 'Aksam',
        'corba': 'Mercimek Çorbası',
        'corbaKalori': 150,
        'anaYemek': 'Etli Nohut',
        'anaYemekKalori': 420,
        'yanYemek': 'Pirinç Pilavı',
        'tatli': '',
        'kalori': 900,
      });

      expect(menu.tarih, DateTime(2026, 12, 16));
      expect(menu.ogun, OgunTuru.aksam);
      expect(menu.yemekler.map((y) => y.etiket), ['Çorba', 'Ana Yemek', 'Yan Yemek']);
      expect(menu.yemekler.first.kalori, 150);
    });

    test('KantinUrunu tam sayı fiyatı okur ve Türkçe yazar', () {
      final urun = KantinUrunu.fromJson({
        'id': 4,
        'mekanId': 12,
        'ad': 'Türk Kahvesi',
        'kategori': 'SicakIcecek',
        'fiyat': 45,
        'mevcutMu': true,
      });

      expect(urun.fiyat, 45.0);
      expect(urun.fiyatMetni, '45,00 ₺');
      expect(urun.kategori, UrunKategorisi.sicakIcecek);
    });

    test('Kantin ürünleri kategori sırasıyla gruplanır', () {
      final kantin = Kantin.fromJson({
        'id': 12,
        'ad': 'Point Cafe',
        'urunler': [
          {'id': 1, 'ad': 'Tost', 'kategori': 'Yiyecek', 'fiyat': 60.5},
          {'id': 2, 'ad': 'Çay', 'kategori': 'SicakIcecek', 'fiyat': 10},
          {'id': 3, 'ad': 'Ayran', 'kategori': 'SogukIcecek', 'fiyat': 20},
        ],
      });

      expect(kantin.kategoriler.map((e) => e.key),
          [UrunKategorisi.sicakIcecek, UrunKategorisi.sogukIcecek, UrunKategorisi.yiyecek]);
      expect(kantin.urunler.first.fiyatMetni, '60,50 ₺');
    });
  });
}
