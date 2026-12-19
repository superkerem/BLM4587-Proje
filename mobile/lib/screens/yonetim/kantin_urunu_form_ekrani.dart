import 'package:flutter/material.dart';

import '../../core/dogrulayicilar.dart';
import '../../models/yemekhane.dart';
import '../../services/api_istemcisi.dart';
import '../../services/yemekhane_servisi.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';

class KantinUrunuFormEkrani extends StatefulWidget {
  const KantinUrunuFormEkrani({super.key, this.urun, this.mekanId});

  final KantinUrunu? urun;
  final int? mekanId;

  @override
  State<KantinUrunuFormEkrani> createState() => _KantinUrunuFormEkraniState();
}

class _KantinUrunuFormEkraniState extends State<KantinUrunuFormEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final _adController = TextEditingController(text: widget.urun?.ad ?? '');
  late final _fiyatController = TextEditingController(
    text: widget.urun == null ? '' : KantinUrunu.fiyatGirdisi(widget.urun!.fiyat),
  );
  late int? _mekanId = widget.urun?.mekanId ?? widget.mekanId;
  late UrunKategorisi? _kategori = widget.urun?.kategori;
  late bool _mevcutMu = widget.urun?.mevcutMu ?? true;
  final Future<List<Kantin>> _kantinler = YemekhaneServisi.kantinler();

  bool _yukleniyor = false;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  bool get _duzenlemeMi => widget.urun != null;

  @override
  void dispose() {
    _adController.dispose();
    _fiyatController.dispose();
    super.dispose();
  }

  String? Function(T) _dogrula<T>(String alan, String? Function(T) kural) {
    return (deger) => _sunucuHatalari[alan] ?? kural(deger);
  }

  Future<void> _kaydet() async {
    _sunucuHatalari = {};
    setState(() => _genelHata = null);
    if (!_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    final mesajci = ScaffoldMessenger.of(context);
    final govde = YemekhaneServisi.urunGovdesi(
      mekanId: _mekanId,
      kategori: _kategori,
      ad: _adController.text,
      fiyat: _fiyatController.text,
      mevcutMu: _mevcutMu,
    );

    setState(() => _yukleniyor = true);
    try {
      final urun = _duzenlemeMi
          ? await YemekhaneServisi.urunGuncelle(widget.urun!.id, govde)
          : await YemekhaneServisi.urunEkle(govde);
      mesajci.showSnackBar(SnackBar(content: Text('${urun.ad} kaydedildi.')));
      navigator.pop(true);
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _genelHata = hata.mesaj;
        _sunucuHatalari = {...hata.alanHatalari};
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_duzenlemeMi ? 'Ürünü Düzenle' : 'Ürün Ekle')),
      body: ListView(
        padding: sayfaDolgusu(context),
        children: [
          PanelKart(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_genelHata != null) ...[
                    HataKutusu(mesaj: _genelHata!),
                    const SizedBox(height: 16),
                  ],
                  FutureBuilder<List<Kantin>>(
                    future: _kantinler,
                    builder: (context, durum) {
                      final kantinler = durum.data ?? const <Kantin>[];
                      final deger = kantinler.any((k) => k.id == _mekanId) ? _mekanId : null;
                      return DropdownButtonFormField<int>(
                        key: ValueKey(kantinler.length),
                        initialValue: deger,
                        isExpanded: true,
                        decoration: formAlaniStili('Kantin', Icons.storefront_outlined),
                        items: [
                          for (final kantin in kantinler) DropdownMenuItem(value: kantin.id, child: Text(kantin.ad)),
                        ],
                        onChanged: (id) => setState(() {
                          _mekanId = id;
                          _sunucuHatalari.remove('mekanid');
                        }),
                        validator: _dogrula<int?>('mekanid', Dogrulayicilar.kantinSecimi),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<UrunKategorisi>(
                    initialValue: _kategori,
                    isExpanded: true,
                    decoration: formAlaniStili('Kategori', Icons.category_outlined),
                    items: [
                      for (final kategori in UrunKategorisi.values)
                        DropdownMenuItem(value: kategori, child: Text(kategori.etiket)),
                    ],
                    onChanged: (kategori) => setState(() {
                      _kategori = kategori;
                      _sunucuHatalari.remove('kategori');
                    }),
                    validator: _dogrula<UrunKategorisi?>('kategori', Dogrulayicilar.kategoriSecimi),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _adController,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: formAlaniStili('Ürün Adı', Icons.local_cafe_outlined),
                    onChanged: (_) => _sunucuHatalari.remove('ad'),
                    validator: _dogrula<String?>('ad', Dogrulayicilar.urunAdi),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _fiyatController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: formAlaniStili('Fiyat (₺)', Icons.payments_outlined, ipucu: 'Örnek: 45 ya da 42,50'),
                    onChanged: (_) => _sunucuHatalari.remove('fiyat'),
                    onFieldSubmitted: (_) => _kaydet(),
                    validator: _dogrula<String?>('fiyat', Dogrulayicilar.fiyat),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Satışta'),
                    subtitle: Text(_mevcutMu ? 'Ürün kantin menüsünde satışta görünür.' : 'Ürün "Tükendi" olarak görünür.'),
                    value: _mevcutMu,
                    onChanged: (deger) => setState(() => _mevcutMu = deger),
                  ),
                  const SizedBox(height: 16),
                  AnaButon(metin: _duzenlemeMi ? 'Kaydet' : 'Ürünü Ekle', yukleniyor: _yukleniyor, onPressed: _kaydet),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
