import 'package:flutter/material.dart';

import '../../core/moduller.dart';
import '../../core/tema.dart';
import '../../core/turkiye_saati.dart';
import '../../models/yemekhane.dart';
import '../../services/yemekhane_servisi.dart';
import '../../widgets/panel_ogeleri.dart';

DateTime _gunBasi(DateTime t) => DateTime(t.year, t.month, t.day);

bool _ayniGun(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String _kisaTarih(DateTime gun) => '${gun.day} ${TurkceTarih.aylar[gun.month - 1]}';

class YemekhaneEkrani extends StatelessWidget {
  const YemekhaneEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final modul = Moduller.yemekhane;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(modul.baslik),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.restaurant_menu), text: 'Yemek Menüsü'),
              Tab(icon: Icon(Icons.storefront), text: 'Kantinler'),
            ],
          ),
        ),
        body: const TabBarView(children: [_MenuSekmesi(), _KantinSekmesi()]),
      ),
    );
  }
}

class _MenuSekmesi extends StatefulWidget {
  const _MenuSekmesi();

  @override
  State<_MenuSekmesi> createState() => _MenuSekmesiState();
}

class _MenuSekmesiState extends State<_MenuSekmesi> with AutomaticKeepAliveClientMixin {
  final DateTime _bugun = _gunBasi(TurkiyeSaati.simdi());
  late DateTime _seciliGun = _bugun;
  OgunTuru _ogun = OgunTuru.ogle;
  late Future<List<YemekMenusu>> _menuler = YemekhaneServisi.haftalik(_seciliGun, _ogun);
  final Future<List<YemekhaneBinasi>> _binalar = YemekhaneServisi.binalar();

  @override
  bool get wantKeepAlive => true;

  DateTime get _haftaBasi => _seciliGun.subtract(Duration(days: _seciliGun.weekday - 1));

  int get _gunSayisi => _ogun == OgunTuru.aksam ? 7 : 5;

  void _yukle() {
    _menuler = YemekhaneServisi.haftalik(_seciliGun, _ogun);
  }

  Future<void> _yenile() async {
    setState(_yukle);
    await _menuler.catchError((_) => <YemekMenusu>[]);
  }

  void _ogunSec(OgunTuru ogun) {
    if (ogun == _ogun) return;
    setState(() {
      _ogun = ogun;
      _yukle();
    });
  }

  void _haftaDegistir(int hafta) {
    setState(() {
      _seciliGun = _haftaBasi.add(Duration(days: 7 * hafta));
      _yukle();
    });
  }

  void _gunSec(DateTime gun) => setState(() => _seciliGun = gun);

  void _bugune() {
    setState(() {
      _seciliGun = _bugun;
      _yukle();
    });
  }

  String _gunEtiketi(DateTime gun) {
    final ad = '${_kisaTarih(gun)} ${TurkceTarih.gunler[gun.weekday - 1]}';
    if (_ayniGun(gun, _bugun)) return 'Bugün · $ad';
    if (_ayniGun(gun, _bugun.add(const Duration(days: 1)))) return 'Yarın · $ad';
    return ad;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final haftaBasi = _haftaBasi;
    final haftaGunleri = [for (var i = 0; i < _gunSayisi; i++) haftaBasi.add(Duration(days: i))];

    return RefreshIndicator(
      onRefresh: _yenile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<OgunTuru>(
              segments: const [
                ButtonSegment(value: OgunTuru.ogle, label: Text('Öğle'), icon: Icon(Icons.wb_sunny_outlined)),
                ButtonSegment(value: OgunTuru.aksam, label: Text('Akşam'), icon: Icon(Icons.nights_stay_outlined)),
              ],
              selected: {_ogun},
              showSelectedIcon: false,
              onSelectionChanged: (secim) => _ogunSec(secim.first),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                tooltip: 'Önceki hafta',
                onPressed: () => _haftaDegistir(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_kisaTarih(haftaBasi)} - ${_kisaTarih(haftaGunleri.last)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
                ),
              ),
              IconButton(
                tooltip: 'Sonraki hafta',
                onPressed: () => _haftaDegistir(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (final gun in haftaGunleri)
                ChoiceChip(
                  label: Text('${TurkiyeSaati.kisaGunler[gun.weekday - 1]} ${gun.day}'),
                  selected: _ayniGun(gun, _seciliGun),
                  onSelected: (_) => _gunSec(gun),
                ),
            ],
          ),
          if (!_ayniGun(_seciliGun, _bugun))
            Center(child: TextButton(onPressed: _bugune, child: const Text('Bugüne dön'))),
          const SizedBox(height: 16),
          BolumBasligi('${_ogun.etiket} Menüsü · ${_gunEtiketi(_seciliGun)}'),
          FutureBuilder<List<YemekMenusu>>(
            future: _menuler,
            builder: (context, durum) {
              if (durum.connectionState != ConnectionState.done) {
                return const PanelKart(child: Center(child: CircularProgressIndicator()));
              }
              if (durum.hasError) {
                return BosDurum(
                  ikon: Icons.cloud_off,
                  baslik: 'Menü yüklenemedi',
                  aciklama: durum.error.toString(),
                  dugmeMetni: 'Tekrar Dene',
                  dugmeyeBasilinca: _yenile,
                );
              }

              final menu = durum.data!.where((m) => _ayniGun(m.tarih, _seciliGun)).firstOrNull;
              if (menu == null) {
                final haftaSonuMu = _seciliGun.weekday >= DateTime.saturday;
                return BosDurum(
                  ikon: Icons.event_busy,
                  baslik: 'Bu gün için ${_ogun.etiket.toLowerCase()} menüsü yok',
                  aciklama: _ogun == OgunTuru.ogle && haftaSonuMu
                      ? 'Hafta sonları öğle menüsü yayımlanmıyor, akşam menüsüne bakabilirsiniz.'
                      : 'Bu günün menüsü henüz yüklenmedi.',
                );
              }
              return _MenuKarti(menu: menu, kaloriGoster: _ogun == OgunTuru.ogle);
            },
          ),
          const SizedBox(height: 12),
          FutureBuilder<List<YemekhaneBinasi>>(
            future: _binalar,
            builder: (context, durum) {
              final binalar = durum.data ?? const <YemekhaneBinasi>[];
              return Column(children: [for (final bina in binalar) _YemekhaneBinasiSatiri(bina: bina)]);
            },
          ),
        ],
      ),
    );
  }
}

class _MenuKarti extends StatelessWidget {
  const _MenuKarti({required this.menu, required this.kaloriGoster});

  final YemekMenusu menu;
  final bool kaloriGoster;

  @override
  Widget build(BuildContext context) {
    final vejetaryen = menu.vejetaryenSecenek;
    return PanelKart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final yemek in menu.yemekler) _MenuSatiri(yemek: yemek, kaloriGoster: kaloriGoster),
          if (vejetaryen != null && vejetaryen.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.eco_outlined, size: 18, color: Renkler.vurgu),
                const SizedBox(width: 6),
                Expanded(child: Text('Vejetaryen: $vejetaryen', style: const TextStyle(color: Renkler.vurgu))),
              ],
            ),
          ],
          if (kaloriGoster && menu.kalori != null) ...[
            const Divider(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: Rozet(
                metin: 'Toplam ${menu.kalori} kcal',
                arkaPlan: Renkler.vurguAcik,
                yaziRengi: Renkler.vurguKoyu,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MenuSatiri extends StatelessWidget {
  const _MenuSatiri({required this.yemek, required this.kaloriGoster});

  final MenuYemegi yemek;
  final bool kaloriGoster;

  @override
  Widget build(BuildContext context) {
    final kalori = kaloriGoster ? yemek.kalori : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              yemek.etiket,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Renkler.yaziSoluk),
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: yemek.ad,
                style: const TextStyle(fontWeight: FontWeight.w500, color: Renkler.yazi),
                children: [
                  if (kalori != null)
                    TextSpan(
                      text: '  $kalori kcal',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: Renkler.yaziSoluk),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _YemekhaneBinasiSatiri extends StatelessWidget {
  const _YemekhaneBinasiSatiri({required this.bina});

  final YemekhaneBinasi bina;

  @override
  Widget build(BuildContext context) {
    return PanelKart(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.restaurant, color: Renkler.vurgu),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Yemekhane', style: TextStyle(fontSize: 12, color: Renkler.yaziSoluk)),
                Text(bina.ad, style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Haritada göster',
            onPressed: () => Navigator.pushNamed(context, '/kampus/harita', arguments: bina.id),
            icon: const Icon(Icons.place_outlined, color: Renkler.vurgu),
          ),
        ],
      ),
    );
  }
}

class _KantinSekmesi extends StatefulWidget {
  const _KantinSekmesi();

  @override
  State<_KantinSekmesi> createState() => _KantinSekmesiState();
}

class _KantinSekmesiState extends State<_KantinSekmesi> with AutomaticKeepAliveClientMixin {
  late Future<List<Kantin>> _kantinler = YemekhaneServisi.kantinler();

  @override
  bool get wantKeepAlive => true;

  Future<void> _yenile() async {
    setState(() => _kantinler = YemekhaneServisi.kantinler());
    await _kantinler.catchError((_) => <Kantin>[]);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: _yenile,
      child: FutureBuilder<List<Kantin>>(
        future: _kantinler,
        builder: (context, durum) {
          final Widget icerik;
          if (durum.connectionState != ConnectionState.done) {
            icerik = const PanelKart(child: Center(child: CircularProgressIndicator()));
          } else if (durum.hasError) {
            icerik = BosDurum(
              ikon: Icons.cloud_off,
              baslik: 'Kantinler yüklenemedi',
              aciklama: durum.error.toString(),
              dugmeMetni: 'Tekrar Dene',
              dugmeyeBasilinca: _yenile,
            );
          } else if (durum.data!.isEmpty) {
            icerik = const BosDurum(
              ikon: Icons.storefront,
              baslik: 'Kayıtlı kantin yok',
              aciklama: 'Kampüs kantinleri eklendiğinde burada listelenecek.',
            );
          } else {
            icerik = Column(children: [for (final kantin in durum.data!) _KantinKarti(kantin: kantin)]);
          }

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [icerik],
          );
        },
      ),
    );
  }
}

class _KantinKarti extends StatelessWidget {
  const _KantinKarti({required this.kantin});

  final Kantin kantin;

  @override
  Widget build(BuildContext context) {
    final kategoriler = kantin.kategoriler;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PanelKart(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.storefront, color: Renkler.vurgu),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    kantin.ad,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Renkler.yazi),
                  ),
                ),
                IconButton(
                  tooltip: 'Haritada göster',
                  onPressed: () => Navigator.pushNamed(context, '/kampus/harita', arguments: kantin.id),
                  icon: const Icon(Icons.place_outlined, color: Renkler.vurgu),
                ),
              ],
            ),
            if (kategoriler.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Henüz ürün yok', style: TextStyle(color: Renkler.yaziSoluk)),
              ),
            for (final kategori in kategoriler) ...[
              const SizedBox(height: 12),
              Text(kategori.key.etiket, style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.vurgu)),
              for (final urun in kategori.value) _UrunSatiri(urun: urun),
            ],
          ],
        ),
      ),
    );
  }
}

class _UrunSatiri extends StatelessWidget {
  const _UrunSatiri({required this.urun});

  final KantinUrunu urun;

  @override
  Widget build(BuildContext context) {
    final renk = urun.mevcutMu ? Renkler.yazi : Renkler.yaziSoluk;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Renkler.kenar))),
      child: Row(
        children: [
          Expanded(child: Text(urun.ad, style: TextStyle(color: renk))),
          if (!urun.mevcutMu) ...[
            const Rozet.kullanici(metin: 'Tükendi'),
            const SizedBox(width: 8),
          ],
          Text(urun.fiyatMetni, style: TextStyle(fontWeight: FontWeight.w600, color: renk)),
        ],
      ),
    );
  }
}
