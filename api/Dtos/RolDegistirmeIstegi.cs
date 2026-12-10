using System.ComponentModel.DataAnnotations;

namespace api.Dtos
{
    public class RolDegistirmeIstegi
    {
        [Required(ErrorMessage = "Rol zorunludur.")]
        [Display(Name = "Rol")]
        public string Rol { get; set; } = string.Empty;
    }
}
