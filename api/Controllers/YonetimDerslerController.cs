using System.Globalization;
using api.Data;
using api.Dtos;
using api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace api.Controllers
{
    [ApiController]
    [Route("api/yonetim")]
    [Authorize(Policy = Politikalar.SadeceYonetici)]
    public class YonetimDerslerController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public YonetimDerslerController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpGet("dersler")]
        [ProducesResponseType<List<YonetimDersBilgisi>>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Listele([FromQuery] int? gun, [FromQuery] int? derslikId)
        {
            if (gun is < 1 or > 7)
            {
                return BadRequest(HataYaniti.Alan("gun", "Gün 1 (Pazartesi) ile 7 (Pazar) arasında olmalıdır."));
            }

            var sorgu = DersSorgusu();
            if (gun != null)
            {
                sorgu = sorgu.Where(d => d.Gun == gun);
            }

            if (derslikId != null)
            {
                sorgu = sorgu.Where(d => d.DerslikId == derslikId);
            }

            var dersler = await sorgu
                .OrderBy(d => d.Gun)
                .ThenBy(d => d.BaslangicSaati)
                .ThenBy(d => d.Kod)
                .ToListAsync();

            return Ok(dersler.Select(Donustur));
        }

        [HttpGet("dersler/{id:int}")]
        [ProducesResponseType<YonetimDersBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Getir(int id)
        {
            var ders = await DersSorgusu().FirstOrDefaultAsync(d => d.Id == id);
            return ders == null ? NotFound(new HataYaniti("Ders bulunamadı.")) : Ok(Donustur(ders));
        }

        [HttpGet("dersler/secenekler")]
        [ProducesResponseType<DersSecenekleri>(StatusCodes.Status200OK)]
        public async Task<IActionResult> Secenekler()
        {
            var derslikler = await _context.Derslikler
                .AsNoTracking()
                .Include(d => d.Mekan)
                .OrderBy(d => d.Mekan == null)
                .ThenBy(d => d.Mekan!.Ad)
                .ThenBy(d => d.Ad)
                .Select(d => new DersDerslikSecenegi(d.Id, d.Ad, d.MekanId, d.Mekan == null ? null : d.Mekan.Ad))
                .ToListAsync();

            var akademisyenler = await _context.Akademisyenler
                .AsNoTracking()
                .OrderBy(a => a.Ad)
                .ThenBy(a => a.Soyad)
                .Select(a => new AkademisyenSecenegi(a.Id, (a.Unvan + " " + a.Ad + " " + a.Soyad).Trim()))
                .ToListAsync();

            var gruplar = await _context.Dersler
                .AsNoTracking()
                .Select(d => d.Grup)
                .Distinct()
                .OrderBy(g => g)
                .ToListAsync();

            return Ok(new DersSecenekleri(derslikler, akademisyenler, gruplar));
        }

        [HttpPost("dersler")]
        [ProducesResponseType<YonetimDersBilgisi>(StatusCodes.Status201Created)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Ekle(DersIstegi istek)
        {
            var hata = await DenetleAsync(istek, null);
            if (hata != null)
            {
                return BadRequest(hata);
            }

            var ders = new Ders();
            Doldur(ders, istek);
            _context.Dersler.Add(ders);
            await _context.SaveChangesAsync();

            var kayit = await DersSorgusu().FirstAsync(d => d.Id == ders.Id);
            return CreatedAtAction(nameof(Getir), new { id = ders.Id }, Donustur(kayit));
        }

        [HttpPut("dersler/{id:int}")]
        [ProducesResponseType<YonetimDersBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Guncelle(int id, DersIstegi istek)
        {
            var ders = await _context.Dersler.FindAsync(id);
            if (ders == null)
            {
                return NotFound(new HataYaniti("Ders bulunamadı."));
            }

            var hata = await DenetleAsync(istek, id);
            if (hata != null)
            {
                return BadRequest(hata);
            }

            Doldur(ders, istek);
            await _context.SaveChangesAsync();

            var kayit = await DersSorgusu().FirstAsync(d => d.Id == id);
            return Ok(Donustur(kayit));
        }

        [HttpDelete("dersler/{id:int}")]
        [ProducesResponseType(StatusCodes.Status204NoContent)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Sil(int id)
        {
            var ders = await _context.Dersler.FindAsync(id);
            if (ders == null)
            {
                return NotFound(new HataYaniti("Ders bulunamadı."));
            }

            _context.Dersler.Remove(ders);
            await _context.SaveChangesAsync();
            return NoContent();
        }

        private IQueryable<Ders> DersSorgusu() =>
            _context.Dersler
                .AsNoTracking()
                .Include(d => d.Derslik)
                .ThenInclude(d => d!.Mekan)
                .Include(d => d.Akademisyen);

        private async Task<HataYaniti?> DenetleAsync(DersIstegi istek, int? haricId)
        {
            var derslik = await _context.Derslikler.AsNoTracking().FirstOrDefaultAsync(d => d.Id == istek.DerslikId);
            if (derslik == null)
            {
                return HataYaniti.Alan("derslikId", "Seçilen derslik bulunamadı.");
            }

            Akademisyen? akademisyen = null;
            if (istek.AkademisyenId != null)
            {
                akademisyen = await _context.Akademisyenler.AsNoTracking().FirstOrDefaultAsync(a => a.Id == istek.AkademisyenId);
                if (akademisyen == null)
                {
                    return HataYaniti.Alan("akademisyenId", "Seçilen akademisyen bulunamadı.");
                }
            }

            var baslangic = SaatCoz(istek.Baslangic);
            var bitis = SaatCoz(istek.Bitis);
            var cakisanlar = await _context.Dersler
                .AsNoTracking()
                .Where(d => d.Gun == istek.Gun && d.Id != haricId &&
                    d.BaslangicSaati < bitis && d.BitisSaati > baslangic &&
                    (d.DerslikId == istek.DerslikId || (istek.AkademisyenId != null && d.AkademisyenId == istek.AkademisyenId)))
                .OrderBy(d => d.BaslangicSaati)
                .ToListAsync();

            var derslikCakismasi = cakisanlar.FirstOrDefault(d => d.DerslikId == istek.DerslikId);
            if (derslikCakismasi != null)
            {
                return new HataYaniti($"{derslik.Ad} dersliğinde bu saatte {DersOzeti(derslikCakismasi)} var.");
            }

            var akademisyenCakismasi = cakisanlar.FirstOrDefault(d => d.AkademisyenId == istek.AkademisyenId);
            if (akademisyenCakismasi != null && akademisyen != null)
            {
                return new HataYaniti(
                    $"{AdSoyad(akademisyen)} bu saatte {DersOzeti(akademisyenCakismasi)} dersine giriyor.");
            }

            return null;
        }

        private static string DersOzeti(Ders d) =>
            $"{d.Kod} {d.DersAdi} ({Saat(d.BaslangicSaati)}-{Saat(d.BitisSaati)})";

        private static string AdSoyad(Akademisyen a) => $"{a.Unvan} {a.Ad} {a.Soyad}".Trim();

        private static TimeOnly SaatCoz(string metin) => TimeOnly.ParseExact(metin, "HH:mm", CultureInfo.InvariantCulture);

        private static string Saat(TimeOnly saat) => saat.ToString("HH:mm", CultureInfo.InvariantCulture);

        private static void Doldur(Ders ders, DersIstegi istek)
        {
            ders.Kod = istek.Kod.Trim();
            ders.DersAdi = string.Join(' ', istek.DersAdi.Split(' ', StringSplitOptions.RemoveEmptyEntries));
            ders.LabMi = istek.LabMi;
            ders.Grup = istek.Grup.Trim();
            ders.Gun = istek.Gun;
            ders.BaslangicSaati = SaatCoz(istek.Baslangic);
            ders.BitisSaati = SaatCoz(istek.Bitis);
            ders.DerslikId = istek.DerslikId;
            ders.AkademisyenId = istek.AkademisyenId;
        }

        private static YonetimDersBilgisi Donustur(Ders d) => new(
            d.Id,
            d.Kod,
            d.DersAdi,
            d.LabMi,
            d.Grup,
            d.Gun,
            Saat(d.BaslangicSaati),
            Saat(d.BitisSaati),
            d.DerslikId,
            d.Derslik?.Ad,
            d.Derslik?.Mekan?.Ad,
            d.AkademisyenId,
            d.Akademisyen == null ? null : AdSoyad(d.Akademisyen));
    }
}
