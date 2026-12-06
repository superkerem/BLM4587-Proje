import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../models/etkinlik.dart';
import '../../services/api_istemcisi.dart';
import '../../services/etkinlik_servisi.dart';
import '../../widgets/panel_ogeleri.dart';

class EtkinlikDetayEkrani extends StatefulWidget {
  const EtkinlikDetayEkrani({super.key, required this.etkinlik});

  final Etkinlik etkinlik;

  @override
  State<EtkinlikDetayEkrani> createState() => _EtkinlikDetayEkraniState();
}

class _EtkinlikDetayEkraniState extends State<EtkinlikDetayEkrani> {
  late Etkinlik _etkinlik = widget.etkinlik;

  Future<void> _yenile() async {
    final mesajci = ScaffoldMessenger.of(context);
    try {
      final guncel = await EtkinlikServisi.getir(_etkinlik.id);
      if (mounted) setState(() => _etkinlik = guncel);
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  void _haritadaGoster() {
    final mekanId = _etkinlik.mekanId;
    if (mekanId == null) return;
    Navigator.pushNamed(context, '/kampus/harita', arguments: mekanId);
  }

  @override
  Widget build(BuildContext context) {
    final mekanAdi = _etkinlik.mekanAdi;
    return Scaffold(
      appBar: AppBar(title: const Text('Etkinlik Detayı')),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            PanelKart(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Rozet.yonetici(metin: _etkinlik.toplulukAdi),
                      _etkinlik.gectiMi
                          ? const Rozet.kullanici(metin: 'Geçti')
                          : const Rozet(metin: 'Yaklaşan', arkaPlan: Renkler.vurgu, yaziRengi: Colors.white),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _etkinlik.baslik,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Renkler.yazi),
                  ),
                  const SizedBox(height: 16),
                  Text(_etkinlik.aciklama, style: const TextStyle(color: Renkler.yazi, height: 1.4)),
                  const Divider(height: 32),
                  _Bilgi(ikon: Icons.groups_outlined, etiket: 'Düzenleyen Topluluk', deger: _etkinlik.toplulukAdi),
                  _Bilgi(ikon: Icons.event_outlined, etiket: 'Tarih', deger: TurkceTarih.uzun(_etkinlik.tarih)),
                  _Bilgi(ikon: Icons.schedule, etiket: 'Saat', deger: _etkinlik.saat),
                  _Bilgi(ikon: Icons.place_outlined, etiket: 'Konum', deger: _etkinlik.konum),
                  if (mekanAdi != null && mekanAdi.isNotEmpty)
                    _Bilgi(ikon: Icons.apartment_outlined, etiket: 'Bina', deger: mekanAdi),
                ],
              ),
            ),
            if (_etkinlik.haritadaVarMi) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _haritadaGoster,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Haritada göster'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bilgi extends StatelessWidget {
  const _Bilgi({required this.ikon, required this.etiket, required this.deger});

  final IconData ikon;
  final String etiket;
  final String deger;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 20, color: Renkler.vurgu),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiket, style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk)),
                const SizedBox(height: 2),
                Text(deger, style: const TextStyle(color: Renkler.yazi)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
