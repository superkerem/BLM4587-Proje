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
    [Route("api/yemekhane")]
    [Authorize]
    public class YemekhaneController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public YemekhaneController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpGet("menu")]
        [ProducesResponseType<YemekMenusuBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Menu([FromQuery] string? tarih, [FromQuery] string? ogun)
        {
            if (!TarihiCoz(tarih, out var gun))
            {
                return BadRequest(HataYaniti.Alan("tarih", "Tarih yyyy-MM-dd biçiminde olmalıdır."));
            }

            if (!OgunuCoz(ogun, out var ogunTuru))
            {
                return BadRequest(HataYaniti.Alan("ogun", "Öğün Ogle ya da Aksam olmalıdır."));
            }

            var menu = await _context.YemekMenuleri
                .AsNoTracking()
                .FirstOrDefaultAsync(m => m.Tarih == gun && m.Ogun == ogunTuru);

            return menu == null ? NotFound(new HataYaniti("Bu gün için menü yok.")) : Ok(MenuyuDonustur(menu));
        }

        [HttpGet("haftalik")]
        [ProducesResponseType<List<YemekMenusuBilgisi>>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        public async Task<IActionResult> Haftalik([FromQuery] string? tarih, [FromQuery] string? ogun)
        {
            if (!TarihiCoz(tarih, out var gun))
            {
                return BadRequest(HataYaniti.Alan("tarih", "Tarih yyyy-MM-dd biçiminde olmalıdır."));
            }

            if (!OgunuCoz(ogun, out var ogunTuru))
            {
                return BadRequest(HataYaniti.Alan("ogun", "Öğün Ogle ya da Aksam olmalıdır."));
            }

            var haftaBasi = gun.AddDays(-(((int)gun.DayOfWeek + 6) % 7));
            var haftaSonu = haftaBasi.AddDays(ogunTuru == OgunTuru.Aksam ? 6 : 4);

            var menuler = await _context.YemekMenuleri
                .AsNoTracking()
                .Where(m => m.Ogun == ogunTuru && m.Tarih >= haftaBasi && m.Tarih <= haftaSonu)
                .OrderBy(m => m.Tarih)
                .ToListAsync();

            return Ok(menuler.Select(MenuyuDonustur));
        }

        [HttpGet("kantinler")]
        [ProducesResponseType<List<KantinBilgisi>>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Kantinler()
        {
            var kantinler = await _context.Mekanlar
                .AsNoTracking()
                .Where(m => m.Tur == MekanTuru.Kantin)
                .Include(m => m.Urunler)
                .OrderBy(m => m.Ad)
                .ToListAsync();

            return Ok(kantinler.Select(KantiniDonustur));
        }

        [HttpGet("kantinler/{id:int}")]
        [ProducesResponseType<KantinBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Kantin(int id)
        {
            var kantin = await _context.Mekanlar
                .AsNoTracking()
                .Include(m => m.Urunler)
                .FirstOrDefaultAsync(m => m.Id == id && m.Tur == MekanTuru.Kantin);

            return kantin == null ? NotFound(new HataYaniti("Kantin bulunamadı.")) : Ok(KantiniDonustur(kantin));
        }

        [HttpGet("binalar")]
        [ProducesResponseType<List<YemekhaneBinasi>>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Binalar()
        {
            var binalar = await _context.Mekanlar
                .AsNoTracking()
                .Where(m => m.Tur == MekanTuru.Yemekhane)
                .OrderBy(m => m.Ad)
                .Select(m => new YemekhaneBinasi(m.Id, m.Ad))
                .ToListAsync();

            return Ok(binalar);
        }

        private static bool TarihiCoz(string? metin, out DateOnly gun)
        {
            if (string.IsNullOrWhiteSpace(metin))
            {
                gun = DateOnly.FromDateTime(KutuphaneKurallari.TurkiyeSaati(DateTime.UtcNow));
                return true;
            }

            return DateOnly.TryParseExact(metin, "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out gun);
        }

        private static bool OgunuCoz(string? metin, out OgunTuru ogun)
        {
            if (string.IsNullOrWhiteSpace(metin))
            {
                ogun = OgunTuru.Ogle;
                return true;
            }

            return Enum.TryParse(metin, true, out ogun) && Enum.IsDefined(ogun);
        }

        public static YemekMenusuBilgisi MenuyuDonustur(YemekMenusu m) => new(
            m.Id,
            m.Tarih.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
            m.Ogun.ToString(),
            m.Corba,
            m.CorbaKalori,
            m.AnaYemek,
            m.AnaYemekKalori,
            m.YanYemek,
            m.YanYemekKalori,
            m.Tatli,
            m.TatliKalori,
            m.VejetaryenSecenek,
            m.Kalori);

        public static KantinUrunuBilgisi UrunuDonustur(KantinUrunu u) =>
            new(u.Id, u.MekanId, u.Ad, u.Kategori.ToString(), u.Fiyat, u.MevcutMu);

        private static KantinBilgisi KantiniDonustur(Mekan m) => new(
            m.Id,
            m.Ad,
            m.Tur.ToString(),
            m.Urunler
                .OrderBy(u => u.Kategori)
                .ThenBy(u => u.Ad)
                .Select(UrunuDonustur)
                .ToList());
    }
}
