using System.Net;
using System.Net.Http.Json;
using api.Dtos;
using Microsoft.AspNetCore.Hosting;
using Microsoft.Extensions.Configuration;

namespace api.Tests
{
    [Collection("Api")]
    public class GirisSiniriTestleri
    {
        private readonly ApiFabrikasi _api;

        public GirisSiniriTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        [Fact]
        public async Task Sinir_asilinca_giris_429_ve_Turkce_mesaj_doner()
        {
            // Aynı veritabanını kullanan, deneme sınırı 3 olan ayrı bir API örneği.
            await using var sinirli = _api.WithWebHostBuilder(b => b.ConfigureAppConfiguration((_, ayarlar) =>
                ayarlar.AddInMemoryCollection(new Dictionary<string, string?>
                {
                    ["GirisSiniri:IzinSayisi"] = "3",
                    ["GirisSiniri:SureSaniye"] = "60"
                })));
            var istemci = sinirli.CreateClient();
            var istek = new GirisIstegi { KullaniciAdiVeyaEmail = "yok@test.local", Sifre = "yanlis1234" };

            for (var i = 0; i < 3; i++)
            {
                var yanit = await istemci.PostAsJsonAsync("/api/hesap/giris", istek);
                Assert.Equal(HttpStatusCode.Unauthorized, yanit.StatusCode);
            }

            var engellenen = await istemci.PostAsJsonAsync("/api/hesap/giris", istek);
            var hata = await engellenen.Content.ReadFromJsonAsync<HataYaniti>();

            Assert.Equal(HttpStatusCode.TooManyRequests, engellenen.StatusCode);
            Assert.True(engellenen.Headers.Contains("Retry-After"));
            Assert.StartsWith("Çok fazla deneme yapıldı.", hata!.Mesaj);
        }

        [Fact]
        public async Task Durum_ucu_giris_gerektirmez()
        {
            var yanit = await _api.Istemci().GetFromJsonAsync<DurumYaniti>("/api/durum");

            Assert.Equal("AÜ Hub API", yanit!.Ad);
        }
    }
}
