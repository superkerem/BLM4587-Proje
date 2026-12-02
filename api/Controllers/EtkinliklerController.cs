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
    [Route("api/etkinlikler")]
    [Authorize]
    public class EtkinliklerController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public EtkinliklerController(ApplicationDbContext context)
        {
            _context = context;
        }

        // yaklasan=true: bugünden sonrakiler (yakından uzağa), false: geçmişler (yeniden eskiye), boş: hepsi.
        [HttpGet]
        [ProducesResponseType<List<EtkinlikBilgisi>>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Listele([FromQuery] bool? yaklasan, [FromQuery] string? topluluk)
        {
            var simdi = DateTime.UtcNow;
            var sorgu = _context.Etkinlikler.AsNoTracking().Include(e => e.Mekan).AsQueryable();

            if (!string.IsNullOrWhiteSpace(topluluk))
            {
                var ad = topluluk.Trim();
                sorgu = sorgu.Where(e => e.ToplulukAdi == ad);
            }

            sorgu = yaklasan switch
            {
                true => sorgu.Where(e => e.Tarih >= simdi).OrderBy(e => e.Tarih),
                false => sorgu.Where(e => e.Tarih < simdi).OrderByDescending(e => e.Tarih),
                null => sorgu.OrderBy(e => e.Tarih)
            };

            var etkinlikler = await sorgu.ToListAsync();
            return Ok(etkinlikler.Select(e => Donustur(e, simdi)));
        }

        [HttpGet("{id:int}")]
        [ProducesResponseType<EtkinlikBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Getir(int id)
        {
            var etkinlik = await _context.Etkinlikler
                .AsNoTracking()
                .Include(e => e.Mekan)
                .FirstOrDefaultAsync(e => e.Id == id);

            return etkinlik == null
                ? NotFound(new HataYaniti("Etkinlik bulunamadı."))
                : Ok(Donustur(etkinlik, DateTime.UtcNow));
        }

        [HttpGet("topluluklar")]
        [ProducesResponseType<List<string>>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Topluluklar()
        {
            var topluluklar = await _context.Etkinlikler
                .Select(e => e.ToplulukAdi)
                .Distinct()
                .OrderBy(t => t)
                .ToListAsync();

            return Ok(topluluklar);
        }

        public static EtkinlikBilgisi Donustur(Etkinlik e, DateTime simdiUtc)
        {
            var utc = DateTime.SpecifyKind(e.Tarih, DateTimeKind.Utc);
            var yerel = KutuphaneKurallari.TurkiyeSaati(utc);

            return new EtkinlikBilgisi(
                e.Id,
                e.Baslik,
                e.Aciklama,
                e.ToplulukAdi,
                utc,
                yerel.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture),
                yerel.ToString("HH:mm", CultureInfo.InvariantCulture),
                e.Konum,
                e.MekanId,
                e.Mekan?.Ad,
                utc < simdiUtc);
        }
    }
}
