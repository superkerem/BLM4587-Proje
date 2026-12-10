using api.Dtos;
using api.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.JsonWebTokens;

namespace api.Controllers
{
    [ApiController]
    [Route("api/yonetim")]
    [Authorize(Policy = Politikalar.SadeceYonetici)]
    public class YonetimController : ControllerBase
    {
        private readonly UserManager<Kullanici> _userManager;

        public YonetimController(UserManager<Kullanici> userManager)
        {
            _userManager = userManager;
        }

        [HttpGet("kullanicilar")]
        [ProducesResponseType<List<KullaniciBilgisi>>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status401Unauthorized)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        public async Task<IActionResult> Kullanicilar()
        {
            var kullanicilar = await _userManager.Users
                .OrderBy(k => k.KayitTarihi)
                .ToListAsync();

            var liste = new List<KullaniciBilgisi>();
            foreach (var k in kullanicilar)
            {
                var roller = await _userManager.GetRolesAsync(k);
                liste.Add(new KullaniciBilgisi(k.Id, k.Ad, k.Soyad, k.Email, k.OgrenciNo, roller, k.KayitTarihi));
            }

            return Ok(liste);
        }

        // Kullanıcının rolünü değiştirir: "Yonetici" ya da "Kullanici". Kişinin tek rolü olur.
        [HttpPut("kullanicilar/{id:int}/rol")]
        [ProducesResponseType<KullaniciBilgisi>(StatusCodes.Status200OK)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status400BadRequest)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status401Unauthorized)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status403Forbidden)]
        [ProducesResponseType<HataYaniti>(StatusCodes.Status404NotFound)]
        public async Task<IActionResult> RolDegistir(int id, RolDegistirmeIstegi istek)
        {
            if (!Roller.Tumu.Contains(istek.Rol))
            {
                return BadRequest(HataYaniti.Alan("rol", "Rol \"Yonetici\" ya da \"Kullanici\" olmalıdır."));
            }

            var kullanici = await _userManager.FindByIdAsync(id.ToString());
            if (kullanici == null)
            {
                return NotFound(new HataYaniti("Kullanıcı bulunamadı."));
            }

            // Yönetici kendi yetkisini kaldırırsa panele bir daha giremez; bu yüzden engellenir.
            var oturumdakiId = User.FindFirst(JwtRegisteredClaimNames.Sub)?.Value;
            if (oturumdakiId == kullanici.Id.ToString() && istek.Rol != Roller.Yonetici)
            {
                return BadRequest(new HataYaniti("Kendi yönetici yetkinizi kaldıramazsınız."));
            }

            var mevcutRoller = await _userManager.GetRolesAsync(kullanici);
            if (!(mevcutRoller.Count == 1 && mevcutRoller[0] == istek.Rol))
            {
                await _userManager.RemoveFromRolesAsync(kullanici, mevcutRoller);
                await _userManager.AddToRoleAsync(kullanici, istek.Rol);
            }

            var roller = await _userManager.GetRolesAsync(kullanici);
            return Ok(new KullaniciBilgisi(kullanici.Id, kullanici.Ad, kullanici.Soyad, kullanici.Email,
                kullanici.OgrenciNo, roller, kullanici.KayitTarihi));
        }
    }
}
