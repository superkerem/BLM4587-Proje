using System.ComponentModel.DataAnnotations;

namespace api.Models
{
    public class RingSeferi
    {
        public int Id { get; set; }

        public int RingHattiId { get; set; }

        public RingHatti? RingHatti { get; set; }

        // Hattın ilk durağından kalkış saati.
        [Display(Name = "Kalkış Saati")]
        public TimeOnly KalkisSaati { get; set; }

        [Display(Name = "Günler")]
        public RingGunTuru GunTuru { get; set; }

        public TimeOnly DuragaVaris(RingHattiDuragi durak) => KalkisSaati.AddMinutes(durak.DakikaFarki);
    }
}
