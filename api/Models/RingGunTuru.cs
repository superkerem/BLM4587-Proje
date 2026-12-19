using System.ComponentModel.DataAnnotations;
using System.Reflection;

namespace api.Models
{
    public enum RingGunTuru
    {
        [Display(Name = "Hafta İçi")]
        HaftaIci,

        [Display(Name = "Cumartesi")]
        Cumartesi,

        [Display(Name = "Pazar")]
        Pazar
    }

    public static class RingGunTuruUzantilari
    {
        public static string GorunenAd(this RingGunTuru gun) =>
            typeof(RingGunTuru).GetMember(gun.ToString())[0]
                .GetCustomAttribute<DisplayAttribute>()?.Name ?? gun.ToString();

        public static RingGunTuru GunTuru(this DateOnly tarih) => tarih.DayOfWeek switch
        {
            DayOfWeek.Saturday => RingGunTuru.Cumartesi,
            DayOfWeek.Sunday => RingGunTuru.Pazar,
            _ => RingGunTuru.HaftaIci
        };
    }
}
