import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/dogrulayicilar.dart';
import '../../core/tema.dart';
import '../../core/turkiye_saati.dart';
import '../../models/etkinlik.dart';
import '../../models/mekan.dart';
import '../../services/api_istemcisi.dart';
import '../../services/etkinlik_servisi.dart';
import '../../services/kampus_servisi.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';

// Etkinlik ekleme ve düzenleme için ortak form; etkinlik verilirse düzenleme modunda açılır.
class EtkinlikFormEkrani extends StatefulWidget {
  const EtkinlikFormEkrani({super.key, this.etkinlik});

  final Etkinlik? etkinlik;

  @override
  State<EtkinlikFormEkrani> createState() => _EtkinlikFormEkraniState();
}

class _EtkinlikFormEkraniState extends State<EtkinlikFormEkrani> {
  final _formKey = GlobalKey<FormState>();
  late final _baslikController = TextEditingController(text: widget.etkinlik?.baslik);
  late final _toplulukController = TextEditingController(text: widget.etkinlik?.toplulukAdi);
  late final _aciklamaController = TextEditingController(text: widget.etkinlik?.aciklama);
  late final _konumController = TextEditingController(text: widget.etkinlik?.konum);
  final _tarihController = TextEditingController();
  final _saatController = TextEditingController();

  final Future<List<Mekan>> _mekanlar = KampusServisi.mekanlar();
  final Future<List<String>> _topluluklar = EtkinlikServisi.topluluklar();

  DateTime? _tarih;
  String? _saat;
  late int? _mekanId = widget.etkinlik?.mekanId;

  bool _yukleniyor = false;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  bool get _duzenlemeMi => widget.etkinlik != null;

  @override
  void initState() {
    super.initState();
    final etkinlik = widget.etkinlik;
    if (etkinlik != null) {
      _tarih = DateTime(etkinlik.tarih.year, etkinlik.tarih.month, etkinlik.tarih.day);
      _saat = etkinlik.saat;
    } else {
      // Web'deki formla aynı: varsayılan olarak bir hafta sonrası, 14.00.
      final simdi = TurkiyeSaati.simdi();
      _tarih = DateTime(simdi.year, simdi.month, simdi.day).add(const Duration(days: 7));
      _saat = '14:00';
    }
    _tarihController.text = _tarihMetni(_tarih!);
    _saatController.text = _saat!;
  }

  String _tarihMetni(DateTime t) => '${t.day} ${TurkceTarih.aylar[t.month - 1]} ${t.year}';

  @override
  void dispose() {
    for (final c in [
      _baslikController,
      _toplulukController,
      _aciklamaController,
      _konumController,
      _tarihController,
      _saatController,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _tarihSec() async {
    final simdi = TurkiyeSaati.simdi();
    final bugun = DateTime(simdi.year, simdi.month, simdi.day);
    final secilen = await showDatePicker(
      context: context,
      initialDate: _tarih ?? bugun,
      firstDate: DateTime(bugun.year - 1),
      lastDate: DateTime(bugun.year + 2, 12, 31),
      helpText: 'Etkinlik tarihi',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (secilen == null) return;
    setState(() {
      _tarih = secilen;
      _tarihController.text = _tarihMetni(secilen);
      _sunucuHatalari.remove('tarih');
    });
  }

  Future<void> _saatSec() async {
    final dakika = _saat == null ? 14 * 60 : TurkiyeSaati.dakikayaCevir(_saat!);
    final secilen = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: dakika ~/ 60, minute: dakika % 60),
      helpText: 'Etkinlik saati',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (secilen == null) return;
    final metin = TurkiyeSaati.saatMetni(secilen.hour * 60 + secilen.minute);
    setState(() {
      _saat = metin;
      _saatController.text = metin;
      _sunucuHatalari.remove('saat');
    });
  }

  Future<void> _kaydet() async {
    _sunucuHatalari = {};
    setState(() => _genelHata = null);

    if (!_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    final mesajci = ScaffoldMessenger.of(context);
    final govde = EtkinlikServisi.govdeOlustur(
      baslik: _baslikController.text,
      aciklama: _aciklamaController.text,
      toplulukAdi: _toplulukController.text,
      tarih: _tarih,
      saat: _saat,
      konum: _konumController.text,
      mekanId: _mekanId,
    );

    setState(() => _yukleniyor = true);
    try {
      final etkinlik = _duzenlemeMi
          ? await EtkinlikServisi.guncelle(widget.etkinlik!.id, govde)
          : await EtkinlikServisi.ekle(govde);
      mesajci.showSnackBar(SnackBar(content: Text('"${etkinlik.baslik}" etkinliği kaydedildi.')));
      navigator.pop(true);
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _genelHata = hata.alanHatalari[''] ?? hata.mesaj;
        _sunucuHatalari = {...hata.alanHatalari};
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _yukleniyor = false);
    }
  }

  // Önce sunucudan gelen alan hatası, yoksa istemci kuralı gösterilir.
  String? Function(T) _dogrula<T>(String alan, String? Function(T) kural) {
    return (deger) => _sunucuHatalari[alan] ?? kural(deger);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_duzenlemeMi ? 'Etkinliği Düzenle' : 'Etkinlik Ekle')),
      body: ListView(
        padding: const EdgeInsets.all(16),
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
                    controller: _baslikController,
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 150,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: formAlaniStili('Başlık', Icons.title, ipucu: 'Örn. Git ve GitHub Semineri'),
                    validator: _dogrula<String?>('baslik', Dogrulayicilar.etkinlikBaslik),
                    onChanged: (_) => _sunucuHatalari.remove('baslik'),
                  ),
                  const SizedBox(height: 8),
                  _toplulukAlani(),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _aciklamaController,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    minLines: 4,
                    maxLines: 8,
                    maxLength: 2000,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: formAlaniStili('Açıklama', Icons.notes),
                    validator: _dogrula<String?>('aciklama', Dogrulayicilar.etkinlikAciklama),
                    onChanged: (_) => _sunucuHatalari.remove('aciklama'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _tarihController,
                          readOnly: true,
                          onTap: _tarihSec,
                          decoration: formAlaniStili('Tarih', Icons.event_outlined),
                          validator: _dogrula<String?>('tarih', (_) => Dogrulayicilar.etkinlikTarihi(_tarih)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _saatController,
                          readOnly: true,
                          onTap: _saatSec,
                          decoration: formAlaniStili('Saat', Icons.schedule),
                          validator: _dogrula<String?>('saat', (_) => Dogrulayicilar.etkinlikSaati(_saat)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _binaSecimi(),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _konumController,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 150,
                    maxLengthEnforcement: MaxLengthEnforcement.none,
                    decoration: formAlaniStili(
                      'Konum',
                      Icons.place_outlined,
                      ipucu: 'Bina seçtiyseniz boş bırakılabilir.',
                    ),
                    validator: _dogrula<String?>('konum', (deger) => Dogrulayicilar.etkinlikKonumu(deger, _mekanId)),
                    onChanged: (_) => _sunucuHatalari.remove('konum'),
                  ),
                  const SizedBox(height: 16),
                  AnaButon(
                    metin: _duzenlemeMi ? 'Kaydet' : 'Etkinliği Ekle',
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

  // Yeni topluluk yazılabilir; sağdaki düğmeden daha önce kullanılan topluluklar seçilebilir.
  Widget _toplulukAlani() {
    return FutureBuilder<List<String>>(
      future: _topluluklar,
      builder: (context, durum) {
        final topluluklar = durum.data ?? const <String>[];
        return TextFormField(
          controller: _toplulukController,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          maxLengthEnforcement: MaxLengthEnforcement.none,
          decoration: formAlaniStili(
            'Topluluk',
            Icons.groups_outlined,
            sonEk: topluluklar.isEmpty
                ? null
                : PopupMenuButton<String>(
                    tooltip: 'Topluluk seç',
                    icon: const Icon(Icons.arrow_drop_down),
                    onSelected: (secilen) => setState(() {
                      _toplulukController.text = secilen;
                      _sunucuHatalari.remove('toplulukadi');
                    }),
                    itemBuilder: (context) => [
                      for (final topluluk in topluluklar) PopupMenuItem(value: topluluk, child: Text(topluluk)),
                    ],
                  ),
          ),
          validator: _dogrula<String?>('toplulukadi', Dogrulayicilar.toplulukAdi),
          onChanged: (_) => _sunucuHatalari.remove('toplulukadi'),
        );
      },
    );
  }

  // Binalar türlerine göre gruplanır (Akademik, Kantin, Yurt...); adsız binalar listelenmez.
  Widget _binaSecimi() {
    return FutureBuilder<List<Mekan>>(
      future: _mekanlar,
      builder: (context, durum) {
        final binalar = (durum.data ?? const <Mekan>[]).where((m) => !m.adsizMi).toList()
          ..sort((a, b) {
            final tur = a.tur.index.compareTo(b.tur.index);
            return tur != 0 ? tur : a.ad!.compareTo(b.ad!);
          });

        final ogeler = <DropdownMenuItem<int?>>[
          const DropdownMenuItem(value: null, child: Text('Bina seçilmedi')),
        ];
        MekanTuru? sonTur;
        for (final bina in binalar) {
          if (bina.tur != sonTur) {
            sonTur = bina.tur;
            ogeler.add(DropdownMenuItem(
              value: -(bina.tur.index + 1),
              enabled: false,
              child: Text(
                bina.tur.etiket.toUpperCase(),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Renkler.yaziSoluk),
              ),
            ));
          }
          ogeler.add(DropdownMenuItem(
            value: bina.id,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(bina.ad!, overflow: TextOverflow.ellipsis),
            ),
          ));
        }

        final deger = binalar.any((b) => b.id == _mekanId) ? _mekanId : null;
        return DropdownButtonFormField<int?>(
          key: ValueKey(binalar.length),
          initialValue: deger,
          isExpanded: true,
          decoration: formAlaniStili(
            'Harita Konumu (Bina)',
            Icons.map_outlined,
            ipucu: durum.hasError ? 'Binalar yüklenemedi.' : 'Öğrenciler etkinliği haritada bu binada görür.',
          ),
          items: ogeler,
          selectedItemBuilder: (context) => [
            for (final oge in ogeler)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  oge.value == null
                      ? 'Bina seçilmedi'
                      : binalar.where((b) => b.id == oge.value).map((b) => b.ad!).firstOrNull ?? '',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) => setState(() {
            _mekanId = id;
            _sunucuHatalari.remove('mekanid');
            _sunucuHatalari.remove('konum');
          }),
          validator: _dogrula<int?>('mekanid', (_) => null),
        );
      },
    );
  }
}
