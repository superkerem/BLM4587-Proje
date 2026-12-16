using System.Net;
using System.Net.Http.Json;
using api.Dtos;

namespace api.Tests
{
    [Collection("Api")]
    public class YetkiTestleri
    {
        private readonly ApiFabrikasi _api;

        public YetkiTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        [Theory]
        [InlineData("/api/hesap/ben")]
        [InlineData("/api/kayip-esyalar")]
        [InlineData("/api/mekanlar")]
        [InlineData("/api/duyurular")]
        [InlineData("/api/yonetim/kullanicilar")]
        public async Task Token_olmadan_401_ve_hata_mesaji_doner(string adres)
        {
            var yanit = await _api.Istemci().GetAsync(adres);

            Assert.Equal(HttpStatusCode.Unauthorized, yanit.StatusCode);
            var hata = await yanit.Content.ReadFromJsonAsync<HataYaniti>();
            Assert.Equal("Bu işlem için giriş yapmalısınız.", hata!.Mesaj);
        }

        [Fact]
        public async Task Bozuk_token_401_doner()
        {
            var yanit = await _api.Istemci("bozuk.token.degeri").GetAsync("/api/kayip-esyalar");

            Assert.Equal(HttpStatusCode.Unauthorized, yanit.StatusCode);
        }

        [Theory]
        [InlineData("/api/yonetim/kullanicilar")]
        [InlineData("/api/yonetim/dersler")]
        [InlineData("/api/yonetim/kutuphane-masalari")]
        public async Task Ogrenci_yonetim_uc_noktalarina_girince_403_alir(string adres)
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var yanit = await _api.Istemci(oturum.Token).GetAsync(adres);

            Assert.Equal(HttpStatusCode.Forbidden, yanit.StatusCode);
            var hata = await yanit.Content.ReadFromJsonAsync<HataYaniti>();
            Assert.Equal("Bu işlem için yetkiniz yok.", hata!.Mesaj);
        }

        [Fact]
        public async Task Ogrenci_etkinlik_ekleyemez()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var istek = new EtkinlikIstegi
            {
                Baslik = "Yetkisiz etkinlik",
                Aciklama = "Öğrenci ekleyememeli.",
                ToplulukAdi = "Test Topluluğu",
                Tarih = "2027-01-20",
                Saat = "14:00",
                Konum = "Amfi"
            };

            var yanit = await _api.Istemci(oturum.Token).PostAsJsonAsync("/api/yonetim/etkinlikler", istek);

            Assert.Equal(HttpStatusCode.Forbidden, yanit.StatusCode);
        }
    }
}
