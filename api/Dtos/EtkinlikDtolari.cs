using System.ComponentModel.DataAnnotations;
using System.Globalization;

namespace api.Dtos
{
    // Tarih ve saat Türkiye saatiyle gelir, veritabanına UTC olarak yazılır.
    public class EtkinlikIstegi : IValidatableObject
    {
        [Required(ErrorMessage = "Başlık zorunludur.")]
        [StringLength(150, MinimumLength = 3, ErrorMessage = "Başlık {2}-{1} karakter arasında olmalıdır.")]
        [Display(Name = "Başlık")]
        public string Baslik { get; set; } = string.Empty;

        [Required(ErrorMessage = "Açıklama zorunludur.")]
        [StringLength(2000, ErrorMessage = "Açıklama en fazla {1} karakter olabilir.")]
        [Display(Name = "Açıklama")]
        public string Aciklama { get; set; } = string.Empty;

        [Required(ErrorMessage = "Topluluk adı zorunludur.")]
        [StringLength(100, MinimumLength = 2, ErrorMessage = "Topluluk adı {2}-{1} karakter arasında olmalıdır.")]
        [Display(Name = "Topluluk")]
        public string ToplulukAdi { get; set; } = string.Empty;

        [Required(ErrorMessage = "Tarih zorunludur.")]
        [RegularExpression(@"^\d{4}-\d{2}-\d{2}$", ErrorMessage = "Tarih YYYY-AA-GG biçiminde olmalıdır.")]
        [Display(Name = "Tarih")]
        public string Tarih { get; set; } = string.Empty;

        [Required(ErrorMessage = "Saat zorunludur.")]
        [RegularExpression(@"^([01]\d|2[0-3]):[0-5]\d$", ErrorMessage = "Saat SS:dd biçiminde olmalıdır.")]
        [Display(Name = "Saat")]
        public string Saat { get; set; } = string.Empty;

        [StringLength(150, ErrorMessage = "Konum en fazla {1} karakter olabilir.")]
        [Display(Name = "Konum")]
        public string? Konum { get; set; }

        [Display(Name = "Harita Konumu (Bina)")]
        public int? MekanId { get; set; }

        public DateOnly? Gun =>
            DateOnly.TryParseExact(Tarih, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out var gun)
                ? gun
                : null;

        public TimeOnly? SaatDegeri =>
            TimeOnly.TryParseExact(Saat, "HH:mm", CultureInfo.InvariantCulture, DateTimeStyles.None, out var saat)
                ? saat
                : null;

        public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
        {
            if (!string.IsNullOrWhiteSpace(Tarih) && Gun == null)
            {
                yield return new ValidationResult("Geçerli bir tarih giriniz.", new[] { nameof(Tarih) });
            }

            // Bina seçildiyse konum boş bırakılabilir, kaydederken binanın adı yazılır.
            if (string.IsNullOrWhiteSpace(Konum) && MekanId == null)
            {
                yield return new ValidationResult("Konum yazın ya da haritadan bir bina seçin.", new[] { nameof(Konum) });
            }
        }
    }

    public record EtkinlikBilgisi(
        int Id,
        string Baslik,
        string Aciklama,
        string ToplulukAdi,
        DateTime Tarih,
        string Gun,
        string Saat,
        string Konum,
        int? MekanId,
        string? MekanAdi,
        bool GectiMi);
}
