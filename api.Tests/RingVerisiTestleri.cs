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
        public async Task Iki_hat_ve_sefer_saatleri_eklenir()
        {
            var hatlar = await VeritabanindanAsync(c => c.RingHatlari
                .Include(h => h.Duraklar)
                .Include(h => h.Seferler)
                .OrderBy(h => h.Id)
                .ToListAsync());

            Assert.Equal(new[] { "Ring 1 - Kampüs İçi", "Ring 2 - Teknokent" }, hatlar.Select(h => h.Ad));
            Assert.Equal(5, hatlar[0].Duraklar.Count);
            Assert.Equal(4, hatlar[1].Duraklar.Count);

            // Ring 1: hafta içi 07:30-21:30 20 dakikada bir (43), hafta sonu 09:00-19:00 saatte bir (11).
            Assert.Equal(43, hatlar[0].Seferler.Count(s => s.GunTuru == RingGunTuru.HaftaIci));
            Assert.Equal(11, hatlar[0].Seferler.Count(s => s.GunTuru == RingGunTuru.HaftaSonu));

            // Ring 2 hafta sonu çalışmaz.
            Assert.Equal(24, hatlar[1].Seferler.Count);
            Assert.DoesNotContain(hatlar[1].Seferler, s => s.GunTuru == RingGunTuru.HaftaSonu);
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
            Assert.Equal("Yurtlar Ring Durağı", duraklar[0].Mekan!.Ad);
            Assert.Equal(new[] { 0, 3, 7, 11, 14 }, duraklar.Select(d => d.DakikaFarki));
        }

        [Fact]
        public void Duraga_varis_saati_kalkisa_dakika_eklenerek_bulunur()
        {
            var sefer = new RingSeferi { KalkisSaati = new TimeOnly(7, 50) };
            var durak = new RingHattiDuragi { DakikaFarki = 11 };

            Assert.Equal(new TimeOnly(8, 1), sefer.DuragaVaris(durak));
        }

        [Fact]
        public void Cumartesi_ve_pazar_hafta_sonu_sayilir()
        {
            Assert.Equal(RingGunTuru.HaftaIci, new DateOnly(2026, 12, 18).GunTuru());
            Assert.Equal(RingGunTuru.HaftaSonu, new DateOnly(2026, 12, 19).GunTuru());
            Assert.Equal(RingGunTuru.HaftaSonu, new DateOnly(2026, 12, 20).GunTuru());
        }

        [Fact]
        public async Task Tohumlama_tekrar_calisinca_veri_cogalmaz()
        {
            await KampusVerisiTohumlama.CalistirAsync(_api.Services);

            var durakSayisi = await VeritabanindanAsync(c => c.Mekanlar.CountAsync(m => m.Tur == MekanTuru.RingDuragi));
            var seferSayisi = await VeritabanindanAsync(c => c.RingSeferleri.CountAsync());

            Assert.Equal(6, durakSayisi);
            Assert.Equal(78, seferSayisi);
        }
    }
}
