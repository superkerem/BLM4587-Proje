import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../models/yemekhane.dart';
import '../../services/api_istemcisi.dart';
import '../../services/yemekhane_servisi.dart';
import '../../widgets/panel_ogeleri.dart';

class KantinMenusuEkrani extends StatefulWidget {
  const KantinMenusuEkrani({super.key});

  @override
  State<KantinMenusuEkrani> createState() => _KantinMenusuEkraniState();
}

class _KantinMenusuEkraniState extends State<KantinMenusuEkrani> {
  late Future<List<Kantin>> _kantinler = YemekhaneServisi.kantinler();
  int? _seciliKantinId;
  final Set<int> _islemdekiler = {};

  Future<void> _yenile() async {
    setState(() => _kantinler = YemekhaneServisi.kantinler());
    await _kantinler.catchError((_) => <Kantin>[]);
  }

  Future<void> _formuAc({KantinUrunu? urun, int? mekanId}) async {
    final kaydedildi = await Navigator.pushNamed(
      context,
      '/yonetim/kantin-urunu-form',
      arguments: urun ?? mekanId,
    );
    if (kaydedildi == true) _yenile();
  }

  Future<void> _durumDegistir(KantinUrunu urun) async {
    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _islemdekiler.add(urun.id));
    try {
      final yeni = await YemekhaneServisi.durumDegistir(urun.id);
      mesajci.showSnackBar(SnackBar(
        content: Text(yeni.mevcutMu ? '${yeni.ad} yeniden satışta.' : '${yeni.ad} tükendi olarak işaretlendi.'),
      ));
      await _yenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _islemdekiler.remove(urun.id));
    }
  }

  Future<void> _sil(KantinUrunu urun) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ürünü sil'),
        content: Text('"${urun.ad}" kantin menüsünden kalıcı olarak silinecek. Emin misiniz?'),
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
    setState(() => _islemdekiler.add(urun.id));
    try {
      await YemekhaneServisi.urunSil(urun.id);
      mesajci.showSnackBar(SnackBar(content: Text('${urun.ad} silindi.')));
      await _yenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    } finally {
      if (mounted) setState(() => _islemdekiler.remove(urun.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Kantin>>(
      future: _kantinler,
      builder: (context, durum) {
        final kantinler = durum.data ?? const <Kantin>[];
        final secili = kantinler.where((k) => k.id == _seciliKantinId).firstOrNull ?? kantinler.firstOrNull;

        return Scaffold(
          appBar: AppBar(title: const Text('Kantin Menüsü')),
          floatingActionButton: secili == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _formuAc(mekanId: secili.id),
                  icon: const Icon(Icons.add),
                  label: const Text('Ürün Ekle'),
                ),
          body: RefreshIndicator(
            onRefresh: _yenile,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                const SayfaBasligi(
                  baslik: 'Kantin Menüsü',
                  aciklama: 'Kantinlerdeki ürünleri ve fiyatları ekleyin, düzenleyin ya da tükendi olarak işaretleyin.',
                ),
                _icerik(durum, kantinler, secili),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _icerik(AsyncSnapshot<List<Kantin>> durum, List<Kantin> kantinler, Kantin? secili) {
    if (durum.connectionState != ConnectionState.done) {
      return const PanelKart(child: Center(child: CircularProgressIndicator()));
    }
    if (durum.hasError) {
      return BosDurum(
        ikon: Icons.cloud_off,
        baslik: 'Kantinler yüklenemedi',
        aciklama: durum.error.toString(),
        dugmeMetni: 'Tekrar Dene',
        dugmeyeBasilinca: _yenile,
      );
    }
    if (secili == null) {
      return const BosDurum(
        ikon: Icons.storefront,
        baslik: 'Kayıtlı kantin yok',
        aciklama: 'Haritada kantin türünde bir mekan olduğunda ürünleri buradan yönetebilirsiniz.',
      );
    }

    final kategoriler = secili.kategoriler;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kantinler.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final kantin in kantinler)
                ChoiceChip(
                  label: Text(kantin.ad),
                  selected: kantin.id == secili.id,
                  onSelected: (_) => setState(() => _seciliKantinId = kantin.id),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        BolumBasligi(secili.ad),
        if (kategoriler.isEmpty)
          const BosDurum(
            ikon: Icons.shopping_basket_outlined,
            baslik: 'Henüz ürün yok',
            aciklama: 'Sağ alttaki "Ürün Ekle" ile ilk ürünü ekleyin.',
          ),
        for (final kategori in kategoriler) ...[
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            child: Text(kategori.key.etiket, style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.vurgu)),
          ),
          PanelKart(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < kategori.value.length; i++) ...[
                  if (i > 0) const Divider(),
                  _UrunSatiri(
                    urun: kategori.value[i],
                    islemde: _islemdekiler.contains(kategori.value[i].id),
                    onDuzenle: () => _formuAc(urun: kategori.value[i]),
                    onDurum: () => _durumDegistir(kategori.value[i]),
                    onSil: () => _sil(kategori.value[i]),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _UrunSatiri extends StatelessWidget {
  const _UrunSatiri({
    required this.urun,
    required this.islemde,
    required this.onDuzenle,
    required this.onDurum,
    required this.onSil,
  });

  final KantinUrunu urun;
  final bool islemde;
  final VoidCallback onDuzenle;
  final VoidCallback onDurum;
  final VoidCallback onSil;

  @override
  Widget build(BuildContext context) {
    final renk = urun.mevcutMu ? Renkler.yazi : Renkler.yaziSoluk;
    return InkWell(
      onTap: islemde ? null : onDuzenle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(urun.ad, style: TextStyle(fontWeight: FontWeight.w600, color: renk)),
                  const SizedBox(height: 2),
                  Text(urun.fiyatMetni, style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk)),
                ],
              ),
            ),
            if (islemde)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else ...[
              urun.mevcutMu
                  ? OutlinedButton(onPressed: onDurum, child: const Text('Satışta'))
                  : FilledButton.tonal(onPressed: onDurum, child: const Text('Tükendi')),
              IconButton(
                tooltip: 'Sil',
                onPressed: onSil,
                icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
