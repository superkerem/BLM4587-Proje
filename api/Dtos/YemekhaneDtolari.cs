using System.ComponentModel.DataAnnotations;
using System.Globalization;
using System.Text.RegularExpressions;
using Microsoft.AspNetCore.Http;

namespace api.Dtos
{
    public record YemekMenusuBilgisi(
        int Id,
        string Tarih,
        string Ogun,
        string Corba,
        int? CorbaKalori,
        string AnaYemek,
        int? AnaYemekKalori,
        string? YanYemek,
        int? YanYemekKalori,
        string? Tatli,
        int? TatliKalori,
        string? VejetaryenSecenek,
        int? Kalori);

    public record KantinUrunuBilgisi(int Id, int MekanId, string Ad, string Kategori, decimal Fiyat, bool MevcutMu);

    public record YemekhaneBinasi(int Id, string? Ad);

    public record KantinBilgisi(int Id, string? Ad, string Tur, List<KantinUrunuBilgisi> Urunler);

    public record MenuOnizlemeSatiri(
        int Satir,
        string Tarih,
        string Corba,
        int? CorbaKalori,
        string AnaYemek,
        int? AnaYemekKalori,
        string? YanYemek,
        int? YanYemekKalori,
        string? Tatli,
        int? TatliKalori,
        int? Kalori,
        List<string> Uyarilar,
        bool HataliMi,
        bool MevcutMu,
        bool VarsayilanSecili);

    public record MenuOnizlemeYaniti(string Baslik, string Ogun, List<MenuOnizlemeSatiri> Satirlar);

    public record MenuKayitSonucu(int Eklenen, int Guncellenen);

    public record AylikMenuOzeti(int Yil, int Ay, string Ogun, int GunSayisi, string IlkGun, string SonGun);

    public record MenuSilmeSonucu(int Silinen);

    public class MenuDosyasiIstegi
    {
        [Required(ErrorMessage = "Bir Excel dosyası seçin.")]
        [Display(Name = "Dosya")]
        public IFormFile? Dosya { get; set; }

        [Required(ErrorMessage = "Öğün seçiniz.")]
        [RegularExpression("^(Ogle|Aksam)$", ErrorMessage = "Öğün Öğle ya da Akşam olmalıdır.")]
        [Display(Name = "Öğün")]
        public string Ogun { get; set; } = "Ogle";
    }

    public class MenuSatiriIstegi
    {
        [Required(ErrorMessage = "Tarih zorunludur.")]
        [RegularExpression(@"^\d{4}-\d{2}-\d{2}$", ErrorMessage = "Tarih YYYY-AA-GG biçiminde olmalıdır.")]
        public string Tarih { get; set; } = string.Empty;

        [Required(ErrorMessage = "Çorba zorunludur.")]
        [StringLength(80, ErrorMessage = "Çorba en fazla {1} karakter olabilir.")]
        public string Corba { get; set; } = string.Empty;

        [Range(0, 3000, ErrorMessage = "Çorba kalorisi {1} ile {2} arasında olmalıdır.")]
        public int? CorbaKalori { get; set; }

        [Required(ErrorMessage = "Ana yemek zorunludur.")]
        [StringLength(80, ErrorMessage = "Ana yemek en fazla {1} karakter olabilir.")]
        public string AnaYemek { get; set; } = string.Empty;

        [Range(0, 3000, ErrorMessage = "Ana yemek kalorisi {1} ile {2} arasında olmalıdır.")]
        public int? AnaYemekKalori { get; set; }

        [StringLength(80, ErrorMessage = "Yan yemek en fazla {1} karakter olabilir.")]
        public string? YanYemek { get; set; }

        [Range(0, 3000, ErrorMessage = "Yan yemek kalorisi {1} ile {2} arasında olmalıdır.")]
        public int? YanYemekKalori { get; set; }

        [StringLength(80, ErrorMessage = "Tatlı en fazla {1} karakter olabilir.")]
        public string? Tatli { get; set; }

        [Range(0, 3000, ErrorMessage = "Tatlı kalorisi {1} ile {2} arasında olmalıdır.")]
        public int? TatliKalori { get; set; }

        [Range(0, 3000, ErrorMessage = "Toplam kalori {1} ile {2} arasında olmalıdır.")]
        public int? Kalori { get; set; }
    }

    public class MenuKaydetIstegi : IValidatableObject
    {
        [Required(ErrorMessage = "Öğün seçiniz.")]
        [RegularExpression("^(Ogle|Aksam)$", ErrorMessage = "Öğün Öğle ya da Akşam olmalıdır.")]
        public string Ogun { get; set; } = "Ogle";

        public List<MenuSatiriIstegi> Menuler { get; set; } = new();

        public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
        {
            if (Menuler.Count == 0)
            {
                yield return new ValidationResult("Kaydedilecek gün seçilmedi.", new[] { nameof(Menuler) });
                yield break;
            }

            if (Menuler.Select(m => m.Tarih).Distinct().Count() != Menuler.Count)
            {
                yield return new ValidationResult("Aynı tarih birden fazla kez gönderildi.", new[] { nameof(Menuler) });
            }

            if (Menuler.Any(m => !DateOnly.TryParseExact(m.Tarih, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out _)))
            {
                yield return new ValidationResult("Gönderilen tarihlerden biri geçersiz.", new[] { nameof(Menuler) });
            }
        }
    }

    public class KantinUrunuIstegi : IValidatableObject
    {
        [Required(ErrorMessage = "Kantin seçiniz.")]
        [Display(Name = "Kantin")]
        public int? MekanId { get; set; }

        [Required(ErrorMessage = "Kategori seçiniz.")]
        [RegularExpression("^(SicakIcecek|SogukIcecek|Yiyecek|Atistirmalik|Tatli)$", ErrorMessage = "Geçerli bir kategori seçiniz.")]
        [Display(Name = "Kategori")]
        public string Kategori { get; set; } = string.Empty;

        [Required(ErrorMessage = "Ürün adı zorunludur.")]
        [StringLength(80, MinimumLength = 2, ErrorMessage = "Ürün adı {2}-{1} karakter arasında olmalıdır.")]
        [Display(Name = "Ürün Adı")]
        public string Ad { get; set; } = string.Empty;

        [Required(ErrorMessage = "Fiyat zorunludur.")]
        [Display(Name = "Fiyat")]
        public string Fiyat { get; set; } = string.Empty;

        [Display(Name = "Satışta")]
        public bool MevcutMu { get; set; } = true;

        private static readonly Regex FiyatBicimi = new(@"^\d{1,5}([.,]\d{1,2})?$");

        private static readonly Regex FazlaBasamak = new(@"^\d{1,5}[.,]\d{3,}$");

        public decimal? FiyatDegeri =>
            FiyatBicimi.IsMatch(Fiyat?.Trim() ?? string.Empty) &&
            decimal.TryParse(Fiyat!.Trim().Replace(',', '.'), NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out var fiyat)
                ? fiyat
                : null;

        public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
        {
            if (!string.IsNullOrWhiteSpace(Ad) && Ad.Trim().Length < 2)
            {
                yield return new ValidationResult("Ürün adı 2-80 karakter arasında olmalıdır.", new[] { nameof(Ad) });
            }

            if (string.IsNullOrWhiteSpace(Fiyat))
            {
                yield break;
            }

            var metin = Fiyat.Trim();
            if (FazlaBasamak.IsMatch(metin))
            {
                yield return new ValidationResult("Fiyatta virgülden sonra en fazla 2 basamak olabilir.", new[] { nameof(Fiyat) });
            }
            else if (FiyatDegeri is not decimal fiyat)
            {
                yield return new ValidationResult("Fiyatı 45 ya da 42,50 biçiminde yazın.", new[] { nameof(Fiyat) });
            }
            else if (fiyat > 10000)
            {
                yield return new ValidationResult("Fiyat 0 ile 10000 arasında olmalıdır.", new[] { nameof(Fiyat) });
            }
        }
    }
}
