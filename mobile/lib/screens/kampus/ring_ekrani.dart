import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/moduller.dart';
import '../../core/tema.dart';
import '../../core/turkiye_saati.dart';
import '../../models/ring.dart';
import '../../services/ring_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/ring_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';

class _RingVerisi {
  const _RingVerisi({required this.hatlar, required this.guzergahlar});

  final List<RingHatti> hatlar;
  final Map<String, List<LatLng>> guzergahlar;
}

class RingEkrani extends StatefulWidget {
  const RingEkrani({super.key, this.seciliHatId});

  final int? seciliHatId;

  @override
  State<RingEkrani> createState() => _RingEkraniState();
}

class _RingEkraniState extends State<RingEkrani> {
  late Future<_RingVerisi> _veri = _yukle();
  late int? _seciliHatId = widget.seciliHatId;
  RingDuragi? _seciliDurak;
  bool _duraklarAcik = false;
  final _haritaKontrolcusu = MapController();
  final _haritaAnahtari = GlobalKey();
  Timer? _sayac;

  @override
  void initState() {
    super.initState();
    _sayac = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _sayac?.cancel();
    _haritaKontrolcusu.dispose();
    super.dispose();
  }

  Future<_RingVerisi> _yukle({bool yenile = false}) async {
    final hatlar = await RingServisi.hatlar(yenile: yenile);
    final guzergahlar = await RingServisi.guzergahlar();
    return _RingVerisi(hatlar: hatlar, guzergahlar: guzergahlar);
  }

  Future<void> _yenile() async {
    final yeni = _yukle(yenile: true);
    setState(() => _veri = yeni);
    try {
      await yeni;
    } on Exception catch (_) {
      return;
    }
  }

  void _hatSec(RingHatti hat) {
    if (hat.id == _seciliHatId) return;
    setState(() {
      _seciliHatId = hat.id;
      _seciliDurak = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        _haritaKontrolcusu.fitCamera(CameraFit.bounds(bounds: _hatSiniri(hat), padding: const EdgeInsets.all(24)));
      } catch (_) {
        return;
      }
    });
  }

  void _durakSec(RingDuragi durak, {bool kaydir = false}) {
    setState(() => _seciliDurak = durak);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final hedef = _haritaAnahtari.currentContext;
      if (kaydir && hedef != null) {
        Scrollable.ensureVisible(hedef, duration: const Duration(milliseconds: 300), alignment: 0.1);
      }
      try {
        final yakinlik = math.max(_haritaKontrolcusu.camera.zoom, 16.0);
        _haritaKontrolcusu.move(durak.konum, yakinlik);
      } catch (_) {
        return;
      }
    });
  }

  Future<void> _egoSayfasiniAc(RingHatti hat) async {
    final mesajci = ScaffoldMessenger.of(context);
    final adres = Uri.parse('https://www.ego.gov.tr/hareketsaatleri?hat_no=${Uri.encodeQueryComponent(hat.kod)}');
    final acildi = await launchUrl(adres, mode: LaunchMode.externalApplication);
    if (!acildi) {
      mesajci.showSnackBar(const SnackBar(content: Text('Bağlantı açılamadı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Moduller.ring.baslik)),
      body: FutureBuilder<_RingVerisi>(
        future: _veri,
        builder: (context, durum) {
          if (durum.connectionState != ConnectionState.done) {
            return const YukleniyorGostergesi();
          }
          if (durum.hasError) {
            return ListView(
              padding: sayfaDolgusu(context),
              children: [
                HataDurumu(hata: durum.error!, baslik: 'Ring seferleri yüklenemedi', tekrarDene: _yenile),
              ],
            );
          }
          final veri = durum.data!;
          if (veri.hatlar.isEmpty) {
            return ListView(
              padding: sayfaDolgusu(context),
              children: const [
                BosDurum(
                  ikon: Icons.directions_bus,
                  baslik: 'Kayıtlı ring hattı yok',
                  aciklama: 'Hatlar eklendiğinde burada listelenecek.',
                ),
              ],
            );
          }
          return _icerik(veri);
        },
      ),
    );
  }

  Widget _icerik(_RingVerisi veri) {
    final simdi = TurkiyeSaati.dakika(TurkiyeSaati.simdi());
    final gun = RingGunu.bugun();
    final siradakiler = kampustenSiradakiler(veri.hatlar, simdi, gun);
    final hat = veri.hatlar.where((h) => h.id == _seciliHatId).firstOrNull ??
        siradakiler.firstOrNull?.hat ??
        veri.hatlar.first;

    final bolumler = <Widget>[
      _SiradakiOtobusler(kalkislar: siradakiler, simdi: simdi, onSec: _hatSec),
      const SizedBox(height: 16),
      _HatSecici(hatlar: veri.hatlar, seciliId: hat.id, onSec: _hatSec),
      const SizedBox(height: 16),
      _HatDetayi(
        hat: hat,
        gun: gun,
        simdi: simdi,
        seciliDurakId: _seciliDurak?.id,
        duraklarAcik: _duraklarAcik,
        onDuraklarAc: () => setState(() => _duraklarAcik = !_duraklarAcik),
        onDurak: (durak) => _durakSec(durak, kaydir: true),
        onEgo: () => _egoSayfasiniAc(hat),
      ),
    ];

    final harita = _HatHaritasi(
      hat: hat,
      guzergah: veri.guzergahlar[hat.kod],
      kontrolcu: _haritaKontrolcusu,
      seciliDurak: _seciliDurak,
      simdi: simdi,
      gun: gun,
      onDurak: _durakSec,
      onKapat: () => setState(() => _seciliDurak = null),
    );

    return LayoutBuilder(
      builder: (context, kisitlar) {
        if (kisitlar.maxWidth >= 720) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: math.min(520, kisitlar.maxWidth * 0.48),
                child: RefreshIndicator(
                  onRefresh: _yenile,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: bolumler),
                  ),
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: harita),
            ],
          );
        }

        return RefreshIndicator(
          onRefresh: _yenile,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: sayfaDolgusu(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...bolumler,
                const SizedBox(height: 16),
                BolumBasligi('${hat.kod} Haritası'),
                SizedBox(
                  key: _haritaAnahtari,
                  height: math.min(420, kisitlar.maxHeight * 0.7),
                  child: ClipRRect(borderRadius: BorderRadius.circular(Tema.kose), child: harita),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SiradakiOtobusler extends StatelessWidget {
  const _SiradakiOtobusler({required this.kalkislar, required this.simdi, required this.onSec});

  final List<KampusKalkisi> kalkislar;
  final int simdi;
  final ValueChanged<RingHatti> onSec;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BolumBasligi('Kampüsten Sıradaki Otobüsler'),
        PanelKart(
          padding: EdgeInsets.zero,
          child: kalkislar.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'Bugün kampüsten kalkacak başka otobüs yok.',
                    style: TextStyle(color: Renkler.yaziSoluk),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < kalkislar.length; i++) ...[
                      if (i > 0) const Divider(),
                      _KalkisSatiri(kalkis: kalkislar[i], simdi: simdi, onTap: () => onSec(kalkislar[i].hat)),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _KalkisSatiri extends StatelessWidget {
  const _KalkisSatiri({required this.kalkis, required this.simdi, required this.onTap});

  final KampusKalkisi kalkis;
  final int simdi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            SizedBox(width: 64, child: Align(alignment: Alignment.centerLeft, child: HatRozeti(hat: kalkis.hat))),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kalkis.hat.yon,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500, color: Renkler.yazi),
                  ),
                  Text(
                    kalkis.durak.kisaAd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  ringSaatMetni(kalkis.varis),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: Renkler.vurgu),
                ),
                Text(
                  kalanSureMetni(kalkis.varis - simdi),
                  style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HatSecici extends StatelessWidget {
  const _HatSecici({required this.hatlar, required this.seciliId, required this.onSec});

  final List<RingHatti> hatlar;
  final int seciliId;
  final ValueChanged<RingHatti> onSec;

  @override
  Widget build(BuildContext context) {
    final gruplar = hatGruplari(hatlar);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BolumBasligi('Hatlar'),
        PanelKart(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              for (var i = 0; i < gruplar.length; i++) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 48,
                        child: Text(
                          gruplar[i].key,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Renkler.yazi),
                        ),
                      ),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final hat in gruplar[i].value)
                              HatRozeti(hat: hat, secili: hat.id == seciliId, onTap: () => onSec(hat)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _HatDetayi extends StatelessWidget {
  const _HatDetayi({
    required this.hat,
    required this.gun,
    required this.simdi,
    required this.seciliDurakId,
    required this.duraklarAcik,
    required this.onDuraklarAc,
    required this.onDurak,
    required this.onEgo,
  });

  final RingHatti hat;
  final RingGunu gun;
  final int simdi;
  final int? seciliDurakId;
  final bool duraklarAcik;
  final VoidCallback onDuraklarAc;
  final ValueChanged<RingDuragi> onDurak;
  final VoidCallback onEgo;

  @override
  Widget build(BuildContext context) {
    final bugunku = hat.gununKalkislari(gun);
    final km = hat.km;
    final dakika = hat.dakika;
    final bilgi = [
      if (km != null) '$km km',
      if (dakika != null) 'yaklaşık $dakika dakika',
    ].join(' · ');

    return PanelKart(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HatRozeti(hat: hat, buyuk: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        hat.yon,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Renkler.yazi),
                      ),
                    ),
                  ],
                ),
                if (bilgi.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(bilgi, style: const TextStyle(color: Renkler.yaziSoluk)),
                ],
                const SizedBox(height: 12),
                if (bugunku.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Renkler.vurguAcik,
                      borderRadius: BorderRadius.circular(Tema.kose),
                    ),
                    child: Text(
                      'Bu hatta bugün (${gun.etiket}) sefer yok.',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.vurguKoyu),
                    ),
                  )
                else
                  Text(
                    'Bugün (${gun.etiket}) ${bugunku.length} sefer: ilk ${ringSaatMetni(bugunku.first)}, son ${ringSaatMetni(bugunku.last)}',
                    style: const TextStyle(fontSize: 13, color: Renkler.yazi),
                  ),
              ],
            ),
          ),
          const Divider(),
          InkWell(
            onTap: onDuraklarAc,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Duraklar (${hat.duraklar.length})',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
                    ),
                  ),
                  Text(
                    duraklarAcik ? 'Gizle' : 'Göster',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Renkler.vurgu),
                  ),
                  Icon(duraklarAcik ? Icons.expand_less : Icons.expand_more, color: Renkler.vurgu),
                ],
              ),
            ),
          ),
          if (duraklarAcik)
            for (final durak in hat.duraklar)
              _DurakSatiri(
                hat: hat,
                durak: durak,
                varis: hat.siradakiVaris(durak, simdi, gun),
                simdi: simdi,
                secili: durak.id == seciliDurakId,
                onTap: () => onDurak(durak),
              ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kalkış saatleri EGO hareket saatlerinden alınmıştır; ara durak saatleri yol mesafesine göre tahminidir.',
                  style: TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                ),
                TextButton.icon(
                  onPressed: onEgo,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: Text(
                    'ego.gov.tr/hareketsaatleri?hat_no=${hat.kod}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DurakSatiri extends StatelessWidget {
  const _DurakSatiri({
    required this.hat,
    required this.durak,
    required this.varis,
    required this.simdi,
    required this.secili,
    required this.onTap,
  });

  final RingHatti hat;
  final RingDuragi durak;
  final int? varis;
  final int simdi;
  final bool secili;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final varis = this.varis;
    final no = durak.durakNo;
    return Material(
      color: secili ? Renkler.vurguAcik : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: durak.kampus ? hat.renk : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: hat.renk, width: 2),
                ),
                child: Text(
                  '${durak.sira}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: durak.kampus ? Colors.white : hat.renk,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(durak.kisaAd, style: const TextStyle(fontWeight: FontWeight.w500, color: Renkler.yazi)),
                        if (durak.kampus) const Rozet.yonetici(metin: 'Kampüs'),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (no != null) 'Durak no $no',
                        varis == null
                            ? 'bugün başka geçiş yok'
                            : 'yaklaşık ${ringSaatMetni(varis)} · ${kalanSureMetni(varis - simdi)}',
                      ].join(' · '),
                      style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Haritada göster',
                icon: const Icon(Icons.map_outlined, color: Renkler.vurgu),
                onPressed: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

LatLngBounds _hatSiniri(RingHatti hat) {
  final sinir = LatLngBounds(const LatLng(39.7735, 32.8075), const LatLng(39.7875, 32.8335));
  for (final durak in hat.kampusDuraklari) {
    sinir.extend(durak.konum);
  }
  return sinir;
}

class _HatHaritasi extends StatelessWidget {
  const _HatHaritasi({
    required this.hat,
    required this.guzergah,
    required this.kontrolcu,
    required this.seciliDurak,
    required this.simdi,
    required this.gun,
    required this.onDurak,
    required this.onKapat,
  });

  final RingHatti hat;
  final List<LatLng>? guzergah;
  final MapController kontrolcu;
  final RingDuragi? seciliDurak;
  final int simdi;
  final RingGunu gun;
  final ValueChanged<RingDuragi> onDurak;
  final VoidCallback onKapat;


  @override
  Widget build(BuildContext context) {
    final cizgi = guzergah ?? [for (final durak in hat.duraklar) durak.konum];
    final secili = seciliDurak;

    return Stack(
      children: [
        FlutterMap(
          mapController: kontrolcu,
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(bounds: _hatSiniri(hat), padding: const EdgeInsets.all(24)),
            minZoom: 10,
            maxZoom: 19,
            backgroundColor: Renkler.arka,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            onTap: (_, _) => onKapat(),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.mobile',
              maxNativeZoom: 19,
            ),
            PolylineLayer(
              polylines: [
                Polyline(points: cizgi, color: hat.renk, strokeWidth: 4),
              ],
            ),
            MarkerLayer(
              markers: [
                for (final durak in hat.duraklar)
                  Marker(
                    point: durak.konum,
                    width: durak.kampus || durak.id == secili?.id ? 28 : 16,
                    height: durak.kampus || durak.id == secili?.id ? 28 : 16,
                    child: GestureDetector(
                      onTap: () => onDurak(durak),
                      child: durak.kampus || durak.id == secili?.id
                          ? DurakIsareti(renk: hat.renk, secili: durak.id == secili?.id, boyut: 28)
                          : Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: hat.renk, width: 3),
                              ),
                            ),
                    ),
                  ),
              ],
            ),
            const OsmAtfi(),
          ],
        ),
        if (secili != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 28,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: _DurakKarti(hat: hat, durak: secili, simdi: simdi, gun: gun, onKapat: onKapat),
              ),
            ),
          ),
      ],
    );
  }
}

class _DurakKarti extends StatelessWidget {
  const _DurakKarti({
    required this.hat,
    required this.durak,
    required this.simdi,
    required this.gun,
    required this.onKapat,
  });

  final RingHatti hat;
  final RingDuragi durak;
  final int simdi;
  final RingGunu gun;
  final VoidCallback onKapat;

  @override
  Widget build(BuildContext context) {
    final varis = hat.siradakiVaris(durak, simdi, gun);
    return Material(
      color: Renkler.yuzey,
      elevation: 3,
      shadowColor: const Color(0x330F2346),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Tema.kose),
        side: const BorderSide(color: Renkler.kenar),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    durak.ad,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Renkler.yazi),
                  ),
                ),
                IconButton(tooltip: 'Kapat', icon: const Icon(Icons.close), onPressed: onKapat),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                varis == null
                    ? 'Bu hatta bugün başka sefer yok.'
                    : '${hat.kod} · Sıradaki otobüs: ${kalanSureMetni(varis - simdi)} (yaklaşık ${ringSaatMetni(varis)})',
                style: const TextStyle(color: Renkler.yazi),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
