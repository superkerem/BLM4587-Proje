using System.Globalization;
using System.Text.RegularExpressions;
using api.Models;

namespace api.Services
{
    public static class RingYardimcisi
    {
        public static readonly IReadOnlySet<int> KampusDurakNolari = new HashSet<int>
        {
            11288, 11329, 12573, 12579, 12580, 12720, 12746, 13181, 13182, 13183, 13184, 13185
        };

        private static readonly Regex DurakNoBicimi = new(@"\((\d+)\)\s*$");

        private static readonly Regex KmBicimi = new(@"(\d+)\s*km");

        private static readonly Regex DakikaBicimi = new(@"yaklaşık\s+(\d+)\s+dakika");

        public static int? DurakNo(string? ad)
        {
            var eslesme = DurakNoBicimi.Match(ad ?? string.Empty);
            return eslesme.Success ? int.Parse(eslesme.Groups[1].Value, CultureInfo.InvariantCulture) : null;
        }

        public static bool KampusDuragiMi(string? ad) => DurakNo(ad) is int no && KampusDurakNolari.Contains(no);

        public static string HatKodu(string ad)
        {
            var bosluk = ad.IndexOf(' ');
            return bosluk < 0 ? ad : ad[..bosluk];
        }

        public static string HatYonu(string ad)
        {
            var bosluk = ad.IndexOf(' ');
            return bosluk < 0 ? string.Empty : ad[(bosluk + 1)..].Trim();
        }

        public static int? Km(string? aciklama) => Sayi(KmBicimi, aciklama);

        public static int? Dakika(string? aciklama) => Sayi(DakikaBicimi, aciklama);

        public static bool GunCoz(string? metin, out RingGunTuru gun)
        {
            switch (metin?.Trim().ToLowerInvariant())
            {
                case "hafta-ici":
                    gun = RingGunTuru.HaftaIci;
                    return true;
                case "cumartesi":
                    gun = RingGunTuru.Cumartesi;
                    return true;
                case "pazar":
                    gun = RingGunTuru.Pazar;
                    return true;
                default:
                    gun = RingGunTuru.HaftaIci;
                    return false;
            }
        }

        public static string GunMetni(RingGunTuru gun) => gun switch
        {
            RingGunTuru.Cumartesi => "cumartesi",
            RingGunTuru.Pazar => "pazar",
            _ => "hafta-ici"
        };

        public static string Saat(TimeOnly saat) => saat.ToString("HH:mm", CultureInfo.InvariantCulture);

        private static int? Sayi(Regex bicim, string? metin)
        {
            var eslesme = bicim.Match(metin ?? string.Empty);
            return eslesme.Success ? int.Parse(eslesme.Groups[1].Value, CultureInfo.InvariantCulture) : null;
        }
    }
}
