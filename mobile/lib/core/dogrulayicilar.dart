// API'deki Data Annotations kurallarının (KayitIstegi, GirisIstegi) mobil karşılığı.
// Bu kontroller form gönderilmeden çalışır; API aynı kuralları tekrar kontrol eder.
class Dogrulayicilar {
  Dogrulayicilar._();

  static final RegExp _harf = RegExp(r'^[a-zA-ZçÇğĞıİöÖşŞüÜ ]+$');
  static final RegExp _ogrenciNo = RegExp(r'^\d{8,11}$');
  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _kucukHarf = RegExp(r'[a-zçğıöşü]');
  static final RegExp _rakam = RegExp(r'\d');

  // [Required]
  static String? zorunlu(String? deger, String alanAdi) {
    if (deger == null || deger.trim().isEmpty) return '$alanAdi zorunludur.';
    return null;
  }

  // [StringLength(max, MinimumLength = min)]
  static String? uzunluk(String? deger, String alanAdi, {int min = 0, required int max}) {
    final karakter = deger?.trim().length ?? 0;
    if (karakter < min || karakter > max) {
      return min > 0
          ? '$alanAdi $min-$max karakter arasında olmalıdır.'
          : '$alanAdi en fazla $max karakter olabilir.';
    }
    return null;
  }

  // Ad ve Soyad: [Required] + [StringLength(50, MinimumLength = 2)] + [RegularExpression]
  static String? adSoyad(String? deger, String alanAdi) {
    return zorunlu(deger, alanAdi) ??
        uzunluk(deger, alanAdi, min: 2, max: 50) ??
        (_harf.hasMatch(deger!.trim()) ? null : '$alanAdi yalnızca harf içerebilir.');
  }

  // Öğrenci no isteğe bağlı; doluysa 8-11 rakam olmalı.
  static String? ogrenciNo(String? deger) {
    if (deger == null || deger.trim().isEmpty) return null;
    return _ogrenciNo.hasMatch(deger.trim())
        ? null
        : 'Öğrenci numarası 8-11 haneli rakamlardan oluşmalıdır.';
  }

  // [Required] + [EmailAddress] + [StringLength(100)]
  static String? email(String? deger) {
    return zorunlu(deger, 'E-posta') ??
        uzunluk(deger, 'E-posta', max: 100) ??
        (_email.hasMatch(deger!.trim()) ? null : 'Geçerli bir e-posta adresi giriniz.');
  }

  // Kayıtta şifre: en az 8 karakter, en az bir küçük harf ve bir rakam.
  static String? sifre(String? deger) {
    if (deger == null || deger.isEmpty) return 'Şifre zorunludur.';
    if (deger.length < 8 || deger.length > 100) return 'Şifre en az 8 karakter olmalıdır.';
    if (!_kucukHarf.hasMatch(deger) || !_rakam.hasMatch(deger)) {
      return 'Şifre en az bir küçük harf ve bir rakam içermelidir.';
    }
    return null;
  }

  // [Compare(nameof(Sifre))]
  static String? sifreTekrar(String? deger, String sifre) {
    if (deger == null || deger.isEmpty) return 'Şifre tekrarı zorunludur.';
    return deger == sifre ? null : 'Şifreler eşleşmiyor.';
  }

  // Giriş: öğrenci no veya e-posta.
  static String? kullaniciAdiVeyaEmail(String? deger) {
    return zorunlu(deger, 'Öğrenci numarası veya e-posta') ??
        uzunluk(deger, 'Öğrenci numarası veya e-posta', max: 100);
  }

  // DuyuruIstegi.Baslik: [Required] + [StringLength(150, MinimumLength = 3)]
  static String? duyuruBaslik(String? deger) {
    return zorunlu(deger, 'Başlık') ?? uzunluk(deger, 'Başlık', min: 3, max: 150);
  }

  // DuyuruIstegi.Icerik: [Required] + [StringLength(2000)]
  static String? duyuruIcerik(String? deger) {
    return zorunlu(deger, 'İçerik') ?? uzunluk(deger, 'İçerik', max: 2000);
  }

  // [Range(min, max)] - derslik kapasitesi, masa katı gibi sayısal alanlar için.
  static String? aralik(String? deger, String alanAdi, int min, int max) {
    final sayi = int.tryParse(deger?.trim() ?? '');
    if (sayi == null) return '$alanAdi bir sayı olmalıdır.';
    if (sayi < min || sayi > max) return '$alanAdi $min ile $max arasında olmalıdır.';
    return null;
  }

  // Ders modelindeki IValidatableObject kuralı: bitiş saati başlangıçtan sonra olmalı.
  static String? bitisSaati(int baslangicDakika, int bitisDakika) {
    return bitisDakika > baslangicDakika
        ? null
        : 'Bitiş saati başlangıç saatinden sonra olmalıdır.';
  }

  static final RegExp _dersKodu = RegExp(r'^[A-ZÇĞİÖŞÜ]{2,4}[0-9]{3,4}$');

  static String? sinavDersi(String? kod) {
    if (kod == null || kod.isEmpty) return 'Ders seçiniz.';
    return _dersKodu.hasMatch(kod) ? null : "Ders kodu 'BLM4581' biçiminde olmalıdır.";
  }

  static String? sinavTuru(Object? tur) => tur == null ? 'Sınav türü seçiniz.' : null;

  static String? sinavTarihi(DateTime? tarih) => tarih == null ? 'Tarih zorunludur.' : null;

  static String? sinavBaslangici(int? dakika) => dakika == null ? 'Başlangıç saati zorunludur.' : null;

  static String? sinavBitisi(int? baslangic, int? bitis) {
    if (bitis == null) return 'Bitiş saati zorunludur.';
    if (baslangic == null) return null;
    return bitisSaati(baslangic, bitis);
  }

  static String? sinavDerslikleri(Set<int>? derslikler) =>
      derslikler == null || derslikler.isEmpty ? 'En az bir derslik seçiniz.' : null;

  static final RegExp _fiyatBicimi = RegExp(r'^\d{1,5}([.,]\d{1,2})?$');
  static final RegExp _fazlaBasamak = RegExp(r'^\d{1,5}[.,]\d{3,}$');

  static String? kantinSecimi(int? mekanId) => mekanId == null ? 'Kantin seçiniz.' : null;

  static String? kategoriSecimi(Object? kategori) => kategori == null ? 'Kategori seçiniz.' : null;

  static String? urunAdi(String? deger) {
    final ad = deger?.trim() ?? '';
    if (ad.isEmpty) return 'Ürün adı zorunludur.';
    if (ad.length < 2 || ad.length > 80) return 'Ürün adı 2-80 karakter arasında olmalıdır.';
    return null;
  }

  static String? fiyat(String? deger) {
    final metin = deger?.trim() ?? '';
    if (metin.isEmpty) return 'Fiyat zorunludur.';
    if (_fazlaBasamak.hasMatch(metin)) return 'Fiyatta virgülden sonra en fazla 2 basamak olabilir.';
    if (!_fiyatBicimi.hasMatch(metin)) return 'Fiyatı 45 ya da 42,50 biçiminde yazın.';
    final sayi = double.parse(metin.replaceAll(',', '.'));
    if (sayi > 10000) return 'Fiyat 0 ile 10000 arasında olmalıdır.';
    return null;
  }

  // EtkinlikIstegi kuralları.
  static String? etkinlikBaslik(String? deger) {
    return zorunlu(deger, 'Başlık') ?? uzunluk(deger, 'Başlık', min: 3, max: 150);
  }

  static String? etkinlikAciklama(String? deger) {
    return zorunlu(deger, 'Açıklama') ?? uzunluk(deger, 'Açıklama', max: 2000);
  }

  static String? toplulukAdi(String? deger) {
    return zorunlu(deger, 'Topluluk adı') ?? uzunluk(deger, 'Topluluk adı', min: 2, max: 100);
  }

  static String? etkinlikTarihi(DateTime? tarih) => tarih == null ? 'Tarih zorunludur.' : null;

  static String? etkinlikSaati(String? saat) => saat == null ? 'Saat zorunludur.' : null;

  // Bina seçildiyse konum boş bırakılabilir, API binanın adını yazar.
  static String? etkinlikKonumu(String? konum, int? mekanId) {
    final metin = konum?.trim() ?? '';
    if (metin.isEmpty && mekanId == null) return 'Konum yazın ya da haritadan bir bina seçin.';
    return uzunluk(metin, 'Konum', max: 150);
  }

  static String? dersKodu(String? deger) {
    final kod = deger?.trim().toUpperCase() ?? '';
    if (kod.isEmpty) return 'Ders kodu zorunludur.';
    return _dersKodu.hasMatch(kod) ? null : "Ders kodu 'BLM4581' biçiminde olmalıdır.";
  }

  static String? dersAdi(String? deger) {
    final ad = deger?.trim() ?? '';
    if (ad.isEmpty) return 'Ders adı zorunludur.';
    if (ad.length < 2 || ad.length > 150) return 'Ders adı 2-150 karakter arasında olmalıdır.';
    return null;
  }

  static String? dersGrubu(String? deger) {
    final grup = deger?.trim() ?? '';
    if (grup.isEmpty) return 'Grup zorunludur.';
    if (grup.length > 50) return 'Grup en fazla 50 karakter olabilir.';
    return null;
  }

  static String? gunSecimi(int? gun) => gun == null ? 'Gün seçiniz.' : null;

  static String? derslikSecimi(int? derslikId) => derslikId == null ? 'Derslik seçiniz.' : null;

  static String? masaNo(String? deger) {
    final no = deger?.trim() ?? '';
    if (no.isEmpty) return 'Masa numarası zorunludur.';
    if (no.length > 20) return 'Masa numarası en fazla 20 karakter olabilir.';
    return null;
  }

  static String? masaKati(String? deger) {
    final kat = int.tryParse(deger?.trim() ?? '');
    if (kat == null) return 'Kat zorunludur.';
    if (kat < -2 || kat > 10) return 'Kat -2 ile 10 arasında olmalıdır.';
    return null;
  }

  static String? masaKapasitesi(String? deger) {
    final kapasite = int.tryParse(deger?.trim() ?? '');
    if (kapasite == null) return 'Kapasite zorunludur.';
    if (kapasite < 1 || kapasite > 12) return 'Kapasite 1 ile 12 arasında olmalıdır.';
    return null;
  }
}
