using System.Net;
using System.Net.Http.Json;
using api.Dtos;
using api.Models;

namespace api.Tests
{
    [Collection("Api")]
    public class YonetimTestleri
    {
        private readonly ApiFabrikasi _api;

        public YonetimTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        [Fact]
        public async Task Yonetici_kullanici_listesini_gorur()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var liste = await _api.Istemci(await _api.YoneticiTokeniAsync())
                .GetFromJsonAsync<List<KullaniciBilgisi>>("/api/yonetim/kullanicilar");

            Assert.Contains(liste!, k => k.Id == oturum.Kullanici.Id);
            Assert.Contains(liste!, k => k.Email == ApiFabrikasi.YoneticiEmail && k.Roller.Contains(Roller.Yonetici));
        }

        [Fact]
        public async Task Yonetici_yapilan_ogrenci_yeniden_girince_panele_girebilir()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var yonetici = _api.Istemci(await _api.YoneticiTokeniAsync());

            var rol = await yonetici.PutAsJsonAsync($"/api/yonetim/kullanicilar/{oturum.Kullanici.Id}/rol",
                new RolDegistirmeIstegi { Rol = Roller.Yonetici });
            var giris = await _api.Istemci().PostAsJsonAsync("/api/hesap/giris",
                new GirisIstegi { KullaniciAdiVeyaEmail = oturum.Kullanici.Email!, Sifre = "sifre1234" });
            var yeniToken = (await giris.Content.ReadFromJsonAsync<OturumYaniti>())!.Token;
            var panel = await _api.Istemci(yeniToken).GetAsync("/api/yonetim/kullanicilar");

            Assert.Equal(HttpStatusCode.OK, rol.StatusCode);
            Assert.Equal(new[] { Roller.Yonetici }, (await rol.Content.ReadFromJsonAsync<KullaniciBilgisi>())!.Roller);
            Assert.Equal(HttpStatusCode.OK, panel.StatusCode);
        }

        [Fact]
        public async Task Yonetici_kendi_yetkisini_kaldiramaz()
        {
            var yonetici = _api.Istemci(await _api.YoneticiTokeniAsync());
            var ben = await yonetici.GetFromJsonAsync<KullaniciBilgisi>("/api/hesap/ben");

            var yanit = await yonetici.PutAsJsonAsync($"/api/yonetim/kullanicilar/{ben!.Id}/rol",
                new RolDegistirmeIstegi { Rol = Roller.Kullanici });

            Assert.Equal(HttpStatusCode.BadRequest, yanit.StatusCode);
        }

        [Fact]
        public async Task Gecersiz_rol_400_olmayan_kullanici_404_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var yonetici = _api.Istemci(await _api.YoneticiTokeniAsync());

            var gecersiz = await yonetici.PutAsJsonAsync($"/api/yonetim/kullanicilar/{oturum.Kullanici.Id}/rol",
                new RolDegistirmeIstegi { Rol = "Admin" });
            var olmayan = await yonetici.PutAsJsonAsync("/api/yonetim/kullanicilar/999999/rol",
                new RolDegistirmeIstegi { Rol = Roller.Kullanici });

            Assert.Equal(HttpStatusCode.BadRequest, gecersiz.StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, olmayan.StatusCode);
        }

        [Fact]
        public async Task Yonetici_etkinlik_ekler_ve_siler()
        {
            var yonetici = _api.Istemci(await _api.YoneticiTokeniAsync());
            var istek = new EtkinlikIstegi
            {
                Baslik = "Test Söyleşisi",
                Aciklama = "Test için eklenen etkinlik.",
                ToplulukAdi = "Test Topluluğu",
                Tarih = "2027-01-20",
                Saat = "14:00",
                Konum = "Amfi 1"
            };

            var ekle = await yonetici.PostAsJsonAsync("/api/yonetim/etkinlikler", istek);
            var etkinlik = await ekle.Content.ReadFromJsonAsync<EtkinlikBilgisi>();
            var sil = await yonetici.DeleteAsync($"/api/yonetim/etkinlikler/{etkinlik!.Id}");

            Assert.Equal(HttpStatusCode.Created, ekle.StatusCode);
            Assert.Equal("14:00", etkinlik.Saat);
            Assert.Equal(HttpStatusCode.NoContent, sil.StatusCode);
        }
    }
}
