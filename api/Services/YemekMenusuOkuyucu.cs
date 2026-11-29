using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;
using ClosedXML.Excel;

namespace api.Services
{
    public static class YemekMenusuOkuyucu
    {
        public const int EnUzunAd = 80;

        public const int EnYuksekKalori = 3000;

        private static readonly CultureInfo Tr = new("tr-TR");

        private static readonly Regex KaloriEki = new(@"\(\s*(\d+)\s*k?kal\s*\)?", RegexOptions.IgnoreCase);

        private static readonly Regex Bosluklar = new(@"\s+");

        private static readonly Regex Rakamlar = new(@"\d+");

        public record OkunanMenu(
            int Satir,
            DateOnly Tarih,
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
            bool HataliMi);

        public record OkumaSonucu(string Baslik, List<OkunanMenu> Satirlar);

        public static OkumaSonucu Oku(Stream dosya)
        {
            using var kitap = new XLWorkbook(dosya);
            var sayfa = kitap.Worksheet(1);

            var satirlar = new List<OkunanMenu>();
            foreach (var satir in sayfa.RowsUsed())
            {
                var tarih = TarihOku(satir.Cell(1));
                if (tarih == null)
                {
                    continue;
                }

                var uyarilar = new List<string>();
                var hatali = false;

                var corba = YemekAdi(satir.Cell(2));
                var anaYemek = YemekAdi(satir.Cell(3));
                var yanYemek = YemekAdi(satir.Cell(4));
                var tatli = YemekAdi(satir.Cell(5));
                var kalori = KaloriOku(satir.Cell(6));
                var corbaKalori = YemekKalorisi(satir.Cell(2), uyarilar);
                var anaYemekKalori = YemekKalorisi(satir.Cell(3), uyarilar);
                var yanYemekKalori = YemekKalorisi(satir.Cell(4), uyarilar);
                var tatliKalori = YemekKalorisi(satir.Cell(5), uyarilar);

                if (string.IsNullOrEmpty(corba) || string.IsNullOrEmpty(anaYemek))
                {
                    uyarilar.Add("Çorba ya da ana yemek boş.");
                    hatali = true;
                }

                if (new[] { corba, anaYemek, yanYemek, tatli }.Any(ad => ad.Length > EnUzunAd))
                {
                    uyarilar.Add($"Bir yemek adı {EnUzunAd} karakterden uzun.");
                    hatali = true;
                }

                if (kalori is < 0 or > EnYuksekKalori)
                {
                    uyarilar.Add($"Toplam kalori 0-{EnYuksekKalori} aralığının dışında, kalorisiz kaydedilecek.");
                    kalori = null;
                }

                if (satirlar.Any(s => s.Tarih == tarih))
                {
                    uyarilar.Add("Bu tarih dosyada daha önce geçiyor.");
                    hatali = true;
                }

                satirlar.Add(new OkunanMenu(
                    satir.RowNumber(),
                    tarih.Value,
                    corba,
                    corbaKalori,
                    anaYemek,
                    anaYemekKalori,
                    string.IsNullOrEmpty(yanYemek) ? null : yanYemek,
                    string.IsNullOrEmpty(yanYemek) ? null : yanYemekKalori,
                    string.IsNullOrEmpty(tatli) ? null : tatli,
                    string.IsNullOrEmpty(tatli) ? null : tatliKalori,
                    kalori,
                    uyarilar,
                    hatali));
            }

            AyDisindakileriIsaretle(satirlar);

            return new OkumaSonucu(BasligiBul(sayfa), satirlar);
        }

        private static void AyDisindakileriIsaretle(List<OkunanMenu> satirlar)
        {
            if (satirlar.Count == 0)
            {
                return;
            }

            var ay = satirlar
                .GroupBy(s => (s.Tarih.Year, s.Tarih.Month))
                .OrderByDescending(g => g.Count())
                .First().Key;

            var ayAdi = new DateOnly(ay.Year, ay.Month, 1).ToString("MMMM yyyy", Tr);
            foreach (var satir in satirlar.Where(s => (s.Tarih.Year, s.Tarih.Month) != ay))
            {
                satir.Uyarilar.Add($"Tarih dosyanın ayı ({ayAdi}) dışında, yanlış yazılmış olabilir.");
            }
        }

        private static string BasligiBul(IXLWorksheet sayfa)
        {
            for (var satir = 1; satir <= 4; satir++)
            {
                for (var sutun = 1; sutun <= 6; sutun++)
                {
                    var metin = HucreMetni(sayfa.Cell(satir, sutun));
                    if (!string.IsNullOrEmpty(metin) && !metin.StartsWith("ANKARA", StringComparison.OrdinalIgnoreCase))
                    {
                        return Bosluklar.Replace(metin, " ");
                    }
                }
            }

            return string.Empty;
        }

        private static DateOnly? TarihOku(IXLCell hucre)
        {
            if (hucre.DataType == XLDataType.DateTime)
            {
                return DateOnly.FromDateTime(hucre.GetDateTime());
            }

            if (hucre.DataType == XLDataType.Number)
            {
                var sayi = hucre.GetDouble();
                return sayi is > 30000 and < 80000 ? DateOnly.FromDateTime(DateTime.FromOADate(sayi)) : null;
            }

            var metin = HucreMetni(hucre);
            return DateTime.TryParse(metin, Tr, DateTimeStyles.None, out var tarih)
                ? DateOnly.FromDateTime(tarih)
                : null;
        }

        private static int? KaloriOku(IXLCell hucre)
        {
            if (hucre.DataType == XLDataType.Number)
            {
                return (int)Math.Round(hucre.GetDouble());
            }

            var eslesme = Rakamlar.Match(HucreMetni(hucre));
            return eslesme.Success && int.TryParse(eslesme.Value, out var kalori) ? kalori : null;
        }

        private static int? YemekKalorisi(IXLCell hucre, List<string> uyarilar)
        {
            var eslesme = KaloriEki.Match(HucreMetni(hucre));
            if (!eslesme.Success || !int.TryParse(eslesme.Groups[1].Value, out var kalori))
            {
                return null;
            }

            if (kalori > EnYuksekKalori)
            {
                uyarilar.Add($"Bir yemeğin kalorisi ({kalori}) 0-{EnYuksekKalori} aralığının dışında, kalorisiz kaydedilecek.");
                return null;
            }

            return kalori;
        }

        private static string YemekAdi(IXLCell hucre)
        {
            var metin = KaloriEki.Replace(HucreMetni(hucre), " ");
            metin = Bosluklar.Replace(metin, " ").Trim();
            return BasHarfleriBuyut(metin);
        }

        private static string HucreMetni(IXLCell hucre) =>
            hucre.IsEmpty() ? string.Empty : hucre.GetFormattedString().Trim();

        public static string BasHarfleriBuyut(string metin)
        {
            var kucuk = metin.ToLower(Tr);
            var sonuc = new StringBuilder(kucuk.Length);
            var kelimeBasi = true;

            foreach (var harf in kucuk)
            {
                sonuc.Append(kelimeBasi && char.IsLetter(harf) ? char.ToUpper(harf, Tr) : harf);
                kelimeBasi = !char.IsLetterOrDigit(harf) && harf is not ('\'' or '’');
            }

            return sonuc.ToString();
        }
    }
}
