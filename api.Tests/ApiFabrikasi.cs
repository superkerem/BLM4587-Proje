using System.Net.Http.Headers;
using System.Net.Http.Json;
using api.Data;
using api.Dtos;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Npgsql;

namespace api.Tests
{
    // Testler gerçek PostgreSQL üzerinde, ayrı bir test veritabanında çalışır.
    // Bağlantı bilgisi API'nin User Secrets'ından okunur, sadece veritabanı adının sonuna "_Test" eklenir.
    // Her test çalıştırmasında test veritabanı silinip migration'larla yeniden kurulur.
    public class ApiFabrikasi : WebApplicationFactory<Program>, IAsyncLifetime
    {
        public const string YoneticiEmail = "yonetici@test.local";
        public const string YoneticiSifre = "TestSifre123";

        private int _sayac;

        public async Task InitializeAsync()
        {
            var ayarlar = new ConfigurationBuilder()
                .AddUserSecrets<ApiFabrikasi>(optional: true)
                .AddEnvironmentVariables()
                .Build();

            var baglanti = ayarlar.GetConnectionString("DefaultConnection")
                ?? throw new InvalidOperationException(
                    "ConnectionStrings:DefaultConnection bulunamadı. README'deki User Secrets adımını uygulayın.");

            var testBaglantisi = new NpgsqlConnectionStringBuilder(baglanti);
            testBaglantisi.Database += "_Test";

            // Ortam değişkenleri User Secrets'tan sonra okunduğu için API bu değerleri kullanır.
            Environment.SetEnvironmentVariable("ConnectionStrings__DefaultConnection", testBaglantisi.ConnectionString);
            Environment.SetEnvironmentVariable("Jwt__Anahtar", "test-icin-en-az-otuz-iki-karakterlik-anahtar");
            Environment.SetEnvironmentVariable("YoneticiHesabi__Email", YoneticiEmail);
            Environment.SetEnvironmentVariable("YoneticiHesabi__Sifre", YoneticiSifre);
            // Testler aynı adresten çok sayıda giriş/kayıt isteği atar; deneme sınırı ayrı testte denenir.
            Environment.SetEnvironmentVariable("GirisSiniri__IzinSayisi", "10000");

            var secenekler = new DbContextOptionsBuilder<ApplicationDbContext>()
                .UseNpgsql(testBaglantisi.ConnectionString)
                .Options;

            await using (var context = new ApplicationDbContext(secenekler))
            {
                await context.Database.EnsureDeletedAsync();
                await context.Database.MigrateAsync();
            }

            // İlk istemci oluşturulurken API ayağa kalkar, rolleri ve kampüs verisini ekler.
            CreateClient().Dispose();
        }

        Task IAsyncLifetime.DisposeAsync() => base.DisposeAsync().AsTask();

        public HttpClient Istemci(string? token = null)
        {
            var istemci = CreateClient();
            if (token != null)
            {
                istemci.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", token);
            }

            return istemci;
        }

        // Her çağrıda yeni bir öğrenci hesabı açar; testler birbirinin verisine karışmaz.
        public async Task<OturumYaniti> OgrenciOlusturAsync()
        {
            var no = Interlocked.Increment(ref _sayac);
            var istek = new KayitIstegi
            {
                Ad = "Test",
                Soyad = "Ogrenci",
                OgrenciNo = $"2026{no:0000}",
                Email = $"ogrenci{no}@test.local",
                Sifre = "sifre1234",
                SifreTekrar = "sifre1234"
            };

            var yanit = await Istemci().PostAsJsonAsync("/api/hesap/kayit", istek);
            yanit.EnsureSuccessStatusCode();
            return (await yanit.Content.ReadFromJsonAsync<OturumYaniti>())!;
        }

        public async Task<string> YoneticiTokeniAsync()
        {
            var yanit = await Istemci().PostAsJsonAsync("/api/hesap/giris",
                new GirisIstegi { KullaniciAdiVeyaEmail = YoneticiEmail, Sifre = YoneticiSifre });
            yanit.EnsureSuccessStatusCode();
            return (await yanit.Content.ReadFromJsonAsync<OturumYaniti>())!.Token;
        }
    }

    [CollectionDefinition("Api")]
    public class ApiKoleksiyonu : ICollectionFixture<ApiFabrikasi>
    {
    }
}
