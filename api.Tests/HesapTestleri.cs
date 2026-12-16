using System.Net;
using System.Net.Http.Json;
using api.Dtos;
using api.Models;

namespace api.Tests
{
    [Collection("Api")]
    public class HesapTestleri
    {
        private readonly ApiFabrikasi _api;

        public HesapTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        [Fact]
        public async Task Kayit_olan_kisi_Kullanici_rolunu_alir_ve_token_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            Assert.False(string.IsNullOrWhiteSpace(oturum.Token));
            Assert.Equal(new[] { Roller.Kullanici }, oturum.Kullanici.Roller);
        }

        [Fact]
        public async Task Ogrenci_numarasi_ve_eposta_ile_giris_yapilabilir()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var istemci = _api.Istemci();

            var noIle = await istemci.PostAsJsonAsync("/api/hesap/giris",
                new GirisIstegi { KullaniciAdiVeyaEmail = oturum.Kullanici.OgrenciNo!, Sifre = "sifre1234" });
            var epostaIle = await istemci.PostAsJsonAsync("/api/hesap/giris",
                new GirisIstegi { KullaniciAdiVeyaEmail = oturum.Kullanici.Email!, Sifre = "sifre1234" });

            Assert.Equal(HttpStatusCode.OK, noIle.StatusCode);
            Assert.Equal(HttpStatusCode.OK, epostaIle.StatusCode);
        }

        [Fact]
        public async Task Yanlis_sifre_401_ve_Turkce_mesaj_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var yanit = await _api.Istemci().PostAsJsonAsync("/api/hesap/giris",
                new GirisIstegi { KullaniciAdiVeyaEmail = oturum.Kullanici.Email!, Sifre = "yanlis1234" });

            Assert.Equal(HttpStatusCode.Unauthorized, yanit.StatusCode);
            var hata = await yanit.Content.ReadFromJsonAsync<HataYaniti>();
            Assert.Equal("Kullanıcı bilgileri veya şifre hatalı.", hata!.Mesaj);
        }

        [Fact]
        public async Task Sifreler_eslesmezse_kayit_400_ve_alan_hatasi_doner()
        {
            var istek = new KayitIstegi
            {
                Ad = "Ali",
                Soyad = "Veli",
                Email = "eslesmeyen@test.local",
                Sifre = "sifre1234",
                SifreTekrar = "baska1234"
            };

            var yanit = await _api.Istemci().PostAsJsonAsync("/api/hesap/kayit", istek);

            Assert.Equal(HttpStatusCode.BadRequest, yanit.StatusCode);
            var hata = await yanit.Content.ReadFromJsonAsync<HataYaniti>();
            Assert.True(hata!.Hatalar!.ContainsKey("sifreTekrar"));
        }

        [Fact]
        public async Task Ben_ucu_token_ile_kullanici_bilgisini_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var bilgi = await _api.Istemci(oturum.Token).GetFromJsonAsync<KullaniciBilgisi>("/api/hesap/ben");

            Assert.Equal(oturum.Kullanici.Id, bilgi!.Id);
        }
    }
}
