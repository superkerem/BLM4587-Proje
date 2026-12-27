import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/screens/kampus/kutuphane_ekrani.dart';
import 'package:mobile/services/oturum_servisi.dart';

http.Response _json(Object govde, [int durum = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(govde)),
      durum,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

const _doluluk = {
  'saat': '10:00',
  'acikMi': true,
  'toplamMasa': 20,
  'doluMasa': 5,
  'oran': 25,
  'katlar': <Object>[],
};

void _sahteSunucu({required http.Response Function() rezervasyonlar, http.Response Function()? doluluk}) {
  OturumServisi.ornek.api.client = MockClient((istek) async {
    switch (istek.url.path) {
      case '/api/kutuphane/doluluk':
        return doluluk?.call() ?? _json(_doluluk);
      case '/api/kutuphane/rezervasyonlarim':
        return rezervasyonlar();
      case '/api/kutuphane/masalar':
        return _json(<Object>[]);
    }
    return _json({'mesaj': 'Bulunamadı.'}, 404);
  });
}

Future<void> _ekraniAc(WidgetTester tester, {bool rezervasyonSekmesi = true}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  addTearDown(() => OturumServisi.ornek.api.client = http.Client());

  await tester.pumpWidget(const MaterialApp(home: KutuphaneEkrani()));
  await tester.pumpAndSettle();
  if (rezervasyonSekmesi) {
    await tester.tap(find.text('Rezervasyonlarım').first);
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('Rezervasyon yoksa boş durum mesajı görünür', (tester) async {
    _sahteSunucu(rezervasyonlar: () => _json(<Object>[]));

    await _ekraniAc(tester);

    expect(find.text('Rezervasyonunuz yok'), findsOneWidget);
  });

  testWidgets('Rezervasyonlar listelenir', (tester) async {
    _sahteSunucu(
      rezervasyonlar: () => _json([
        {
          'id': 1,
          'masaNo': 'A-12',
          'kat': 1,
          'tarih': '2027-01-10',
          'baslangic': '10:00',
          'bitis': '11:00',
          'durum': 'Yaklasan',
        },
        {
          'id': 2,
          'masaNo': 'B-03',
          'kat': 2,
          'tarih': '2027-01-10',
          'baslangic': '08:00',
          'bitis': '09:00',
          'durum': 'Tamamlandi',
        },
      ]),
    );

    await _ekraniAc(tester);

    expect(find.text('Masa A-12'), findsOneWidget);
    expect(find.text('Masa B-03'), findsOneWidget);
    expect(find.text('Bugün tamamlananlar'), findsOneWidget);
    expect(find.text('Rezervasyonunuz yok'), findsNothing);
  });

  testWidgets('Sunucu hata verirse hata durumu ve tekrar dene görünür', (tester) async {
    _sahteSunucu(
      rezervasyonlar: () => _json(<Object>[]),
      doluluk: () => _json({'mesaj': 'Sunucu hatası.'}, 500),
    );

    await _ekraniAc(tester, rezervasyonSekmesi: false);

    expect(find.text('Kütüphane bilgileri yüklenemedi'), findsOneWidget);
    expect(find.text('Sunucu hatası.'), findsOneWidget);
    expect(find.text('Tekrar Dene'), findsOneWidget);
  });
}
