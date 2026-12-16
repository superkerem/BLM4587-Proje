using System.Net;
using System.Net.Http.Json;
using api.Dtos;

namespace api.Tests
{
    [Collection("Api")]
    public class KayipEsyaTestleri
    {
        private readonly ApiFabrikasi _api;

        public KayipEsyaTestleri(ApiFabrikasi api)
        {
            _api = api;
        }

        private static KayipEsyaIstegi OrnekIlan(string baslik = "Siyah cüzdan") => new()
        {
            Baslik = baslik,
            Aciklama = "Kütüphane girişinde bulundu.",
            BulunanYer = "Merkez Kütüphane",
            BulunmaTarihi = DateTime.UtcNow.Date
        };

        private async Task<KayipEsyaBilgisi> IlanEkleAsync(string token)
        {
            var yanit = await _api.Istemci(token).PostAsJsonAsync("/api/kayip-esyalar", OrnekIlan());
            Assert.Equal(HttpStatusCode.Created, yanit.StatusCode);
            return (await yanit.Content.ReadFromJsonAsync<KayipEsyaBilgisi>())!;
        }

        [Fact]
        public async Task Ilan_eklenir_ve_bildiren_kisi_tokendan_alinir()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var ilan = await IlanEkleAsync(oturum.Token);
            var getirilen = await _api.Istemci(oturum.Token).GetFromJsonAsync<KayipEsyaBilgisi>($"/api/kayip-esyalar/{ilan.Id}");

            Assert.Equal(oturum.Kullanici.Id, ilan.BildirenId);
            Assert.Equal("Siyah cüzdan", getirilen!.Baslik);
        }

        [Fact]
        public async Task Bos_baslik_400_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var yanit = await _api.Istemci(oturum.Token).PostAsJsonAsync("/api/kayip-esyalar", OrnekIlan(""));

            Assert.Equal(HttpStatusCode.BadRequest, yanit.StatusCode);
            var hata = await yanit.Content.ReadFromJsonAsync<HataYaniti>();
            Assert.True(hata!.Hatalar!.ContainsKey("baslik"));
        }

        [Fact]
        public async Task Ileri_tarihli_ilan_400_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var istek = OrnekIlan();
            istek.BulunmaTarihi = DateTime.UtcNow.AddDays(5);

            var yanit = await _api.Istemci(oturum.Token).PostAsJsonAsync("/api/kayip-esyalar", istek);

            Assert.Equal(HttpStatusCode.BadRequest, yanit.StatusCode);
        }

        [Fact]
        public async Task Sahibi_ilanini_gunceller_ve_siler()
        {
            var oturum = await _api.OgrenciOlusturAsync();
            var ilan = await IlanEkleAsync(oturum.Token);
            var istemci = _api.Istemci(oturum.Token);

            var guncelleme = OrnekIlan("Siyah deri cüzdan");
            guncelleme.TeslimEdildiMi = true;
            var guncelle = await istemci.PutAsJsonAsync($"/api/kayip-esyalar/{ilan.Id}", guncelleme);
            var sil = await istemci.DeleteAsync($"/api/kayip-esyalar/{ilan.Id}");
            var sonra = await istemci.GetAsync($"/api/kayip-esyalar/{ilan.Id}");

            Assert.Equal(HttpStatusCode.OK, guncelle.StatusCode);
            Assert.True((await guncelle.Content.ReadFromJsonAsync<KayipEsyaBilgisi>())!.TeslimEdildiMi);
            Assert.Equal(HttpStatusCode.NoContent, sil.StatusCode);
            Assert.Equal(HttpStatusCode.NotFound, sonra.StatusCode);
        }

        [Fact]
        public async Task Baska_ogrenci_ilani_degistiremez_ve_silemez()
        {
            var sahibi = await _api.OgrenciOlusturAsync();
            var baskasi = await _api.OgrenciOlusturAsync();
            var ilan = await IlanEkleAsync(sahibi.Token);
            var istemci = _api.Istemci(baskasi.Token);

            var guncelle = await istemci.PutAsJsonAsync($"/api/kayip-esyalar/{ilan.Id}", OrnekIlan("Değiştirildi"));
            var sil = await istemci.DeleteAsync($"/api/kayip-esyalar/{ilan.Id}");

            Assert.Equal(HttpStatusCode.Forbidden, guncelle.StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, sil.StatusCode);
        }

        [Fact]
        public async Task Yonetici_baskasinin_ilanini_silebilir()
        {
            var sahibi = await _api.OgrenciOlusturAsync();
            var ilan = await IlanEkleAsync(sahibi.Token);

            var sil = await _api.Istemci(await _api.YoneticiTokeniAsync()).DeleteAsync($"/api/kayip-esyalar/{ilan.Id}");

            Assert.Equal(HttpStatusCode.NoContent, sil.StatusCode);
        }

        [Fact]
        public async Task Olmayan_ilan_404_doner()
        {
            var oturum = await _api.OgrenciOlusturAsync();

            var yanit = await _api.Istemci(oturum.Token).GetAsync("/api/kayip-esyalar/999999");

            Assert.Equal(HttpStatusCode.NotFound, yanit.StatusCode);
        }
    }
}
