import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../models/yonetim.dart';
import '../../services/api_istemcisi.dart';
import '../../services/masa_yonetimi_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';

class MasalarEkrani extends StatefulWidget {
  const MasalarEkrani({super.key});

  @override
  State<MasalarEkrani> createState() => _MasalarEkraniState();
}

class _MasalarEkraniState extends State<MasalarEkrani> {
  late Future<List<YonetimMasasi>> _masalar = MasaYonetimiServisi.listele();
  final Set<int> _islemdekiler = {};

  Future<void> _yenile() async {
    final yeni = MasaYonetimiServisi.listele();
    setState(() => _masalar = yeni);
    await yeni.catchError((_) => <YonetimMasasi>[]);
  }

  Future<void> _formuAc([YonetimMasasi? masa]) async {
    final kaydedildi = await Navigator.pushNamed(context, '/yonetim/masa-form', arguments: masa);
    if (kaydedildi == true) _yenile();
  }

  Future<void> _durumDegistir(YonetimMasasi masa) async {
    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _islemdekiler.add(masa.id));
    try {
      final sonuc = await MasaYonetimiServisi.durumDegistir(masa.id, !masa.aktifMi);
      if (!mounted) return;
      if (!sonuc.masa.aktifMi && sonuc.ileriRezervasyonSayisi > 0) {
        await ileriRezervasyonUyarisi(context, sonuc);
      } else {
        mesajci.showSnackBar(SnackBar(
          content: Text(sonuc.masa.aktifMi ? '${masa.masaNo} kullanıma açıldı.' : '${masa.masaNo} kapatıldı.'),
        ));
      }
      await _yenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hataMesaji(hata))));
    } finally {
      if (mounted) setState(() => _islemdekiler.remove(masa.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kütüphane Masaları')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formuAc(),
        icon: const Icon(Icons.add),
        label: const Text('Masa Ekle'),
      ),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: sayfaDolgusu(context, alt: 88),
          children: [
            const SayfaBasligi(
              baslik: 'Kütüphane Masaları',
              aciklama: 'Kapatılan masalar öğrencilerin masa listesinde ve doluluk oranında görünmez, rezerve edilemez.',
            ),
            FutureBuilder<List<YonetimMasasi>>(
              future: _masalar,
              builder: (context, durum) {
                if (durum.connectionState != ConnectionState.done) {
                  return const YukleniyorKarti();
                }
                if (durum.hasError) {
                  return HataDurumu(hata: durum.error!, baslik: 'Masalar yüklenemedi', tekrarDene: _yenile);
                }
                final masalar = durum.data!;
                if (masalar.isEmpty) {
                  return const BosDurum(
                    ikon: Icons.table_restaurant_outlined,
                    baslik: 'Henüz masa yok',
                    aciklama: 'Sağ alttaki "Masa Ekle" ile ilk masayı ekleyin.',
                  );
                }
                return _icerik(masalar);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _icerik(List<YonetimMasasi> masalar) {
    final katlar = masalar.map((m) => m.kat).toSet().toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KatOzeti(katlar: katlar, masalar: masalar),
        const SizedBox(height: 24),
        for (final kat in katlar) ...[
          BolumBasligi(katAdi(kat)),
          PanelKart(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, masa) in masalar.where((m) => m.kat == kat).indexed) ...[
                  if (i > 0) const Divider(),
                  _MasaSatiri(
                    masa: masa,
                    islemde: _islemdekiler.contains(masa.id),
                    onTap: () => _formuAc(masa),
                    onDurum: () => _durumDegistir(masa),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}

Future<void> ileriRezervasyonUyarisi(BuildContext context, MasaIslemSonucu sonuc) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('${sonuc.masa.masaNo} kapatıldı'),
      content: Text(
        'Bu masada ileri tarihli ${sonuc.ileriRezervasyonSayisi} rezervasyon var. '
        'Masa kapalıyken yeni rezervasyon yapılamaz; mevcut rezervasyon sahiplerine haber vermeyi unutmayın.',
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tamam'))],
    ),
  );
}

class _KatOzeti extends StatelessWidget {
  const _KatOzeti({required this.katlar, required this.masalar});

  final List<int> katlar;
  final List<YonetimMasasi> masalar;

  @override
  Widget build(BuildContext context) {
    final acik = masalar.where((m) => m.aktifMi).length;
    return PanelKart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Toplam ${masalar.length} masa · $acik açık · ${masalar.length - acik} kapalı',
            style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kat in katlar)
                _KatKutusu(
                  ad: katAdi(kat),
                  acik: masalar.where((m) => m.kat == kat && m.aktifMi).length,
                  kapali: masalar.where((m) => m.kat == kat && !m.aktifMi).length,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KatKutusu extends StatelessWidget {
  const _KatKutusu({required this.ad, required this.acik, required this.kapali});

  final String ad;
  final int acik;
  final int kapali;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Renkler.vurguAcik,
        borderRadius: BorderRadius.circular(Tema.kose),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(ad, style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.vurguKoyu)),
          const SizedBox(height: 2),
          Text('$acik açık · $kapali kapalı', style: const TextStyle(fontSize: 13, color: Renkler.vurgu)),
        ],
      ),
    );
  }
}

class _MasaSatiri extends StatelessWidget {
  const _MasaSatiri({required this.masa, required this.islemde, required this.onTap, required this.onDurum});

  final YonetimMasasi masa;
  final bool islemde;
  final VoidCallback onTap;
  final VoidCallback onDurum;

  @override
  Widget build(BuildContext context) {
    final renk = masa.aktifMi ? Renkler.yazi : Renkler.yaziSoluk;
    return InkWell(
      onTap: islemde ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        child: Row(
          children: [
            Icon(
              Icons.table_restaurant_outlined,
              color: masa.aktifMi ? Renkler.vurgu : Renkler.yaziSoluk,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Masa ${masa.masaNo}', style: TextStyle(fontWeight: FontWeight.w600, color: renk)),
                      if (!masa.aktifMi) const Rozet.kullanici(metin: 'Kapalı'),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${masa.kapasite} kişilik${masa.prizVarMi ? ' · Priz var' : ''}',
                    style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk),
                  ),
                ],
              ),
            ),
            if (islemde)
              const Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else
              masa.aktifMi
                  ? OutlinedButton(onPressed: onDurum, child: const Text('Kapat'))
                  : FilledButton.tonal(onPressed: onDurum, child: const Text('Aç')),
          ],
        ),
      ),
    );
  }
}
