import 'package:flutter/material.dart';

import '../../core/moduller.dart';
import '../../models/etkinlik.dart';
import '../../services/etkinlik_servisi.dart';
import '../../widgets/etkinlik_satiri.dart';
import '../../widgets/panel_ogeleri.dart';

class EtkinliklerEkrani extends StatefulWidget {
  const EtkinliklerEkrani({super.key});

  @override
  State<EtkinliklerEkrani> createState() => _EtkinliklerEkraniState();
}

class _EtkinliklerEkraniState extends State<EtkinliklerEkrani> {
  bool _yaklasan = true;
  String? _topluluk;
  late Future<List<Etkinlik>> _etkinlikler = EtkinlikServisi.listele(yaklasan: _yaklasan);
  late Future<List<String>> _topluluklar = EtkinlikServisi.topluluklar();

  Future<void> _yenile() async {
    final yeni = EtkinlikServisi.listele(yaklasan: _yaklasan, topluluk: _topluluk);
    setState(() {
      _etkinlikler = yeni;
      _topluluklar = EtkinlikServisi.topluluklar();
    });
    await yeni.catchError((_) => <Etkinlik>[]);
  }

  void _listeyiYukle() {
    setState(() {
      _etkinlikler = EtkinlikServisi.listele(yaklasan: _yaklasan, topluluk: _topluluk);
    });
  }

  void _zamanSec(bool yaklasan) {
    if (yaklasan == _yaklasan) return;
    _yaklasan = yaklasan;
    _listeyiYukle();
  }

  void _toplulukSec(String? topluluk) {
    if (topluluk == _topluluk) return;
    _topluluk = topluluk;
    _listeyiYukle();
  }

  void _detayaGit(Etkinlik etkinlik) {
    Navigator.pushNamed(context, '/kampus/etkinlikler/detay', arguments: etkinlik);
  }

  @override
  Widget build(BuildContext context) {
    final modul = Moduller.etkinlikler;
    return Scaffold(
      appBar: AppBar(title: Text(modul.baslik)),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            SayfaBasligi(baslik: 'Etkinlik Takvimi', aciklama: modul.aciklama),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Yaklaşan'), icon: Icon(Icons.upcoming_outlined)),
                ButtonSegment(value: false, label: Text('Geçmiş'), icon: Icon(Icons.history)),
              ],
              selected: {_yaklasan},
              onSelectionChanged: (secim) => _zamanSec(secim.first),
            ),
            const SizedBox(height: 12),
            _toplulukFiltresi(),
            const SizedBox(height: 16),
            _etkinlikListesi(),
          ],
        ),
      ),
    );
  }

  Widget _toplulukFiltresi() {
    return FutureBuilder<List<String>>(
      future: _topluluklar,
      builder: (context, durum) {
        final topluluklar = durum.data ?? const <String>[];
        if (topluluklar.isEmpty) return const SizedBox.shrink();

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('Tüm topluluklar'),
              selected: _topluluk == null,
              onSelected: (_) => _toplulukSec(null),
            ),
            for (final topluluk in topluluklar)
              FilterChip(
                label: Text(topluluk),
                selected: _topluluk == topluluk,
                onSelected: (secildi) => _toplulukSec(secildi ? topluluk : null),
              ),
          ],
        );
      },
    );
  }

  Widget _etkinlikListesi() {
    return FutureBuilder<List<Etkinlik>>(
      future: _etkinlikler,
      builder: (context, durum) {
        if (durum.connectionState != ConnectionState.done) {
          return const PanelKart(child: Center(child: CircularProgressIndicator()));
        }

        if (durum.hasError) {
          return BosDurum(
            ikon: Icons.cloud_off,
            baslik: 'Etkinlikler yüklenemedi',
            aciklama: durum.error.toString(),
            dugmeMetni: 'Tekrar Dene',
            dugmeyeBasilinca: _yenile,
          );
        }

        final etkinlikler = durum.data!;
        if (etkinlikler.isEmpty) {
          final topluluk = _topluluk;
          return BosDurum(
            ikon: Icons.event_busy,
            baslik: _yaklasan ? 'Yaklaşan etkinlik yok' : 'Geçmiş etkinlik yok',
            aciklama: topluluk == null
                ? 'Topluluklar etkinlik paylaştığında burada listelenecek.'
                : '$topluluk için bu listede etkinlik bulunmuyor.',
          );
        }

        return Column(
          children: [
            for (final etkinlik in etkinlikler)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PanelKart(
                  padding: EdgeInsets.zero,
                  child: EtkinlikSatiri(etkinlik: etkinlik, onTap: () => _detayaGit(etkinlik)),
                ),
              ),
          ],
        );
      },
    );
  }
}
