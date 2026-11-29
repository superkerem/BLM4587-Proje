using System.Globalization;
using api.Data;
using api.Dtos;
using api.Models;
using api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace api.Controllers
{
    [ApiController]
    [Route("api/yonetim")]
    [Authorize(Policy = Politikalar.SadeceYonetici)]
    public class YonetimYemekhaneController : ControllerBase
    {
        private const long EnBuyukDosya = 2 * 1024 * 1024;

        private readonly ApplicationDbContext _context;

        public YonetimYemekhaneController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpPost("yemek-menuleri/onizleme")]
        [Consumes("multipart/form-data")]
        [RequestSizeLimit(EnBuyukDosya + 64 * 1024)]
        [ProducesResponseType<MenuOnizlemeYaniti>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> MenuOnizle([FromForm] MenuDosyasiIstegi istek)
        {
            var dosya = istek.Dosya!;
            if (dosya.Length == 0)
            {
                return BadRequest(HataYaniti.Alan("dosya", "Seçilen dosya boş."));
            }

            if (!Path.GetExtension(dosya.FileName).Equals(".xlsx", StringComparison.OrdinalIgnoreCase))
            {
                return BadRequest(HataYaniti.Alan("dosya", "Sadece .xlsx uzantılı Excel dosyası yüklenebilir."));
            }

            if (dosya.Length > EnBuyukDosya)
            {
                return BadRequest(HataYaniti.Alan("dosya", "Dosya en fazla 2 MB olabilir."));
            }

            YemekMenusuOkuyucu.OkumaSonucu sonuc;
            try
            {
                await using var akis = dosya.OpenReadStream();
                sonuc = YemekMenusuOkuyucu.Oku(akis);
            }
            catch (Exception)
            {
                return BadRequest(HataYaniti.Alan("dosya", "Dosya okunamadı. SKS'nin yayımladığı menü Excel dosyasını seçtiğinizden emin olun."));
            }

            if (sonuc.Satirlar.Count == 0)
            {
                return BadRequest(HataYaniti.Alan("dosya", "Dosyada tarihli menü satırı bulunamadı. A sütununda tarih olmalı."));
            }

            var ogun = Enum.Parse<OgunTuru>(istek.Ogun);
            var tarihler = sonuc.Satirlar.Select(s => s.Tarih).Distinct().ToList();
            var mevcutTarihler = await _context.YemekMenuleri
                .Where(m => m.Ogun == ogun && tarihler.Contains(m.Tarih))
                .Select(m => m.Tarih)
                .ToListAsync();

            var satirlar = sonuc.Satirlar
                .OrderBy(s => s.Tarih)
                .ThenBy(s => s.Satir)
                .Select(s => new MenuOnizlemeSatiri(
                    s.Satir,
                    TarihMetni(s.Tarih),
                    s.Corba,
                    s.CorbaKalori,
                    s.AnaYemek,
                    s.AnaYemekKalori,
                    s.YanYemek,
                    s.YanYemekKalori,
                    s.Tatli,
                    s.TatliKalori,
                    s.Kalori,
                    s.Uyarilar,
                    s.HataliMi,
                    mevcutTarihler.Contains(s.Tarih),
                    !s.HataliMi && s.Uyarilar.Count == 0))
                .ToList();

            return Ok(new MenuOnizlemeYaniti(sonuc.Baslik, ogun.ToString(), satirlar));
        }

        [HttpPost("yemek-menuleri")]
        [ProducesResponseType<MenuKayitSonucu>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> MenuKaydet(MenuKaydetIstegi istek)
        {
            var ogun = Enum.Parse<OgunTuru>(istek.Ogun);
            var satirlar = istek.Menuler
                .Select(m => (Tarih: DateOnly.ParseExact(m.Tarih, "yyyy-MM-dd", CultureInfo.InvariantCulture), Menu: m))
                .ToList();

            var tarihler = satirlar.Select(s => s.Tarih).ToList();
            var mevcutlar = await _context.YemekMenuleri
                .Where(m => m.Ogun == ogun && tarihler.Contains(m.Tarih))
                .ToDictionaryAsync(m => m.Tarih);

            var eklenen = 0;
            foreach (var (tarih, satir) in satirlar)
            {
                if (!mevcutlar.TryGetValue(tarih, out var menu))
                {
                    menu = new YemekMenusu { Tarih = tarih, Ogun = ogun };
                    _context.YemekMenuleri.Add(menu);
                    eklenen++;
                }

                menu.Corba = Temizle(satir.Corba)!;
                menu.CorbaKalori = satir.CorbaKalori;
                menu.AnaYemek = Temizle(satir.AnaYemek)!;
                menu.AnaYemekKalori = satir.AnaYemekKalori;
                menu.YanYemek = Temizle(satir.YanYemek);
                menu.YanYemekKalori = menu.YanYemek == null ? null : satir.YanYemekKalori;
                menu.Tatli = Temizle(satir.Tatli);
                menu.TatliKalori = menu.Tatli == null ? null : satir.TatliKalori;
                menu.Kalori = satir.Kalori;
            }

            await _context.SaveChangesAsync();
            return Ok(new MenuKayitSonucu(eklenen, satirlar.Count - eklenen));
        }

        [HttpGet("yemek-menuleri")]
        [ProducesResponseType<List<AylikMenuOzeti>>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> MenuOzeti()
        {
            var menuler = await _context.YemekMenuleri
                .AsNoTracking()
                .Select(m => new { m.Tarih, m.Ogun })
                .ToListAsync();

            var ozet = menuler
                .GroupBy(m => new { m.Tarih.Year, m.Tarih.Month, m.Ogun })
                .OrderByDescending(g => g.Key.Year)
                .ThenByDescending(g => g.Key.Month)
                .ThenBy(g => g.Key.Ogun)
                .Select(g => new AylikMenuOzeti(
                    g.Key.Year,
                    g.Key.Month,
                    g.Key.Ogun.ToString(),
                    g.Count(),
                    TarihMetni(g.Min(m => m.Tarih)),
                    TarihMetni(g.Max(m => m.Tarih))))
                .ToList();

            return Ok(ozet);
        }

        [HttpDelete("yemek-menuleri")]
        [ProducesResponseType<MenuSilmeSonucu>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> AyiSil([FromQuery] int yil, [FromQuery] int ay, [FromQuery] string? ogun)
        {
            if (yil is < 2000 or > 2100 || ay is < 1 or > 12)
            {
                return BadRequest(new HataYaniti("Geçerli bir yıl ve ay gönderin."));
            }

            if (!Enum.TryParse<OgunTuru>(ogun, true, out var ogunTuru) || !Enum.IsDefined(ogunTuru))
            {
                return BadRequest(HataYaniti.Alan("ogun", "Öğün Ogle ya da Aksam olmalıdır."));
            }

            var ilkGun = new DateOnly(yil, ay, 1);
            var sonrakiAy = ilkGun.AddMonths(1);
            var silinen = await _context.YemekMenuleri
                .Where(m => m.Ogun == ogunTuru && m.Tarih >= ilkGun && m.Tarih < sonrakiAy)
                .ExecuteDeleteAsync();

            return Ok(new MenuSilmeSonucu(silinen));
        }

        [HttpGet("kantin-urunleri/{id:int}")]
        [ProducesResponseType<KantinUrunuBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> UrunGetir(int id)
        {
            var urun = await _context.KantinUrunleri.AsNoTracking().FirstOrDefaultAsync(u => u.Id == id);
            return urun == null ? NotFound(new HataYaniti("Ürün bulunamadı.")) : Ok(YemekhaneController.UrunuDonustur(urun));
        }

        [HttpPost("kantin-urunleri")]
        [ProducesResponseType<KantinUrunuBilgisi>(StatusCodes.Status201Created)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> UrunEkle(KantinUrunuIstegi istek)
        {
            if (!await KantinVarMiAsync(istek.MekanId))
            {
                return BadRequest(HataYaniti.Alan("mekanId", "Seçilen kantin bulunamadı."));
            }

            var urun = new KantinUrunu();
            Doldur(urun, istek);
            _context.KantinUrunleri.Add(urun);
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(UrunGetir), new { id = urun.Id }, YemekhaneController.UrunuDonustur(urun));
        }

        [HttpPut("kantin-urunleri/{id:int}")]
        [ProducesResponseType<KantinUrunuBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> UrunGuncelle(int id, KantinUrunuIstegi istek)
        {
            var urun = await _context.KantinUrunleri.FindAsync(id);
            if (urun == null)
            {
                return NotFound(new HataYaniti("Ürün bulunamadı."));
            }

            if (!await KantinVarMiAsync(istek.MekanId))
            {
                return BadRequest(HataYaniti.Alan("mekanId", "Seçilen kantin bulunamadı."));
            }

            Doldur(urun, istek);
            await _context.SaveChangesAsync();
            return Ok(YemekhaneController.UrunuDonustur(urun));
        }

        [HttpPost("kantin-urunleri/{id:int}/durum")]
        [ProducesResponseType<KantinUrunuBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> DurumDegistir(int id)
        {
            var urun = await _context.KantinUrunleri.FindAsync(id);
            if (urun == null)
            {
                return NotFound(new HataYaniti("Ürün bulunamadı."));
            }

            urun.MevcutMu = !urun.MevcutMu;
            await _context.SaveChangesAsync();
            return Ok(YemekhaneController.UrunuDonustur(urun));
        }

        [HttpDelete("kantin-urunleri/{id:int}")]
        [ProducesResponseType(StatusCodes.Status204NoContent)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> UrunSil(int id)
        {
            var urun = await _context.KantinUrunleri.FindAsync(id);
            if (urun == null)
            {
                return NotFound(new HataYaniti("Ürün bulunamadı."));
            }

            _context.KantinUrunleri.Remove(urun);
            await _context.SaveChangesAsync();
            return NoContent();
        }

        private Task<bool> KantinVarMiAsync(int? mekanId) =>
            _context.Mekanlar.AnyAsync(m => m.Id == mekanId && m.Tur == MekanTuru.Kantin);

        private static void Doldur(KantinUrunu urun, KantinUrunuIstegi istek)
        {
            urun.MekanId = istek.MekanId!.Value;
            urun.Kategori = Enum.Parse<UrunKategorisi>(istek.Kategori);
            urun.Ad = string.Join(' ', istek.Ad.Split(' ', StringSplitOptions.RemoveEmptyEntries));
            urun.Fiyat = istek.FiyatDegeri!.Value;
            urun.MevcutMu = istek.MevcutMu;
        }

        private static string? Temizle(string? metin)
        {
            if (string.IsNullOrWhiteSpace(metin))
            {
                return null;
            }

            return string.Join(' ', metin.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries));
        }

        private static string TarihMetni(DateOnly tarih) => tarih.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    }
}
