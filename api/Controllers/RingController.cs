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
    [Route("api/ring")]
    [Authorize]
    public class RingController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public RingController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpGet("hatlar")]
        [ProducesResponseType<List<RingHattiBilgisi>>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Hatlar()
        {
            var hatlar = await _context.RingHatlari
                .AsNoTracking()
                .Where(h => h.AktifMi)
                .Include(h => h.Duraklar)
                .ThenInclude(d => d.Mekan)
                .Include(h => h.Seferler)
                .OrderBy(h => h.Id)
                .ToListAsync();

            return Ok(hatlar.Select(h => new RingHattiBilgisi(
                h.Id,
                h.Ad,
                RingYardimcisi.HatKodu(h.Ad),
                RingYardimcisi.HatYonu(h.Ad),
                h.Renk,
                h.Aciklama,
                RingYardimcisi.Km(h.Aciklama),
                RingYardimcisi.Dakika(h.Aciklama),
                DuraklariDonustur(h),
                new RingKalkislari(
                    Kalkislar(h, RingGunTuru.HaftaIci),
                    Kalkislar(h, RingGunTuru.Cumartesi),
                    Kalkislar(h, RingGunTuru.Pazar)))));
        }

        [HttpGet("hatlar/{id:int}/seferler")]
        [ProducesResponseType<RingSeferleriYaniti>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Seferler(int id, [FromQuery] string? gun)
        {
            if (!GunuBelirle(gun, out var gunTuru))
            {
                return BadRequest(HataYaniti.Alan("gun", "Gün hafta-ici, cumartesi ya da pazar olmalıdır."));
            }

            var hat = await _context.RingHatlari
                .AsNoTracking()
                .Include(h => h.Duraklar)
                .ThenInclude(d => d.Mekan)
                .Include(h => h.Seferler)
                .FirstOrDefaultAsync(h => h.Id == id);
            if (hat == null)
            {
                return NotFound(new HataYaniti("Hat bulunamadı."));
            }

            var duraklar = hat.Duraklar.OrderBy(d => d.Sira).ToList();
            var seferler = hat.Seferler
                .Where(s => s.GunTuru == gunTuru)
                .OrderBy(s => s.KalkisSaati)
                .Select(s => new RingSeferiBilgisi(
                    s.Id,
                    RingYardimcisi.Saat(s.KalkisSaati),
                    duraklar.Select(d => RingYardimcisi.Saat(s.DuragaVaris(d))).ToList()))
                .ToList();

            return Ok(new RingSeferleriYaniti(
                hat.Id,
                RingYardimcisi.HatKodu(hat.Ad),
                RingYardimcisi.HatYonu(hat.Ad),
                RingYardimcisi.GunMetni(gunTuru),
                gunTuru.GorunenAd(),
                DuraklariDonustur(hat),
                seferler));
        }

        [HttpGet("duraklar/{id:int}/siradaki")]
        [ProducesResponseType<DurakSiradakiYaniti>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Siradaki(int id)
        {
            var durak = await _context.Mekanlar
                .AsNoTracking()
                .FirstOrDefaultAsync(m => m.Id == id && m.Tur == MekanTuru.RingDuragi);
            if (durak == null)
            {
                return NotFound(new HataYaniti("Durak bulunamadı."));
            }

            var simdi = KutuphaneKurallari.TurkiyeSaati(DateTime.UtcNow);
            var bugun = DateOnly.FromDateTime(simdi).GunTuru();
            var simdikiDakika = simdi.Hour * 60 + simdi.Minute;

            var hatDuraklari = await _context.RingHattiDuraklari
                .AsNoTracking()
                .Where(d => d.MekanId == id && d.RingHatti!.AktifMi)
                .Include(d => d.RingHatti)
                .ThenInclude(h => h!.Seferler)
                .OrderBy(d => d.RingHattiId)
                .ToListAsync();

            var hatlar = hatDuraklari.Select(d =>
            {
                var hat = d.RingHatti!;
                var siradaki = hat.Seferler
                    .Where(s => s.GunTuru == bugun)
                    .Select(s => s.KalkisSaati.Hour * 60 + s.KalkisSaati.Minute + d.DakikaFarki)
                    .Where(varis => varis >= simdikiDakika)
                    .Order()
                    .Select(varis => (int?)varis)
                    .FirstOrDefault();

                return new DuraktanGecenHat(
                    hat.Id,
                    RingYardimcisi.HatKodu(hat.Ad),
                    RingYardimcisi.HatYonu(hat.Ad),
                    hat.Renk,
                    d.Sira,
                    siradaki is int dakika ? RingYardimcisi.Saat(new TimeOnly(dakika / 60 % 24, dakika % 60)) : null,
                    siradaki - simdikiDakika);
            }).ToList();

            return Ok(new DurakSiradakiYaniti(
                durak.Id,
                durak.Ad ?? string.Empty,
                RingYardimcisi.DurakNo(durak.Ad),
                RingYardimcisi.KampusDuragiMi(durak.Ad),
                RingYardimcisi.GunMetni(bugun),
                RingYardimcisi.Saat(TimeOnly.FromDateTime(simdi)),
                hatlar));
        }

        private static bool GunuBelirle(string? metin, out RingGunTuru gun)
        {
            if (string.IsNullOrWhiteSpace(metin))
            {
                gun = DateOnly.FromDateTime(KutuphaneKurallari.TurkiyeSaati(DateTime.UtcNow)).GunTuru();
                return true;
            }

            return RingYardimcisi.GunCoz(metin, out gun);
        }

        private static List<RingDuragiBilgisi> DuraklariDonustur(RingHatti hat) =>
            hat.Duraklar
                .OrderBy(d => d.Sira)
                .Select(d => new RingDuragiBilgisi(
                    d.MekanId,
                    d.Sira,
                    d.Mekan?.Ad ?? string.Empty,
                    RingYardimcisi.DurakNo(d.Mekan?.Ad),
                    d.Mekan?.Enlem ?? 0,
                    d.Mekan?.Boylam ?? 0,
                    d.DakikaFarki,
                    RingYardimcisi.KampusDuragiMi(d.Mekan?.Ad)))
                .ToList();

        private static List<string> Kalkislar(RingHatti hat, RingGunTuru gun) =>
            hat.Seferler
                .Where(s => s.GunTuru == gun)
                .OrderBy(s => s.KalkisSaati)
                .Select(s => RingYardimcisi.Saat(s.KalkisSaati))
                .ToList();
    }
}
