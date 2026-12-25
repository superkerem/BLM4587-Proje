using api.Dtos;
using Microsoft.AspNetCore.Mvc;

namespace api.Controllers
{
    // Mobil uygulamadaki "Sunucu Ayarı" ekranı girilen adresin bu API olduğunu bununla kontrol eder.
    [ApiController]
    [Route("api/durum")]
    public class DurumController : ControllerBase
    {
        [HttpGet]
        [ProducesResponseType<DurumYaniti>(StatusCodes.Status200OK)]
        public DurumYaniti Get() => new("AÜ Hub API", DateTime.UtcNow);
    }
}
