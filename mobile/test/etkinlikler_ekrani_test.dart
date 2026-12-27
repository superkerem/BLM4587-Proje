import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/screens/kampus/etkinlikler_ekrani.dart';
import 'package:mobile/services/oturum_servisi.dart';

http.Response _json(Object govde, [int durum = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(govde)),
      durum,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void _sahteSunucu({required http.Response Function() etkinlikler}) {
  OturumServisi.ornek.api.client = MockClient((istek) async {
    if (istek.url.path == '/api/etkinlikler/topluluklar') return _json(<String>[]);
    if (istek.url.path == '/api/etkinlikler') return etkinlikler();
    return _json({'mesaj': 'Bulunamadı.'}, 404);
  });
}

Future<void> _ekraniAc(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  addTearDown(() => OturumServisi.ornek.api.client = http.Client());

  await tester.pumpWidget(const MaterialApp(home: EtkinliklerEkrani()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Etkinlik yoksa boş durum mesajı görünür', (tester) async {
    _sahteSunucu(etkinlikler: () => _json(<Object>[]));

    await _ekraniAc(tester);

    expect(find.text('Yaklaşan etkinlik yok'), findsOneWidget);
    expect(find.text('Topluluklar etkinlik paylaştığında burada listelenecek.'), findsOneWidget);
  });

  testWidgets('Etkinlikler listelenir', (tester) async {
    _sahteSunucu(
      etkinlikler: () => _json([
        {
          'id': 1,
          'baslik': 'Kodlama Atölyesi',
          'aciklama': 'Flutter ile ilk uygulama.',
          'toplulukAdi': 'Bilgisayar Topluluğu',
          'gun': '2027-01-10',
          'saat': '14:00',
          'konum': 'Amfi 1',
          'mekanId': null,
          'mekanAdi': null,
          'gectiMi': false,
        },
        {
          'id': 2,
          'baslik': 'Satranç Turnuvası',
          'aciklama': 'Açık turnuva.',
          'toplulukAdi': 'Satranç Topluluğu',
          'gun': '2027-01-12',
          'saat': '10:30',
          'konum': 'Kantin',
          'mekanId': null,
          'mekanAdi': null,
          'gectiMi': false,
        },
      ]),
    );

    await _ekraniAc(tester);

    expect(find.text('Kodlama Atölyesi'), findsOneWidget);
    expect(find.text('Satranç Turnuvası'), findsOneWidget);
    expect(find.text('Yaklaşan etkinlik yok'), findsNothing);
  });

  testWidgets('Sunucu hata verirse hata durumu ve tekrar dene görünür', (tester) async {
    _sahteSunucu(etkinlikler: () => _json({'mesaj': 'Sunucu hatası.'}, 500));

    await _ekraniAc(tester);

    expect(find.text('Etkinlikler yüklenemedi'), findsOneWidget);
    expect(find.text('Sunucu hatası.'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);
  });
}
