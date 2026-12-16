using System.ComponentModel.DataAnnotations;

namespace api.Models
{
    public class RingHatti
    {
        public int Id { get; set; }

        [Required(ErrorMessage = "Hat adı zorunludur.")]
        [StringLength(60, MinimumLength = 2, ErrorMessage = "Hat adı {2}-{1} karakter arasında olmalıdır.")]
        [Display(Name = "Hat Adı")]
        public string Ad { get; set; } = string.Empty;

        // Haritada hattın çizgisi ve sayfadaki etiketi bu renkte gösterilir.
        [Required]
        [RegularExpression("^#[0-9a-fA-F]{6}$", ErrorMessage = "Renk #RRGGBB biçiminde olmalıdır.")]
        [Display(Name = "Renk")]
        public string Renk { get; set; } = "#0d6efd";

        [StringLength(300, ErrorMessage = "Açıklama en fazla {1} karakter olabilir.")]
        [Display(Name = "Açıklama")]
        public string? Aciklama { get; set; }

        [Display(Name = "Çalışıyor mu?")]
        public bool AktifMi { get; set; } = true;

        public ICollection<RingHattiDuragi> Duraklar { get; set; } = new List<RingHattiDuragi>();

        public ICollection<RingSeferi> Seferler { get; set; } = new List<RingSeferi>();
    }
}
