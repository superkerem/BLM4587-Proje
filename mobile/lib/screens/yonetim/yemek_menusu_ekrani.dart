import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../models/yemekhane.dart';
import '../../services/api_istemcisi.dart';
import '../../services/yemekhane_servisi.dart';
import '../../widgets/form_ogeleri.dart';
import '../../widgets/panel_ogeleri.dart';

const _enBuyukDosya = 2 * 1024 * 1024;

String _kisaTarih(DateTime gun) => '${gun.day} ${TurkceTarih.kisaAy(gun)}';

class YemekMenusuEkrani extends StatefulWidget {
  const YemekMenusuEkrani({super.key});

  @override
  State<YemekMenusuEkrani> createState() => _YemekMenusuEkraniState();
}

class _YemekMenusuEkraniState extends State<YemekMenusuEkrani> {
  OgunTuru _ogun = OgunTuru.ogle;
  String? _dosyaAdi;
  List<int>? _baytlar;
  String? _dosyaHatasi;
  bool _okunuyor = false;
  bool _kaydediliyor = false;
  MenuOnizlemesi? _onizleme;
  final Set<int> _secililer = {};
  late Future<List<AylikMenuOzeti>> _yukluMenuler = YemekhaneServisi.yukluMenuler();

  Future<void> _ozetiYenile() async {
    setState(() => _yukluMenuler = YemekhaneServisi.yukluMenuler());
    await _yukluMenuler.catchError((_) => <AylikMenuOzeti>[]);
  }

  void _ogunSec(OgunTuru ogun) {
    if (ogun == _ogun) return;
    setState(() {
      _ogun = ogun;
      _onizleme = null;
      _secililer.clear();
    });
  }

  Future<void> _dosyaSec() async {
    final sonuc = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx'],
      withData: true,
    );
    final dosya = sonuc?.files.singleOrNull;
    if (dosya == null || !mounted) return;

    String? hata;
    if (!dosya.name.toLowerCase().endsWith('.xlsx')) {
      hata = 'Sadece .xlsx uzantılı Excel dosyası seçilebilir.';
    } else if (dosya.size > _enBuyukDosya) {
      hata = 'Dosya en fazla 2 MB olabilir.';
    } else if (dosya.bytes == null) {
      hata = 'Dosya okunamadı, tekrar seçin.';
    }

    setState(() {
      _dosyaHatasi = hata;
      _dosyaAdi = hata == null ? dosya.name : null;
      _baytlar = hata == null ? dosya.bytes : null;
      _onizleme = null;
      _secililer.clear();
    });
  }

  Future<void> _dosyayiOku() async {
    final baytlar = _baytlar;
    final dosyaAdi = _dosyaAdi;
    if (baytlar == null || dosyaAdi == null) {
      setState(() => _dosyaHatasi = 'Bir Excel dosyası seçin.');
      return;
    }

    setState(() {
      _okunuyor = true;
      _dosyaHatasi = null;
    });
    try {
      final onizleme = await YemekhaneServisi.menuOnizle(dosyaAdi: dosyaAdi, baytlar: baytlar, ogun: _ogun);
      if (!mounted) return;
      setState(() {
        _onizleme = onizleme;
        _secililer
          ..clear()
          ..addAll(onizleme.satirlar.where((s) => s.varsayilanSecili).map((s) => s.satir));
      });
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() => _dosyaHatasi = hata.alanHatalari['dosya'] ?? hata.alanHatalari['ogun'] ?? hata.mesaj);
    } finally {
      if (mounted) setState(() => _okunuyor = false);
    }
  }

  Future<void> _kaydet() async {
    final onizleme = _onizleme;
    if (onizleme == null) return;
    final secilenler = onizleme.satirlar.where((s) => !s.hataliMi && _secililer.contains(s.satir)).toList();
    final mesajci = ScaffoldMessenger.of(context);
    if (secilenler.isEmpty) {
      mesajci.showSnackBar(const SnackBar(content: Text('Kaydedilecek gün seçilmedi.')));
      return;
    }

    setState(() => _kaydediliyor = true);
    try {
      final sonuc = await YemekhaneServisi.menuKaydet(onizleme.ogun, secilenler);
      if (!mounted) return;
      mesajci.showSnackBar(SnackBar(
        content: Text(
          '${onizleme.ogun.etiket} menüsü kaydedildi: ${sonuc.eklenen} gün eklendi, ${sonuc.guncellenen} gün güncellendi.',
        ),
      ));
      setState(() {
        _onizleme = null;
        _secililer.clear();
        _dosyaAdi = null;
        _baytlar = null;
      });
      await _ozetiYenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.alanHatalari.values.firstOrNull ?? hata.mesaj)));
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  Future<void> _ayiSil(AylikMenuOzeti ozet) async {
    final baslik = '${ozet.ayAdi} ${ozet.ogun.etiket.toLowerCase()}';
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Menüyü sil'),
        content: Text('$baslik menüsünün bütün günleri (${ozet.gunSayisi} gün) silinecek. Emin misiniz?'),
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
    try {
      final silinen = await YemekhaneServisi.ayiSil(ozet);
      mesajci.showSnackBar(SnackBar(content: Text('$baslik menüsü silindi ($silinen gün).')));
      await _ozetiYenile();
    } on ApiHatasi catch (hata) {
      mesajci.showSnackBar(SnackBar(content: Text(hata.mesaj)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yemek Menüsü')),
      body: RefreshIndicator(
        onRefresh: _ozetiYenile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const SayfaBasligi(
              baslik: 'Yemek Menüsü',
              aciklama: "SKS'nin her ay yayımladığı öğle ya da akşam menüsü Excel dosyasını yükleyin. "
                  'Menü kaydetmeden önce önizlenir.',
            ),
            _yuklemeKarti(),
            if (_onizleme != null) ...[
              const SizedBox(height: 24),
              _onizlemeBolumu(_onizleme!),
            ],
            const SizedBox(height: 24),
            const BolumBasligi('Yüklü Menüler'),
            _yukluMenulerBolumu(),
          ],
        ),
      ),
    );
  }

  Widget _yuklemeKarti() {
    return PanelKart(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _okunuyor || _kaydediliyor ? null : _dosyaSec,
            icon: const Icon(Icons.upload_file),
            label: Text(
              _dosyaAdi ?? 'Excel dosyası seç (.xlsx)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 16),
          SegmentedButton<OgunTuru>(
            segments: const [
              ButtonSegment(value: OgunTuru.ogle, label: Text('Öğle'), icon: Icon(Icons.wb_sunny_outlined)),
              ButtonSegment(value: OgunTuru.aksam, label: Text('Akşam'), icon: Icon(Icons.nights_stay_outlined)),
            ],
            selected: {_ogun},
            showSelectedIcon: false,
            onSelectionChanged: _okunuyor || _kaydediliyor ? null : (secim) => _ogunSec(secim.first),
          ),
          if (_dosyaHatasi != null) ...[
            const SizedBox(height: 16),
            HataKutusu(mesaj: _dosyaHatasi!),
          ],
          const SizedBox(height: 16),
          AnaButon(metin: 'Dosyayı Oku', yukleniyor: _okunuyor, onPressed: _dosyayiOku),
          const SizedBox(height: 12),
          const Text(
            'Beklenen düzen: A sütunu tarih, B çorba, C ana yemek, D yan yemek, E tatlı, F toplam kalori. '
            'Yemek adlarındaki "(160 kkal)" ekleri o yemeğin kalorisi olarak kaydedilir.',
            style: TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
          ),
        ],
      ),
    );
  }

  Widget _onizlemeBolumu(MenuOnizlemesi onizleme) {
    final satirlar = onizleme.satirlar;
    final yeni = satirlar.where((s) => !s.hataliMi && !s.mevcutMu).length;
    final guncellenecek = satirlar.where((s) => !s.hataliMi && s.mevcutMu).length;
    final sorunlu = satirlar.where((s) => s.hataliMi || s.uyarilar.isNotEmpty).length;
    final secili = satirlar.where((s) => !s.hataliMi && _secililer.contains(s.satir)).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BolumBasligi('Önizleme · ${onizleme.ogun.etiket} menüsü'),
        if (onizleme.baslik.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(onizleme.baslik, style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk)),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Rozet.kullanici(metin: '${satirlar.length} gün okundu'),
            Rozet.yonetici(metin: '$yeni yeni'),
            Rozet.kullanici(metin: '$guncellenecek güncellenecek'),
            if (sorunlu > 0)
              Rozet(
                metin: '$sorunlu satırda uyarı var',
                arkaPlan: Theme.of(context).colorScheme.errorContainer,
                yaziRengi: Theme.of(context).colorScheme.error,
              ),
          ],
        ),
        const SizedBox(height: 12),
        PanelKart(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < satirlar.length; i++) ...[
                if (i > 0) const Divider(),
                _OnizlemeSatiri(
                  satir: satirlar[i],
                  ogun: onizleme.ogun,
                  secili: _secililer.contains(satirlar[i].satir),
                  onDegisti: _kaydediliyor
                      ? null
                      : (deger) => setState(() {
                            if (deger) {
                              _secililer.add(satirlar[i].satir);
                            } else {
                              _secililer.remove(satirlar[i].satir);
                            }
                          }),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Uyarılı satırlar işaretsiz gelir; doğru olduklarından eminseniz işaretleyip kaydedebilirsiniz.',
          style: TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
        ),
        const SizedBox(height: 12),
        AnaButon(metin: 'Seçili günleri kaydet ($secili)', yukleniyor: _kaydediliyor, onPressed: _kaydet),
        TextButton(
          onPressed: _kaydediliyor
              ? null
              : () => setState(() {
                    _onizleme = null;
                    _secililer.clear();
                  }),
          child: const Text('Vazgeç'),
        ),
      ],
    );
  }

  Widget _yukluMenulerBolumu() {
    return FutureBuilder<List<AylikMenuOzeti>>(
      future: _yukluMenuler,
      builder: (context, durum) {
        if (durum.connectionState != ConnectionState.done) {
          return const PanelKart(child: Center(child: CircularProgressIndicator()));
        }
        if (durum.hasError) {
          return BosDurum(
            ikon: Icons.cloud_off,
            baslik: 'Menüler yüklenemedi',
            aciklama: durum.error.toString(),
            dugmeMetni: 'Tekrar Dene',
            dugmeyeBasilinca: _ozetiYenile,
          );
        }
        final ozetler = durum.data!;
        if (ozetler.isEmpty) {
          return const BosDurum(
            ikon: Icons.restaurant_menu,
            baslik: 'Henüz menü yüklenmedi',
            aciklama: "Yukarıdan SKS'nin aylık menü dosyasını yükleyin.",
          );
        }
        return PanelKart(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < ozetler.length; i++) ...[
                if (i > 0) const Divider(),
                ListTile(
                  title: Text(
                    '${ozetler[i].ayAdi} · ${ozetler[i].ogun.etiket}',
                    style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
                  ),
                  subtitle: Text(
                    '${ozetler[i].gunSayisi} gün · ${_kisaTarih(ozetler[i].ilkGun)} - ${_kisaTarih(ozetler[i].sonGun)}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Sil',
                    onPressed: () => _ayiSil(ozetler[i]),
                    icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _OnizlemeSatiri extends StatelessWidget {
  const _OnizlemeSatiri({required this.satir, required this.ogun, required this.secili, required this.onDegisti});

  final MenuOnizlemeSatiri satir;
  final OgunTuru ogun;
  final bool secili;
  final ValueChanged<bool>? onDegisti;

  @override
  Widget build(BuildContext context) {
    final hataRengi = Theme.of(context).colorScheme.error;
    final degistir = satir.hataliMi || onDegisti == null ? null : onDegisti;
    final Widget durum = satir.hataliMi
        ? Rozet(metin: 'Hatalı', arkaPlan: Theme.of(context).colorScheme.errorContainer, yaziRengi: hataRengi)
        : satir.mevcutMu
            ? const Rozet.kullanici(metin: 'Güncellenecek')
            : const Rozet.yonetici(metin: 'Yeni');

    return InkWell(
      onTap: degistir == null ? null : () => degistir(!secili),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: !satir.hataliMi && secili,
              onChanged: degistir == null ? null : (deger) => degistir(deger ?? false),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${satir.tarih.day} ${TurkceTarih.aylar[satir.tarih.month - 1]} ${satir.tarih.year}, '
                        '${TurkceTarih.gunler[satir.tarih.weekday - 1]}',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Renkler.yazi),
                      ),
                      durum,
                    ],
                  ),
                  const SizedBox(height: 6),
                  for (final yemek in satir.yemekler)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text.rich(
                        TextSpan(
                          text: '${yemek.etiket}: ',
                          style: const TextStyle(fontSize: 13, color: Renkler.yaziSoluk),
                          children: [
                            TextSpan(text: yemek.ad, style: const TextStyle(color: Renkler.yazi)),
                            if (ogun == OgunTuru.ogle && yemek.kalori != null) TextSpan(text: '  ${yemek.kalori} kcal'),
                          ],
                        ),
                      ),
                    ),
                  if (ogun == OgunTuru.ogle)
                    Text(
                      satir.kalori == null ? 'Toplam kalori yok' : 'Toplam ${satir.kalori} kcal',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Renkler.vurgu),
                    ),
                  for (final uyari in satir.uyarilar)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Satır ${satir.satir}: $uyari', style: TextStyle(fontSize: 12, color: hataRengi)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
