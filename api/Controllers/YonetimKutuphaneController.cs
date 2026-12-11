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
    public class YonetimKutuphaneController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public YonetimKutuphaneController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpGet("kutuphane-masalari")]
        [ProducesResponseType<List<YonetimMasaBilgisi>>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Listele()
        {
            var masalar = await _context.KutuphaneMasalari
                .AsNoTracking()
                .OrderBy(m => m.Kat)
                .ThenBy(m => m.MasaNo)
                .ToListAsync();

            return Ok(masalar.Select(Donustur));
        }

        [HttpGet("kutuphane-masalari/{id:int}")]
        [ProducesResponseType<YonetimMasaBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Getir(int id)
        {
            var masa = await _context.KutuphaneMasalari.AsNoTracking().FirstOrDefaultAsync(m => m.Id == id);
            return masa == null ? NotFound(new HataYaniti("Masa bulunamadı.")) : Ok(Donustur(masa));
        }

        [HttpPost("kutuphane-masalari")]
        [ProducesResponseType<YonetimMasaBilgisi>(StatusCodes.Status201Created)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Ekle(MasaIstegi istek)
        {
            var masaNo = MasaNoTemizle(istek.MasaNo);
            if (await MasaNoKullanimdaMiAsync(masaNo, null))
            {
                return BadRequest(HataYaniti.Alan("masaNo", $"{masaNo} numaralı bir masa zaten var."));
            }

            var masa = new KutuphaneMasasi();
            Doldur(masa, istek, masaNo);
            _context.KutuphaneMasalari.Add(masa);
            await _context.SaveChangesAsync();

            return CreatedAtAction(nameof(Getir), new { id = masa.Id }, Donustur(masa));
        }

        [HttpPut("kutuphane-masalari/{id:int}")]
        [ProducesResponseType<MasaIslemSonucu>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Guncelle(int id, MasaIstegi istek)
        {
            var masa = await _context.KutuphaneMasalari.FindAsync(id);
            if (masa == null)
            {
                return NotFound(new HataYaniti("Masa bulunamadı."));
            }

            var masaNo = MasaNoTemizle(istek.MasaNo);
            if (await MasaNoKullanimdaMiAsync(masaNo, id))
            {
                return BadRequest(HataYaniti.Alan("masaNo", $"{masaNo} numaralı bir masa zaten var."));
            }

            Doldur(masa, istek, masaNo);
            await _context.SaveChangesAsync();

            return Ok(new MasaIslemSonucu(Donustur(masa), await IleriRezervasyonSayisiAsync(masa)));
        }

        [HttpPut("kutuphane-masalari/{id:int}/durum")]
        [ProducesResponseType<MasaIslemSonucu>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> DurumDegistir(int id, MasaDurumIstegi istek)
        {
            var masa = await _context.KutuphaneMasalari.FindAsync(id);
            if (masa == null)
            {
                return NotFound(new HataYaniti("Masa bulunamadı."));
            }

            masa.AktifMi = istek.AktifMi!.Value;
            await _context.SaveChangesAsync();

            return Ok(new MasaIslemSonucu(Donustur(masa), await IleriRezervasyonSayisiAsync(masa)));
        }

        private async Task<int> IleriRezervasyonSayisiAsync(KutuphaneMasasi masa)
        {
            if (masa.AktifMi)
            {
                return 0;
            }

            var simdi = DateTime.UtcNow;
            return await _context.KutuphaneRezervasyonlari
                .CountAsync(r => r.MasaId == masa.Id && !r.IptalEdildiMi && r.Bitis > simdi);
        }

        private Task<bool> MasaNoKullanimdaMiAsync(string masaNo, int? haricId)
        {
            var kucuk = masaNo.ToLower();
            return _context.KutuphaneMasalari.AnyAsync(m => m.Id != haricId && m.MasaNo.ToLower() == kucuk);
        }

        private static string MasaNoTemizle(string masaNo) =>
            string.Join(' ', masaNo.Split(' ', StringSplitOptions.RemoveEmptyEntries)).ToUpperInvariant();

        private static void Doldur(KutuphaneMasasi masa, MasaIstegi istek, string masaNo)
        {
            masa.MasaNo = masaNo;
            masa.Kat = istek.Kat;
            masa.Kapasite = istek.Kapasite;
            masa.PrizVarMi = istek.PrizVarMi;
            masa.AktifMi = istek.AktifMi;
        }

        private static YonetimMasaBilgisi Donustur(KutuphaneMasasi m) =>
            new(m.Id, m.MasaNo, m.Kat, m.Kapasite, m.PrizVarMi, m.AktifMi);
    }
}
