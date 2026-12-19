using api.Data;
using api.Models;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace api.Tests
{
    [Collection("Api")]
    public class RingVerisiTestleri
    {
        private readonly ApiFabrikasi _api;

        public RingVerisiTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        private async Task<T> VeritabanindanAsync<T>(Func<ApplicationDbContext, Task<T>> sorgu)
        {
            using var kapsam = _api.Services.CreateScope();
            return await sorgu(kapsam.ServiceProvider.GetRequiredService<ApplicationDbContext>());
        }

        [Fact]
        public async Task Ego_hatlari_ve_sefer_saatleri_eklenir()
        {
            var hatlar = await VeritabanindanAsync(c => c.RingHatlari
                .Include(h => h.Duraklar)
                .Include(h => h.Seferler)
                .OrderBy(h => h.Id)
                .ToListAsync());

            Assert.Equal(18, hatlar.Count);
            Assert.Equal("101 Gölbaşı-Haymana Yolu-Bahçelievler", hatlar[0].Ad);
            Assert.Equal(86, hatlar[0].Duraklar.Count);
            Assert.Equal(96, hatlar[1].Duraklar.Count);

            Assert.Equal(12, hatlar[0].Seferler.Count(s => s.GunTuru == RingGunTuru.HaftaIci));
            Assert.Equal(9, hatlar[0].Seferler.Count(s => s.GunTuru == RingGunTuru.Cumartesi));
            Assert.Equal(7, hatlar[0].Seferler.Count(s => s.GunTuru == RingGunTuru.Pazar));

            Assert.Equal(2, hatlar[1].Seferler.Count);
            Assert.All(hatlar[1].Seferler, s => Assert.Equal(RingGunTuru.HaftaIci, s.GunTuru));
        }

        [Fact]
        public async Task Duraklar_harita_mekani_olarak_eklenir_ve_sira_ile_dakika_dogru()
        {
            var duraklar = await VeritabanindanAsync(c => c.RingHattiDuraklari
                .Include(d => d.Mekan)
                .Where(d => d.RingHattiId == 1)
                .OrderBy(d => d.Sira)
                .ToListAsync());

            Assert.All(duraklar, d => Assert.Equal(MekanTuru.RingDuragi, d.Mekan!.Tur));
            Assert.All(duraklar, d => Assert.Contains("\"Point\"", d.Mekan!.Geometri));
            Assert.Equal("Gölbaşı Hareket Noktası (14043)", duraklar[0].Mekan!.Ad);
            Assert.Equal(86, duraklar.Count);
            Assert.Equal(new[] { 0, 0, 1, 1, 2, 2 }, duraklar.Take(6).Select(d => d.DakikaFarki));
        }

        [Fact]
        public void Duraga_varis_saati_kalkisa_dakika_eklenerek_bulunur()
        {
            var sefer = new RingSeferi { KalkisSaati = new TimeOnly(7, 50) };
            var durak = new RingHattiDuragi { DakikaFarki = 11 };

            Assert.Equal(new TimeOnly(8, 1), sefer.DuragaVaris(durak));
        }

        [Fact]
        public void Cumartesi_ve_pazar_ayri_gun_turudur()
        {
            Assert.Equal(RingGunTuru.HaftaIci, new DateOnly(2026, 12, 18).GunTuru());
            Assert.Equal(RingGunTuru.Cumartesi, new DateOnly(2026, 12, 19).GunTuru());
            Assert.Equal(RingGunTuru.Pazar, new DateOnly(2026, 12, 20).GunTuru());
        }

        [Fact]
        public async Task Tohumlama_tekrar_calisinca_veri_cogalmaz()
        {
            await KampusVerisiTohumlama.CalistirAsync(_api.Services);

            var durakSayisi = await VeritabanindanAsync(c => c.Mekanlar.CountAsync(m => m.Tur == MekanTuru.RingDuragi));
            var seferSayisi = await VeritabanindanAsync(c => c.RingSeferleri.CountAsync());

            Assert.Equal(260, durakSayisi);
            Assert.Equal(764, seferSayisi);
        }
    }
}
