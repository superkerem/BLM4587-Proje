import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/dogrulayicilar.dart';
import '../core/roller.dart';
import '../core/tema.dart';
import '../models/kullanici.dart';
import '../services/api_istemcisi.dart';
import '../services/oturum_servisi.dart';
import '../widgets/durum_ogeleri.dart';
import '../widgets/form_ogeleri.dart';
import '../widgets/panel_ogeleri.dart';
import '../widgets/sayfa_dolgusu.dart';

class ProfilEkrani extends StatefulWidget {
  const ProfilEkrani({super.key});

  @override
  State<ProfilEkrani> createState() => _ProfilEkraniState();
}

class _ProfilEkraniState extends State<ProfilEkrani> {
  late Future<Kullanici> _profil = OturumServisi.ornek.profilGetir();

  void _yenile() {
    setState(() => _profil = OturumServisi.ornek.profilGetir());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: FutureBuilder<Kullanici>(
        future: _profil,
        builder: (context, durum) {
          if (durum.connectionState != ConnectionState.done) {
            return const YukleniyorGostergesi();
          }
          if (durum.hasError) {
            return ListView(
              padding: sayfaDolgusu(context),
              children: [HataDurumu(hata: durum.error!, baslik: 'Profil yüklenemedi', tekrarDene: _yenile)],
            );
          }
          final kullanici = durum.data!;
          return ListView(
            padding: sayfaDolgusu(context),
            children: [
              _HesapOzeti(kullanici: kullanici),
              const SizedBox(height: 16),
              _BilgiFormu(kullanici: kullanici),
              const SizedBox(height: 16),
              const _SifreFormu(),
            ],
          );
        },
      ),
    );
  }
}

class _HesapOzeti extends StatelessWidget {
  const _HesapOzeti({required this.kullanici});

  final Kullanici kullanici;

  @override
  Widget build(BuildContext context) {
    final tarih = kullanici.kayitTarihi;
    final kayit = '${tarih.day.toString().padLeft(2, '0')}.${tarih.month.toString().padLeft(2, '0')}.${tarih.year}';
    return PanelKart(
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Renkler.vurgu,
            child: Text(
              kullanici.adSoyad.trim().isEmpty ? '?' : kullanici.adSoyad.trim()[0].toUpperCase(),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kullanici.adSoyad,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Renkler.yazi),
                ),
                const SizedBox(height: 2),
                Text(kullanici.email ?? '', style: const TextStyle(color: Renkler.yaziSoluk)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final rol in kullanici.roller)
                      rol == Roller.yonetici ? Rozet.yonetici(metin: rol) : Rozet.kullanici(metin: rol),
                    Text('Kayıt: $kayit', style: const TextStyle(fontSize: 12, color: Renkler.yaziSoluk)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BilgiFormu extends StatefulWidget {
  const _BilgiFormu({required this.kullanici});

  final Kullanici kullanici;

  @override
  State<_BilgiFormu> createState() => _BilgiFormuState();
}

class _BilgiFormuState extends State<_BilgiFormu> {
  final _formKey = GlobalKey<FormState>();
  late final _adController = TextEditingController(text: widget.kullanici.ad);
  late final _soyadController = TextEditingController(text: widget.kullanici.soyad);
  late final _ogrenciNoController = TextEditingController(text: widget.kullanici.ogrenciNo ?? '');

  bool _kaydediliyor = false;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  @override
  void dispose() {
    _adController.dispose();
    _soyadController.dispose();
    _ogrenciNoController.dispose();
    super.dispose();
  }

  String? Function(String?) _dogrula(String alan, String? Function(String?) kural) {
    return (deger) => _sunucuHatalari[alan] ?? kural(deger);
  }

  Future<void> _kaydet() async {
    _sunucuHatalari = {};
    setState(() => _genelHata = null);
    if (!_formKey.currentState!.validate()) return;

    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      await OturumServisi.ornek.profilGuncelle(
        ad: _adController.text,
        soyad: _soyadController.text,
        ogrenciNo: _ogrenciNoController.text,
      );
      mesajci.showSnackBar(const SnackBar(content: Text('Profil bilgileriniz kaydedildi.')));
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _sunucuHatalari = {...hata.alanHatalari};
        _genelHata = hata.alanHatalari[''] ?? (hata.alanHatalari.isEmpty ? hata.mesaj : null);
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PanelKart(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BolumBasligi('Kişisel Bilgiler'),
            if (_genelHata != null) ...[
              HataKutusu(mesaj: _genelHata!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _adController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: formAlaniStili('Ad', Icons.badge_outlined),
              validator: _dogrula('ad', (d) => Dogrulayicilar.adSoyad(d, 'Ad')),
              onChanged: (_) => _sunucuHatalari.remove('ad'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _soyadController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: formAlaniStili('Soyad', Icons.badge_outlined),
              validator: _dogrula('soyad', (d) => Dogrulayicilar.adSoyad(d, 'Soyad')),
              onChanged: (_) => _sunucuHatalari.remove('soyad'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _ogrenciNoController,
              textInputAction: TextInputAction.done,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: formAlaniStili('Öğrenci No', Icons.numbers, ipucu: 'Personel boş bırakabilir'),
              validator: _dogrula('ogrencino', Dogrulayicilar.ogrenciNo),
              onChanged: (_) => _sunucuHatalari.remove('ogrencino'),
              onFieldSubmitted: (_) => _kaydet(),
            ),
            const SizedBox(height: 24),
            AnaButon(metin: 'Kaydet', yukleniyor: _kaydediliyor, onPressed: _kaydet),
          ],
        ),
      ),
    );
  }
}

class _SifreFormu extends StatefulWidget {
  const _SifreFormu();

  @override
  State<_SifreFormu> createState() => _SifreFormuState();
}

class _SifreFormuState extends State<_SifreFormu> {
  final _formKey = GlobalKey<FormState>();
  final _mevcutController = TextEditingController();
  final _yeniController = TextEditingController();
  final _tekrarController = TextEditingController();

  bool _kaydediliyor = false;
  bool _sifreGizli = true;
  String? _genelHata;
  Map<String, String> _sunucuHatalari = {};

  @override
  void dispose() {
    _mevcutController.dispose();
    _yeniController.dispose();
    _tekrarController.dispose();
    super.dispose();
  }

  String? Function(String?) _dogrula(String alan, String? Function(String?) kural) {
    return (deger) => _sunucuHatalari[alan] ?? kural(deger);
  }

  Future<void> _degistir() async {
    _sunucuHatalari = {};
    setState(() => _genelHata = null);
    if (!_formKey.currentState!.validate()) return;

    final mesajci = ScaffoldMessenger.of(context);
    setState(() => _kaydediliyor = true);
    try {
      await OturumServisi.ornek.sifreDegistir(
        mevcutSifre: _mevcutController.text,
        yeniSifre: _yeniController.text,
        yeniSifreTekrar: _tekrarController.text,
      );
      if (!mounted) return;
      _mevcutController.clear();
      _yeniController.clear();
      _tekrarController.clear();
      _formKey.currentState!.reset();
      mesajci.showSnackBar(const SnackBar(content: Text('Şifreniz değiştirildi.')));
    } on ApiHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _sunucuHatalari = {...hata.alanHatalari};
        _genelHata = hata.alanHatalari[''] ?? (hata.alanHatalari.isEmpty ? hata.mesaj : null);
      });
      _formKey.currentState!.validate();
    } finally {
      if (mounted) setState(() => _kaydediliyor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gosterGizle = IconButton(
      tooltip: _sifreGizli ? 'Şifreyi göster' : 'Şifreyi gizle',
      icon: Icon(_sifreGizli ? Icons.visibility : Icons.visibility_off),
      onPressed: () => setState(() => _sifreGizli = !_sifreGizli),
    );

    return PanelKart(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BolumBasligi('Şifre Değiştir'),
            if (_genelHata != null) ...[
              HataKutusu(mesaj: _genelHata!),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _mevcutController,
              obscureText: _sifreGizli,
              textInputAction: TextInputAction.next,
              decoration: formAlaniStili('Mevcut Şifre', Icons.lock_outline, sonEk: gosterGizle),
              validator: _dogrula('mevcutsifre', (d) => (d == null || d.isEmpty) ? 'Mevcut şifre zorunludur.' : null),
              onChanged: (_) => _sunucuHatalari.remove('mevcutsifre'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _yeniController,
              obscureText: _sifreGizli,
              textInputAction: TextInputAction.next,
              decoration: formAlaniStili(
                'Yeni Şifre',
                Icons.lock_reset,
                ipucu: 'En az 8 karakter, bir küçük harf ve bir rakam',
              ),
              validator: _dogrula('yenisifre', Dogrulayicilar.sifre),
              onChanged: (_) => _sunucuHatalari.remove('yenisifre'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tekrarController,
              obscureText: _sifreGizli,
              textInputAction: TextInputAction.done,
              decoration: formAlaniStili('Yeni Şifre (Tekrar)', Icons.lock_reset),
              validator: _dogrula('yenisifretekrar', (d) => Dogrulayicilar.sifreTekrar(d, _yeniController.text)),
              onChanged: (_) => _sunucuHatalari.remove('yenisifretekrar'),
              onFieldSubmitted: (_) => _degistir(),
            ),
            const SizedBox(height: 24),
            AnaButon(metin: 'Şifreyi Değiştir', yukleniyor: _kaydediliyor, onPressed: _degistir),
          ],
        ),
      ),
    );
  }
}
