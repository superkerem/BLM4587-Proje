import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/dogrulayicilar.dart';
import '../../models/yonetim.dart';
import '../../services/api_istemcisi.dart';
import '../../services/masa_yonetimi_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';
import 'masalar_ekrani.dart';

class MasaFormEkrani extends StatefulWidget {
  const MasaFormEkrani({super.key, this.masa});

  final YonetimMasasi? masa;

  @override
  State<MasaFormEkrani> createState() => _MasaFormEkraniState();
}

class _MasaFormEkraniState extends State<MasaFormEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final _masaNoController = TextEditingController(text: widget.masa?.masaNo ?? '');
  late final _katController = TextEditingController(text: '${widget.masa?.kat ?? 1}');
  late final _kapasiteController = TextEditingController(text: '${widget.masa?.kapasite ?? 1}');
  late bool _prizVarMi = widget.masa?.prizVarMi ?? false;
  late bool _aktifMi = widget.masa?.aktifMi ?? true;

  bool _yukleniyor = false;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  bool get _duzenlemeMi => widget.masa != null;

  @override
  void dispose() {
    _masaNoController.dispose();
    _katController.dispose();
    _kapasiteController.dispose();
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
    final govde = MasaYonetimiServisi.govdeOlustur(
      masaNo: _masaNoController.text,
      kat: int.parse(_katController.text.trim()),
      kapasite: int.parse(_kapasiteController.text.trim()),
      prizVarMi: _prizVarMi,
      aktifMi: _aktifMi,
    );

    setState(() => _yukleniyor = true);
    try {
      if (_duzenlemeMi) {
        final sonuc = await MasaYonetimiServisi.guncelle(widget.masa!.id, govde);
        if (!mounted) return;
        if (widget.masa!.aktifMi && !sonuc.masa.aktifMi && sonuc.ileriRezervasyonSayisi > 0) {
          await ileriRezervasyonUyarisi(context, sonuc);
        } else {
          mesajci.showSnackBar(SnackBar(content: Text('Masa ${sonuc.masa.masaNo} kaydedildi.')));
        }
      } else {
        final masa = await MasaYonetimiServisi.ekle(govde);
        mesajci.showSnackBar(SnackBar(content: Text('Masa ${masa.masaNo} eklendi.')));
      }
      navigator.pop(true);
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _genelHata = hataMesaji(hata);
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
      appBar: AppBar(title: Text(_duzenlemeMi ? 'Masayı Düzenle' : 'Masa Ekle')),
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
                  TextFormField(
                    controller: _masaNoController,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: formAlaniStili('Masa No', Icons.tag, ipucu: '2-15'),
                    onChanged: (_) => _sunucuHatalari.remove('masano'),
                    validator: _dogrula<String?>('masano', Dogrulayicilar.masaNo),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _katController,
                          keyboardType: const TextInputType.numberWithOptions(signed: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^-?\d{0,2}'))],
                          textInputAction: TextInputAction.next,
                          decoration: formAlaniStili('Kat', Icons.layers_outlined, ipucu: '0 zemin, -1 bodrum'),
                          onChanged: (_) => _sunucuHatalari.remove('kat'),
                          validator: _dogrula<String?>('kat', Dogrulayicilar.masaKati),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _kapasiteController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: formAlaniStili('Kapasite', Icons.event_seat_outlined),
                          onChanged: (_) => _sunucuHatalari.remove('kapasite'),
                          validator: _dogrula<String?>('kapasite', Dogrulayicilar.masaKapasitesi),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Priz var'),
                    value: _prizVarMi,
                    onChanged: (deger) => setState(() => _prizVarMi = deger),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Kullanımda'),
                    subtitle: Text(
                      _aktifMi ? 'Öğrenciler bu masayı görebilir ve ayırabilir.' : 'Masa kapalı; öğrencilere gösterilmez.',
                    ),
                    value: _aktifMi,
                    onChanged: (deger) => setState(() => _aktifMi = deger),
                  ),
                  const SizedBox(height: 16),
                  AnaButon(
                    metin: _duzenlemeMi ? 'Kaydet' : 'Masayı Ekle',
                    yukleniyor: _yukleniyor,
                    onPressed: _kaydet,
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
