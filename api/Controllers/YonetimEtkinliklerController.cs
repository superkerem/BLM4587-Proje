using api.Data;
using api.Dtos;
using api.Models;
using api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace api.Controllers
{
    // Etkinlik ekleme, düzenleme ve silme sadece Yönetici rolüne açık; diğer kullanıcılara 403 döner.
    [ApiController]
    [Route("api/yonetim/etkinlikler")]
    [Authorize(Policy = Politikalar.SadeceYonetici)]
    public class YonetimEtkinliklerController : ControllerBase
    {
        private readonly ApplicationDbContext _context;

        public YonetimEtkinliklerController(ApplicationDbContext context)
        {
            _context = context;
        }

        [HttpPost]
        [ProducesResponseType<EtkinlikBilgisi>(StatusCodes.Status201Created)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Ekle(EtkinlikIstegi istek)
        {
            if (istek.Gun == null || istek.SaatDegeri == null)
            {
                return BadRequest(HataYaniti.Alan("tarih", "Geçerli bir tarih ve saat giriniz."));
            }

            var (mekan, hata) = await BinayiBulAsync(istek.MekanId);
            if (hata != null)
            {
                return BadRequest(hata);
            }

            var etkinlik = new Etkinlik();
            Doldur(etkinlik, istek, mekan);
            _context.Etkinlikler.Add(etkinlik);
            await _context.SaveChangesAsync();

            return CreatedAtAction(
                nameof(EtkinliklerController.Getir),
                "Etkinlikler",
                new { id = etkinlik.Id },
                EtkinliklerController.Donustur(etkinlik, DateTime.UtcNow));
        }

        [HttpPut("{id:int}")]
        [ProducesResponseType<EtkinlikBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Guncelle(int id, EtkinlikIstegi istek)
        {
            var etkinlik = await _context.Etkinlikler.FindAsync(id);
            if (etkinlik == null)
            {
                return NotFound(new HataYaniti("Etkinlik bulunamadı."));
            }

            if (istek.Gun == null || istek.SaatDegeri == null)
            {
                return BadRequest(HataYaniti.Alan("tarih", "Geçerli bir tarih ve saat giriniz."));
            }

            var (mekan, hata) = await BinayiBulAsync(istek.MekanId);
            if (hata != null)
            {
                return BadRequest(hata);
            }

            Doldur(etkinlik, istek, mekan);
            await _context.SaveChangesAsync();

            return Ok(EtkinliklerController.Donustur(etkinlik, DateTime.UtcNow));
        }

        [HttpDelete("{id:int}")]
        [ProducesResponseType(StatusCodes.Status204NoContent)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> Sil(int id)
        {
            var etkinlik = await _context.Etkinlikler.FindAsync(id);
            if (etkinlik == null)
            {
                return NotFound(new HataYaniti("Etkinlik bulunamadı."));
            }

            _context.Etkinlikler.Remove(etkinlik);
            await _context.SaveChangesAsync();
            return NoContent();
        }

        // Haritada adı olan bir bina seçilmeli; adsız binalar listede görünmez.
        private async Task<(Mekan? Mekan, HataYaniti? Hata)> BinayiBulAsync(int? mekanId)
        {
            if (mekanId == null)
            {
                return (null, null);
            }

            var mekan = await _context.Mekanlar.FirstOrDefaultAsync(m => m.Id == mekanId && m.Ad != null);
            return mekan == null
                ? (null, HataYaniti.Alan("mekanId", "Seçilen bina bulunamadı."))
                : (mekan, null);
        }

        private static void Doldur(Etkinlik etkinlik, EtkinlikIstegi istek, Mekan? mekan)
        {
            var saat = istek.SaatDegeri!.Value;
            etkinlik.Baslik = istek.Baslik.Trim();
            etkinlik.Aciklama = istek.Aciklama.Trim();
            etkinlik.ToplulukAdi = istek.ToplulukAdi.Trim();
            etkinlik.Tarih = KutuphaneKurallari.Utc(istek.Gun!.Value, KutuphaneKurallari.Dakika(saat));
            etkinlik.Konum = string.IsNullOrWhiteSpace(istek.Konum) ? mekan!.Ad! : istek.Konum.Trim();
            etkinlik.MekanId = mekan?.Id;
            etkinlik.Mekan = mekan;
        }
    }
}
