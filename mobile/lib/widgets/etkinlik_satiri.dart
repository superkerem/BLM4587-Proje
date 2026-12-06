import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../models/etkinlik.dart';
import 'panel_ogeleri.dart';

String etkinlikZamanMetni(Etkinlik etkinlik) =>
    '${TurkceTarih.gunler[etkinlik.tarih.weekday - 1]} · ${etkinlik.saat}';

String etkinlikKonumMetni(Etkinlik etkinlik) {
  final mekan = etkinlik.mekanAdi;
  if (mekan == null || mekan.isEmpty || etkinlik.konum.contains(mekan)) return etkinlik.konum;
  return '${etkinlik.konum} · $mekan';
}

class EtkinlikSatiri extends StatelessWidget {
  const EtkinlikSatiri({super.key, required this.etkinlik, required this.onTap});

  final Etkinlik etkinlik;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final soluk = etkinlik.gectiMi;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(Tema.kose),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TarihKutusu(tarih: etkinlik.tarih, soluk: soluk),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    etkinlik.baslik,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: soluk ? Renkler.yaziSoluk : Renkler.yazi,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Rozet(
                        metin: etkinlik.toplulukAdi,
                        arkaPlan: soluk ? Renkler.arka : Renkler.vurguAcik,
                        yaziRengi: soluk ? Renkler.yaziSoluk : Renkler.vurgu,
                      ),
                      if (soluk) const Rozet.kullanici(metin: 'Geçti'),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _BilgiSatiri(ikon: Icons.schedule, metin: etkinlikZamanMetni(etkinlik)),
                  const SizedBox(height: 4),
                  _BilgiSatiri(ikon: Icons.place_outlined, metin: etkinlikKonumMetni(etkinlik)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Renkler.yaziSoluk),
          ],
        ),
      ),
    );
  }
}

class _TarihKutusu extends StatelessWidget {
  const _TarihKutusu({required this.tarih, required this.soluk});

  final DateTime tarih;
  final bool soluk;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 56,
      decoration: BoxDecoration(
        color: soluk ? Renkler.arka : Renkler.vurguAcik,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${tarih.day}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: soluk ? Renkler.yaziSoluk : Renkler.vurgu,
            ),
          ),
          Text(
            TurkceTarih.kisaAy(tarih),
            style: TextStyle(fontSize: 12, color: soluk ? Renkler.yaziSoluk : Renkler.vurgu),
          ),
        ],
      ),
    );
  }
}

class _BilgiSatiri extends StatelessWidget {
  const _BilgiSatiri({required this.ikon, required this.metin});

  final IconData ikon;
  final String metin;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(ikon, size: 16, color: Renkler.yaziSoluk),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            metin,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk),
          ),
        ),
      ],
    );
  }
}
