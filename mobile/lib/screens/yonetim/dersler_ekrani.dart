import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../core/turkiye_saati.dart';
import '../../models/yonetim.dart';
import '../../services/api_istemcisi.dart';
import '../../services/ders_yonetimi_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';

class DerslerEkrani extends StatefulWidget {
  const DerslerEkrani({super.key});

  @override
  State<DerslerEkrani> createState() => _DerslerEkraniState();
}

class _DerslerEkraniState extends State<DerslerEkrani> {
  int? _gun;
  int? _derslikId;
  late Future<List<YonetimDersi>> _dersler = DersYonetimiServisi.listele();
  late Future<DersSecenekleri> _secenekler = DersYonetimiServisi.secenekler();
  final Set<int> _silinenler = {};

  Future<void> _yenile() async {
    final yeni = DersYonetimiServisi.listele(gun: _gun, derslikId: _derslikId);
    setState(() {
      _dersler = yeni;
      _secenekler = DersYonetimiServisi.secenekler();
    });
    await yeni.catchError((_) => <YonetimDersi>[]);
  }

  void _filtrele({int? gun, int? derslikId}) {
    setState(() {
      _gun = gun;
      _derslikId = derslikId;
      _dersler = DersYonetimiServisi.listele(gun: _gun, derslikId: _derslikId);
    });
  }

  Future<void> _formuAc([YonetimDersi? ders]) async {
    final kaydedildi = await Navigator.pushNamed(context, '/yonetim/ders-form', arguments: ders);
    if (kaydedildi == true) _yenile();
  }

  Future<void> _sil(YonetimDersi ders) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dersi sil'),
        content: Text(
          '${ders.kod} ${ders.dersAdi} (${ders.gunAdi} ${ders.saatAraligi}) ders programından silinecek. Emin misiniz?',
        ),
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
    setState(() => _silinenler.add(ders.id));
    try {
      await DersYonetimiServisi.sil(ders.id);
      mesajci.showSnackBar(SnackBar(content: Text('${ders.kod} silindi.')));
      await _yenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hataMesaji(hata))));
    } finally {
      if (mounted) setState(() => _silinenler.remove(ders.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ders Programı')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _formuAc(),
        icon: const Icon(Icons.add),
        label: const Text('Ders Ekle'),
      ),
      body: RefreshIndicator(
        onRefresh: _yenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: sayfaDolgusu(context, alt: 88),
          children: [
            const SayfaBasligi(
              baslik: 'Ders Programı',
              aciklama: 'Dersleri gün, saat, derslik ve akademisyen bilgisiyle ekleyin, düzenleyin veya silin.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Tüm günler'),
                  selected: _gun == null,
                  onSelected: (_) => _filtrele(gun: null, derslikId: _derslikId),
                ),
                for (var gun = 1; gun <= 7; gun++)
                  ChoiceChip(
                    label: Text(TurkiyeSaati.kisaGunler[gun - 1]),
                    selected: _gun == gun,
                    onSelected: (_) => _filtrele(gun: gun, derslikId: _derslikId),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _derslikFiltresi(),
            const SizedBox(height: 16),
            _liste(),
          ],
        ),
      ),
    );
  }

  Widget _derslikFiltresi() {
    return FutureBuilder<DersSecenekleri>(
      future: _secenekler,
      builder: (context, durum) {
        final derslikler = durum.data?.derslikler ?? const <DerslikSecenegi>[];
        final secili = derslikler.any((d) => d.id == _derslikId) ? _derslikId : null;
        return DropdownButtonFormField<int?>(
          key: ValueKey('derslik-${derslikler.length}-$secili'),
          initialValue: secili,
          isExpanded: true,
          decoration: formAlaniStili('Derslik', Icons.meeting_room_outlined),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Tüm derslikler')),
            for (final derslik in derslikler)
              DropdownMenuItem<int?>(
                value: derslik.id,
                child: Text(derslik.etiket, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) => _filtrele(gun: _gun, derslikId: id),
        );
      },
    );
  }

  Widget _liste() {
    return FutureBuilder<List<YonetimDersi>>(
      future: _dersler,
      builder: (context, durum) {
        if (durum.connectionState != ConnectionState.done) {
          return const YukleniyorKarti();
        }
        if (durum.hasError) {
          return HataDurumu(hata: durum.error!, baslik: 'Dersler yüklenemedi', tekrarDene: _yenile);
        }

        final dersler = durum.data!;
        if (dersler.isEmpty) {
          return BosDurum(
            ikon: Icons.event_busy,
            baslik: 'Ders bulunamadı',
            aciklama: _gun == null && _derslikId == null
                ? 'Ders programında henüz ders yok. "Ders Ekle" ile ekleyebilirsiniz.'
                : 'Seçtiğiniz gün ve derslikte ders yok.',
          );
        }

        final gunler = [for (var gun = 1; gun <= 7; gun++) if (dersler.any((d) => d.gun == gun)) gun];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final gun in gunler) ...[
              BolumBasligi(gunAdlari[gun - 1]),
              PanelKart(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, ders) in dersler.where((d) => d.gun == gun).indexed) ...[
                      if (i > 0) const Divider(),
                      _DersSatiri(
                        ders: ders,
                        siliniyor: _silinenler.contains(ders.id),
                        onTap: () => _formuAc(ders),
                        onSil: () => _sil(ders),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        );
      },
    );
  }
}

class _DersSatiri extends StatelessWidget {
  const _DersSatiri({required this.ders, required this.siliniyor, required this.onTap, required this.onSil});

  final YonetimDersi ders;
  final bool siliniyor;
  final VoidCallback onTap;
  final VoidCallback onSil;

  @override
  Widget build(BuildContext context) {
    final akademisyen = ders.akademisyenAdi;
    return InkWell(
      onTap: siliniyor ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            SizedBox(
              width: 52,
              child: Column(
                children: [
                  Text(
                    TurkiyeSaati.saatMetni(ders.baslangic),
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Renkler.vurgu),
                  ),
                  Text(
                    TurkiyeSaati.saatMetni(ders.bitis),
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
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${ders.kod} · ${ders.dersAdi}',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
                      ),
                      if (ders.labMi) const Rozet.kullanici(metin: 'Lab'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(ders.yerMetni, style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk)),
                  Text(
                    akademisyen == null ? ders.grup : '${ders.grup} · $akademisyen',
                    style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk),
                  ),
                ],
              ),
            ),
            siliniyor
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    tooltip: 'Sil',
                    onPressed: onSil,
                    icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  ),
          ],
        ),
      ),
    );
  }
}
