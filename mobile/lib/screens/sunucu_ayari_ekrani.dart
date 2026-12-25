import 'package:flutter/material.dart';

import '../core/constants/api_constants.dart';
import '../core/tema.dart';
import '../services/oturum_servisi.dart';
import '../services/sunucu_ayari.dart';
import '../widgets/form_ogeleri.dart';
import '../widgets/panel_ogeleri.dart';
import '../widgets/sayfa_dolgusu.dart';

// API adresinin uygulama içinden değiştirildiği ekran. Giriş yapmadan da açılabilir,
// çünkü gerçek telefonda giriş yapabilmek için önce bilgisayarın adresini girmek gerekir.
class SunucuAyariEkrani extends StatefulWidget {
  const SunucuAyariEkrani({super.key});

  @override
  State<SunucuAyariEkrani> createState() => _SunucuAyariEkraniState();
}

class _SunucuAyariEkraniState extends State<SunucuAyariEkrani> {
  final _formKey = GlobalKey<FormState>();
  final _adresController = TextEditingController(text: ApiSabitleri.baseUrl);

  bool _deneniyor = false;
  bool _kaydediliyor = false;

  // Son denemenin sonucu: null denenmedi, true bağlandı, false bağlanamadı.
  bool? _baglandi;
  String? _sonucMesaji;

  static const _hazirAdresler = [
    ('Android emülatör', 'http://10.0.2.2:5135'),
    ('Bu bilgisayar', 'http://localhost:5135'),
  ];

  @override
  void dispose() {
    _adresController.dispose();
    super.dispose();
  }

  void _adresSec(String adres) {
    _adresController.text = adres;
    setState(() {
      _baglandi = null;
      _sonucMesaji = null;
    });
  }

  Future<void> _dene() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _deneniyor = true);
    final hata = await SunucuAyari.baglantiyiDene(_adresController.text);
    if (!mounted) return;
    setState(() {
      _deneniyor = false;
      _baglandi = hata == null;
      _sonucMesaji = hata ?? 'Bağlantı başarılı. AÜ Hub API bu adreste çalışıyor.';
    });
  }

  Future<void> _kaydet({bool varsayilan = false}) async {
    if (!varsayilan && !_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    final mesajci = ScaffoldMessenger.of(context);
    final oturum = OturumServisi.ornek;
    final eskiAdres = ApiSabitleri.baseUrl;

    setState(() => _kaydediliyor = true);
    if (varsayilan) {
      await SunucuAyari.sifirla();
    } else {
      await SunucuAyari.kaydet(_adresController.text);
    }

    // Token eski sunucuya ait; adres değiştiyse oturum kapatılır.
    final degisti = eskiAdres != ApiSabitleri.baseUrl;
    if (degisti && oturum.girisYapildi) await oturum.cikisYap();

    mesajci.showSnackBar(SnackBar(content: Text('Sunucu adresi kaydedildi: ${ApiSabitleri.baseUrl}')));
    if (mounted) navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final mesgul = _deneniyor || _kaydediliyor;

    return Scaffold(
      appBar: AppBar(title: const Text('Sunucu Ayarı')),
      body: ListView(
        padding: sayfaDolgusu(context),
        children: [
          PanelKart(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Uygulamanın bağlanacağı AÜ Hub API adresi. Gerçek telefonda API\'nin çalıştığı '
                    'bilgisayarın yerel IP adresini yazın (telefon ve bilgisayar aynı Wi-Fi ağında olmalı).',
                    style: TextStyle(color: Renkler.yaziSoluk),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _adresController,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    decoration: formAlaniStili('API Adresi', Icons.dns_outlined, ipucu: 'Örn. http://192.168.1.20:5135'),
                    validator: SunucuAyari.dogrula,
                    onChanged: (_) => setState(() {
                      _baglandi = null;
                      _sonucMesaji = null;
                    }),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final (ad, adres) in _hazirAdresler)
                        ActionChip(
                          avatar: const Icon(Icons.bolt, size: 18),
                          label: Text(ad),
                          tooltip: adres,
                          onPressed: mesgul ? null : () => _adresSec(adres),
                        ),
                    ],
                  ),
                  if (_sonucMesaji != null) ...[
                    const SizedBox(height: 16),
                    _baglandi == true
                        ? _BasariKutusu(mesaj: _sonucMesaji!)
                        : HataKutusu(mesaj: _sonucMesaji!),
                  ],
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: mesgul ? null : _dene,
                    icon: _deneniyor
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.wifi_find),
                    label: const Text('Bağlantıyı Dene'),
                  ),
                  const SizedBox(height: 12),
                  AnaButon(metin: 'Kaydet', yukleniyor: _kaydediliyor, onPressed: _kaydet),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: mesgul ? null : () => _kaydet(varsayilan: true),
                    child: Text('Varsayılana dön (${ApiSabitleri.varsayilanAdres})'),
                  ),
                  if (OturumServisi.ornek.girisYapildi)
                    const Text(
                      'Adres değişirse oturumunuz kapanır ve yeni sunucuda tekrar giriş yaparsınız.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: Renkler.yaziSoluk),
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

class _BasariKutusu extends StatelessWidget {
  const _BasariKutusu({required this.mesaj});

  final String mesaj;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F4EA),
        borderRadius: BorderRadius.circular(Tema.kose),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: Color(0xFF1E7B34)),
          const SizedBox(width: 8),
          Expanded(child: Text(mesaj, style: const TextStyle(color: Color(0xFF1E7B34)))),
        ],
      ),
    );
  }
}
