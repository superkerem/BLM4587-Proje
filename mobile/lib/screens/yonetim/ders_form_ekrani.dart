import 'package:flutter/material.dart';

import '../../core/dogrulayicilar.dart';
import '../../core/turkiye_saati.dart';
import '../../models/yonetim.dart';
import '../../services/api_istemcisi.dart';
import '../../services/ders_yonetimi_servisi.dart';
import '../../widgets/durum_ogeleri.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';
import '../../widgets/sayfa_dolgusu.dart';

class DersFormEkrani extends StatefulWidget {
  const DersFormEkrani({super.key, this.ders});

  final YonetimDersi? ders;

  @override
  State<DersFormEkrani> createState() => _DersFormEkraniState();
}

class _DersFormEkraniState extends State<DersFormEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final _kodController = TextEditingController(text: widget.ders?.kod ?? '');
  late final _adController = TextEditingController(text: widget.ders?.dersAdi ?? '');
  late final _grupController = TextEditingController(text: widget.ders?.grup ?? '');
  late final _baslangicController = TextEditingController(text: _saatMetni(widget.ders?.baslangic));
  late final _bitisController = TextEditingController(text: _saatMetni(widget.ders?.bitis));

  late bool _labMi = widget.ders?.labMi ?? false;
  late int? _gun = widget.ders?.gun;
  late int? _baslangic = widget.ders?.baslangic;
  late int? _bitis = widget.ders?.bitis;
  late int? _derslikId = widget.ders?.derslikId;
  late int? _akademisyenId = widget.ders?.akademisyenId;

  late Future<DersSecenekleri> _secenekler = DersYonetimiServisi.secenekler();
  bool _yukleniyor = false;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  bool get _duzenlemeMi => widget.ders != null;

  static String _saatMetni(int? dakika) => dakika == null ? '' : TurkiyeSaati.saatMetni(dakika);

  @override
  void dispose() {
    for (final c in [_kodController, _adController, _grupController, _baslangicController, _bitisController]) {
      c.dispose();
    }
    super.dispose();
  }

  String? Function(T) _dogrula<T>(String alan, String? Function(T) kural) {
    return (deger) => _sunucuHatalari[alan] ?? kural(deger);
  }

  Future<void> _saatSec(bool baslangicMi) async {
    final mevcut = baslangicMi ? _baslangic : _bitis;
    final dakika = mevcut ?? (baslangicMi ? 9 * 60 : (_baslangic ?? 9 * 60) + 110);
    final secilen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (dakika ~/ 60) % 24, minute: dakika % 60),
      helpText: baslangicMi ? 'Başlangıç saati' : 'Bitiş saati',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (secilen == null) return;
    final deger = secilen.hour * 60 + secilen.minute;
    setState(() {
      if (baslangicMi) {
        _baslangic = deger;
        _baslangicController.text = TurkiyeSaati.saatMetni(deger);
        _sunucuHatalari.remove('baslangic');
      } else {
        _bitis = deger;
        _bitisController.text = TurkiyeSaati.saatMetni(deger);
      }
      _sunucuHatalari.remove('bitis');
      _genelHata = null;
    });
  }

  Future<void> _kaydet() async {
    _sunucuHatalari = {};
    setState(() => _genelHata = null);
    if (!_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    final mesajci = ScaffoldMessenger.of(context);
    final govde = DersYonetimiServisi.govdeOlustur(
      kod: _kodController.text,
      dersAdi: _adController.text,
      labMi: _labMi,
      grup: _grupController.text,
      gun: _gun,
      baslangic: _baslangic,
      bitis: _bitis,
      derslikId: _derslikId,
      akademisyenId: _akademisyenId,
    );

    setState(() => _yukleniyor = true);
    try {
      final ders = _duzenlemeMi
          ? await DersYonetimiServisi.guncelle(widget.ders!.id, govde)
          : await DersYonetimiServisi.ekle(govde);
      mesajci.showSnackBar(SnackBar(content: Text('${ders.kod} kaydedildi.')));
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
      appBar: AppBar(title: Text(_duzenlemeMi ? 'Dersi Düzenle' : 'Ders Ekle')),
      body: FutureBuilder<DersSecenekleri>(
        future: _secenekler,
        builder: (context, durum) {
          if (durum.connectionState != ConnectionState.done) {
            return const YukleniyorGostergesi();
          }
          if (durum.hasError) {
            return ListView(
              padding: sayfaDolgusu(context),
              children: [
                HataDurumu(
                  hata: durum.error!,
                  baslik: 'Form hazırlanamadı',
                  tekrarDene: () => setState(() => _secenekler = DersYonetimiServisi.secenekler()),
                ),
              ],
            );
          }
          return _form(durum.data!);
        },
      ),
    );
  }

  Widget _form(DersSecenekleri secenekler) {
    final derslikVar = secenekler.derslikler.any((d) => d.id == _derslikId);
    final akademisyenVar = secenekler.akademisyenler.any((a) => a.id == _akademisyenId);

    return ListView(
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
                  controller: _kodController,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: formAlaniStili('Ders Kodu', Icons.tag, ipucu: 'BLM4581'),
                  onChanged: (_) => _sunucuHatalari.remove('kod'),
                  validator: _dogrula<String?>('kod', Dogrulayicilar.dersKodu),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _adController,
                  textInputAction: TextInputAction.next,
                  decoration: formAlaniStili('Ders Adı', Icons.menu_book_outlined),
                  onChanged: (_) => _sunucuHatalari.remove('dersadi'),
                  validator: _dogrula<String?>('dersadi', Dogrulayicilar.dersAdi),
                ),
                const SizedBox(height: 16),
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: _grupController.text),
                  optionsBuilder: (deger) {
                    final aranan = deger.text.trim().toLowerCase();
                    return secenekler.gruplar.where((g) => g.toLowerCase().contains(aranan));
                  },
                  onSelected: (grup) => _grupController.text = grup,
                  fieldViewBuilder: (context, controller, odak, gonder) => TextFormField(
                    controller: controller,
                    focusNode: odak,
                    decoration: formAlaniStili('Grup', Icons.groups_outlined, ipucu: 'Türkçe 2. Sınıf'),
                    onChanged: (deger) {
                      _grupController.text = deger;
                      _sunucuHatalari.remove('grup');
                    },
                    validator: _dogrula<String?>('grup', Dogrulayicilar.dersGrubu),
                  ),
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Laboratuvar dersi'),
                  value: _labMi,
                  onChanged: (deger) => setState(() => _labMi = deger),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _gun,
                  isExpanded: true,
                  decoration: formAlaniStili('Gün', Icons.calendar_today_outlined),
                  items: [
                    for (var gun = 1; gun <= 7; gun++) DropdownMenuItem(value: gun, child: Text(gunAdlari[gun - 1])),
                  ],
                  onChanged: (gun) => setState(() {
                    _gun = gun;
                    _sunucuHatalari.remove('gun');
                    _genelHata = null;
                  }),
                  validator: _dogrula<int?>('gun', Dogrulayicilar.gunSecimi),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _baslangicController,
                        readOnly: true,
                        onTap: () => _saatSec(true),
                        decoration: formAlaniStili('Başlangıç', Icons.schedule),
                        validator: _dogrula<String?>('baslangic', (_) => Dogrulayicilar.sinavBaslangici(_baslangic)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _bitisController,
                        readOnly: true,
                        onTap: () => _saatSec(false),
                        decoration: formAlaniStili('Bitiş', Icons.schedule),
                        validator: _dogrula<String?>('bitis', (_) => Dogrulayicilar.sinavBitisi(_baslangic, _bitis)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: derslikVar ? _derslikId : null,
                  isExpanded: true,
                  decoration: formAlaniStili('Derslik', Icons.meeting_room_outlined),
                  items: [
                    for (final derslik in secenekler.derslikler)
                      DropdownMenuItem(
                        value: derslik.id,
                        child: Text(derslik.etiket, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() {
                    _derslikId = id;
                    _sunucuHatalari.remove('derslikid');
                    _genelHata = null;
                  }),
                  validator: _dogrula<int?>('derslikid', Dogrulayicilar.derslikSecimi),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int?>(
                  initialValue: akademisyenVar ? _akademisyenId : null,
                  isExpanded: true,
                  decoration: formAlaniStili('Akademisyen', Icons.person_outline),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(secenekler.akademisyenler.isEmpty ? 'Kayıtlı akademisyen yok' : 'Belirtilmedi'),
                    ),
                    for (final akademisyen in secenekler.akademisyenler)
                      DropdownMenuItem<int?>(
                        value: akademisyen.id,
                        child: Text(akademisyen.adSoyad, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() {
                    _akademisyenId = id;
                    _sunucuHatalari.remove('akademisyenid');
                    _genelHata = null;
                  }),
                  validator: _dogrula<int?>('akademisyenid', (_) => null),
                ),
                const SizedBox(height: 24),
                AnaButon(
                  metin: _duzenlemeMi ? 'Kaydet' : 'Dersi Ekle',
                  yukleniyor: _yukleniyor,
                  onPressed: _kaydet,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
