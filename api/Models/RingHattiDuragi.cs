using System.ComponentModel.DataAnnotations;

namespace api.Models
{
    // Hattın hangi duraklardan hangi sırayla geçtiğini tutar.
    // Durağın kendisi haritadaki "Ring Durağı" türündeki mekandır.
    public class RingHattiDuragi
    {
        public int Id { get; set; }

        public int RingHattiId { get; set; }

        public RingHatti? RingHatti { get; set; }

        [Display(Name = "Durak")]
        public int MekanId { get; set; }

        public Mekan? Mekan { get; set; }

        [Range(1, 50)]
        [Display(Name = "Sıra")]
        public int Sira { get; set; }

        // İlk duraktan kalkıştan kaç dakika sonra bu durağa gelindiği.
        [Range(0, 180)]
        [Display(Name = "Kalkıştan Sonra (dk)")]
        public int DakikaFarki { get; set; }
    }
}
