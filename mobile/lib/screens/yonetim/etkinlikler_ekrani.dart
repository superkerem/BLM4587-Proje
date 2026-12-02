import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../models/etkinlik.dart';
import '../../services/api_istemcisi.dart';
import '../../services/etkinlik_servisi.dart';
import '../../widgets/panel_ogeleri.dart';

// Yönetici için etkinlik listesi: yaklaşan ve geçmiş etkinlikler, ekleme, düzenleme ve silme.
class EtkinlikYonetimiEkrani extends StatefulWidget {
  const EtkinlikYonetimiEkrani({super.key});

  @override
  State<EtkinlikYonetimiEkrani> createState() => _EtkinlikYonetimiEkraniState();
}

class _EtkinlikYonetimiEkraniState extends State<EtkinlikYonetimiEkrani> {
  late Future<List<Etkinlik>> _etkinlikler = EtkinlikServisi.listele();
  final Set<int> _silinenler = {};
  bool _gecmisler = false;

  Future<void> _yenile() async {
    final yeni = EtkinlikServisi.listele();
    setState(() {
      _etkinlikler = yeni;
    });
    try {
      await yeni;
    } catch (_) {
      // Hata FutureBuilder içinde gösterilir.
    }
  }

  Future<void> _formuAc([Etkinlik? etkinlik]) async {
    final kaydedildi = await Navigator.pushNamed(context, '/yonetim/etkinlik-form', arguments: etkinlik);
    if (kaydedildi == true) _yenile();
  }

  void _haritadaGoster(Etkinlik etkinlik) {
    Navigator.pushNamed(context, '/kampus/harita', arguments: etkinlik.mekanId);
  }

  Future<void> _sil(Etkinlik etkinlik) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Etkinliği sil'),
        content: Text('"${etkinlik.baslik}" etkinliği kalıcı olarak silinecek. Emin misiniz?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (onay != true || !mounted) return;

    final mesajci = ScaffoldMessenger.of(context);
    setState(() {
      _silinenler.add(etkinlik.id);
    });
    try {
      await EtkinlikServisi.sil(etkinlik.id);
      mesajci.showSnackBar(const SnackBar(content: Text('Etkinlik silindi.')));
      await _yenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) {
        setState(() {
          _silinenler.remove(etkinlik.id);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Etkinlik Yönetimi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formuAc(),
        icon: const Icon(Icons.add),
        label: const Text('Etkinlik Ekle'),
      ),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            const SayfaBasligi(
              baslik: 'Etkinlik Yönetimi',
              aciklama: 'Topluluk etkinliklerini ekleyin, düzenleyin veya silin.',
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Yaklaşan'), icon: Icon(Icons.upcoming_outlined)),
                ButtonSegment(value: true, label: Text('Geçmiş'), icon: Icon(Icons.history)),
              ],
              selected: {_gecmisler},
              onSelectionChanged: (secim) => setState(() => _gecmisler = secim.first),
            ),
            const SizedBox(height: 16),
            _etkinlikListesi(),
          ],
        ),
      ),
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

        // API hepsini tarihe göre sıralı döndürür; geçmişleri en yeniden eskiye gösteriyoruz.
        final etkinlikler = durum.data!.where((e) => e.gectiMi == _gecmisler).toList();
        if (_gecmisler) {
          etkinlikler.sort((a, b) => b.tarih.compareTo(a.tarih));
        }

        if (etkinlikler.isEmpty) {
          return BosDurum(
            ikon: Icons.event_busy_outlined,
            baslik: _gecmisler ? 'Geçmiş etkinlik yok' : 'Yaklaşan etkinlik yok',
            aciklama: _gecmisler
                ? 'Tarihi geçen etkinlikler burada listelenir.'
                : 'Yeni bir etkinliği "Etkinlik Ekle" düğmesiyle ekleyebilirsiniz.',
          );
        }

        return Column(
          children: [
            for (final etkinlik in etkinlikler)
              _EtkinlikKarti(
                etkinlik: etkinlik,
                siliniyor: _silinenler.contains(etkinlik.id),
                onTap: () => _formuAc(etkinlik),
                onHarita: etkinlik.haritadaVarMi ? () => _haritadaGoster(etkinlik) : null,
                onSil: () => _sil(etkinlik),
              ),
          ],
        );
      },
    );
  }
}

class _EtkinlikKarti extends StatelessWidget {
  const _EtkinlikKarti({
    required this.etkinlik,
    required this.siliniyor,
    required this.onTap,
    required this.onHarita,
    required this.onSil,
  });

  final Etkinlik etkinlik;
  final bool siliniyor;
  final VoidCallback onTap;
  final VoidCallback? onHarita;
  final VoidCallback onSil;

  @override
  Widget build(BuildContext context) {
    final t = etkinlik.tarih;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Tema.kose),
        child: PanelKart(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: etkinlik.gectiMi ? Renkler.arka : Renkler.vurguAcik,
                  borderRadius: BorderRadius.circular(Tema.kose),
                ),
                child: Column(
                  children: [
                    Text(
                      '${t.day}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: etkinlik.gectiMi ? Renkler.yaziSoluk : Renkler.vurgu,
                      ),
                    ),
                    Text(
                      TurkceTarih.kisaAy(t),
                      style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      etkinlik.baslik,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Renkler.yazi),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      etkinlik.toplulukAdi,
                      style: const TextStyle(fontSize: 13, color: Renkler.vurgu, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${TurkceTarih.gunler[t.weekday - 1]} ${etkinlik.saat} · ${etkinlik.konum}',
                      style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
                    ),
                  ],
                ),
              ),
              if (onHarita != null)
                IconButton(
                  onPressed: onHarita,
                  tooltip: 'Haritada göster',
                  icon: const Icon(Icons.map_outlined, color: Renkler.yaziSoluk),
                ),
              siliniyor
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : IconButton(
                      onPressed: onSil,
                      tooltip: 'Sil',
                      icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
