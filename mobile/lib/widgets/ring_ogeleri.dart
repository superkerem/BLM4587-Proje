import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../models/ring.dart';

class HatRozeti extends StatelessWidget {
  const HatRozeti({super.key, required this.hat, this.secili = false, this.onTap, this.buyuk = false});

  final RingHatti hat;
  final bool secili;
  final VoidCallback? onTap;
  final bool buyuk;

  @override
  Widget build(BuildContext context) {
    final sekil = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(6),
      side: BorderSide(color: secili ? Renkler.vurguKoyu : hat.renk, width: secili ? 2 : 1),
    );
    final metin = Padding(
      padding: EdgeInsets.symmetric(horizontal: buyuk ? 12 : 8, vertical: buyuk ? 6 : 3),
      child: Text(
        hat.kod,
        style: TextStyle(
          fontSize: buyuk ? 15 : 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
    return Material(
      color: hat.renk,
      shape: sekil,
      elevation: secili ? 2 : 0,
      child: onTap == null ? metin : InkWell(customBorder: sekil, onTap: onTap, child: metin),
    );
  }
}

class DurakIsareti extends StatelessWidget {
  const DurakIsareti({super.key, this.renk = Renkler.vurgu, this.secili = false, this.boyut = 26});

  final Color renk;
  final bool secili;
  final double boyut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: boyut,
      height: boyut,
      decoration: BoxDecoration(
        color: secili ? renk : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: renk, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Icon(Icons.directions_bus, size: boyut * 0.56, color: secili ? Colors.white : renk),
    );
  }
}

class OsmAtfi extends StatelessWidget {
  const OsmAtfi({super.key});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xCCFFFFFF), borderRadius: BorderRadius.circular(4)),
        child: const Text(
          '© OpenStreetMap katkıda bulunanlar',
          style: TextStyle(fontSize: 11, color: Renkler.yazi),
        ),
      ),
    );
  }
}
