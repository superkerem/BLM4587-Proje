using System.ComponentModel.DataAnnotations;
using System.Reflection;

namespace api.Models
{
    public enum RingGunTuru
    {
        [Display(Name = "Hafta İçi")]
        HaftaIci,

        [Display(Name = "Hafta Sonu")]
        HaftaSonu
    }

    public static class RingGunTuruUzantilari
    {
        public static string GorunenAd(this RingGunTuru gun) =>
            typeof(RingGunTuru).GetMember(gun.ToString())[0]
                .GetCustomAttribute<DisplayAttribute>()?.Name ?? gun.ToString();

        public static RingGunTuru GunTuru(this DateOnly tarih) =>
            tarih.DayOfWeek is DayOfWeek.Saturday or DayOfWeek.Sunday
                ? RingGunTuru.HaftaSonu
                : RingGunTuru.HaftaIci;
    }
}
