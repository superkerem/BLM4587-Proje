using System.ComponentModel.DataAnnotations;
using System.Globalization;

namespace api.Dtos
{
    public record YonetimDersBilgisi(
        int Id,
        string Kod,
        string DersAdi,
        bool LabMi,
        string Grup,
        int Gun,
        string Baslangic,
        string Bitis,
        int? DerslikId,
        string? DerslikAdi,
        string? MekanAdi,
        int? AkademisyenId,
        string? AkademisyenAdi);

    public record DersDerslikSecenegi(int Id, string Ad, int? MekanId, string? MekanAdi);

    public record AkademisyenSecenegi(int Id, string AdSoyad);

    public record DersSecenekleri(List<DersDerslikSecenegi> Derslikler, List<AkademisyenSecenegi> Akademisyenler, List<string> Gruplar);

    public class DersIstegi : IValidatableObject
    {
        [Required(ErrorMessage = "Ders kodu zorunludur.")]
        [RegularExpression(@"^[A-ZÇĞİÖŞÜ]{2,4}[0-9]{3,4}$", ErrorMessage = "Ders kodu 'BLM4581' biçiminde olmalıdır.")]
        [Display(Name = "Ders Kodu")]
        public string Kod { get; set; } = string.Empty;

        [Required(ErrorMessage = "Ders adı zorunludur.")]
        [StringLength(150, MinimumLength = 2, ErrorMessage = "Ders adı {2}-{1} karakter arasında olmalıdır.")]
        [Display(Name = "Ders Adı")]
        public string DersAdi { get; set; } = string.Empty;

        [Display(Name = "Laboratuvar mı?")]
        public bool LabMi { get; set; }

        [Required(ErrorMessage = "Grup zorunludur.")]
        [StringLength(50, ErrorMessage = "Grup en fazla {1} karakter olabilir.")]
        [Display(Name = "Grup")]
        public string Grup { get; set; } = string.Empty;

        [Range(1, 7, ErrorMessage = "Gün seçiniz.")]
        [Display(Name = "Gün")]
        public int Gun { get; set; }

        [Required(ErrorMessage = "Başlangıç saati zorunludur.")]
        [RegularExpression(@"^([01]\d|2[0-3]):[0-5]\d$", ErrorMessage = "Başlangıç saati SS:dd biçiminde olmalıdır.")]
        [Display(Name = "Başlangıç Saati")]
        public string Baslangic { get; set; } = string.Empty;

        [Required(ErrorMessage = "Bitiş saati zorunludur.")]
        [RegularExpression(@"^([01]\d|2[0-3]):[0-5]\d$", ErrorMessage = "Bitiş saati SS:dd biçiminde olmalıdır.")]
        [Display(Name = "Bitiş Saati")]
        public string Bitis { get; set; } = string.Empty;

        [Required(ErrorMessage = "Derslik seçiniz.")]
        [Display(Name = "Derslik")]
        public int? DerslikId { get; set; }

        [Display(Name = "Akademisyen")]
        public int? AkademisyenId { get; set; }

        public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
        {
            if (TimeOnly.TryParseExact(Baslangic, "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var baslangic) &&
                TimeOnly.TryParseExact(Bitis, "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var bitis) &&
                bitis <= baslangic)
            {
                yield return new ValidationResult("Bitiş saati başlangıç saatinden sonra olmalıdır.", new[] { nameof(Bitis) });
            }
        }
    }

    public record YonetimMasaBilgisi(int Id, string MasaNo, int Kat, int Kapasite, bool PrizVarMi, bool AktifMi);

    public record MasaIslemSonucu(YonetimMasaBilgisi Masa, int IleriRezervasyonSayisi);

    public class MasaIstegi
    {
        [Required(ErrorMessage = "Masa numarası zorunludur.")]
        [StringLength(20, ErrorMessage = "Masa numarası en fazla {1} karakter olabilir.")]
        [Display(Name = "Masa No")]
        public string MasaNo { get; set; } = string.Empty;

        [Range(-2, 10, ErrorMessage = "Kat {1} ile {2} arasında olmalıdır.")]
        [Display(Name = "Kat")]
        public int Kat { get; set; }

        [Range(1, 12, ErrorMessage = "Kapasite {1} ile {2} arasında olmalıdır.")]
        [Display(Name = "Kapasite")]
        public int Kapasite { get; set; } = 1;

        [Display(Name = "Priz Var mı?")]
        public bool PrizVarMi { get; set; }

        [Display(Name = "Kullanımda mı?")]
        public bool AktifMi { get; set; } = true;
    }

    public class MasaDurumIstegi
    {
        [Required(ErrorMessage = "Masanın açık mı kapalı mı olacağını gönderin.")]
        public bool? AktifMi { get; set; }
    }
}
