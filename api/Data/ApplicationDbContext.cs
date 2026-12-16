using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;
using api.Models;

namespace api.Data
{
    public class ApplicationDbContext : IdentityDbContext<Kullanici, IdentityRole<int>, int>
    {
        public ApplicationDbContext(DbContextOptions<ApplicationDbContext> options) : base(options)
        {
        }

        public DbSet<Akademisyen> Akademisyenler { get; set; }
        public DbSet<Derslik> Derslikler { get; set; }
        public DbSet<Ders> Dersler { get; set; }
        public DbSet<KutuphaneMasasi> KutuphaneMasalari { get; set; }
        public DbSet<KutuphaneRezervasyonu> KutuphaneRezervasyonlari { get; set; }
        public DbSet<Etkinlik> Etkinlikler { get; set; }
        public DbSet<KayipEsya> KayipEsyalar { get; set; }
        public DbSet<Duyuru> Duyurular { get; set; }
        public DbSet<Mekan> Mekanlar { get; set; }
        public DbSet<KullaniciDersi> KullaniciDersleri { get; set; }
        public DbSet<Sinav> Sinavlar { get; set; }
        public DbSet<YemekMenusu> YemekMenuleri { get; set; }
        public DbSet<KantinUrunu> KantinUrunleri { get; set; }
        public DbSet<RingHatti> RingHatlari { get; set; }
        public DbSet<RingHattiDuragi> RingHattiDuraklari { get; set; }
        public DbSet<RingSeferi> RingSeferleri { get; set; }

        protected override void OnModelCreating(ModelBuilder modelBuilder)
        {
            base.OnModelCreating(modelBuilder);

            modelBuilder.Entity<Kullanici>().ToTable("Kullanicilar");
            modelBuilder.Entity<IdentityRole<int>>().ToTable("Roller");
            modelBuilder.Entity<IdentityUserRole<int>>().ToTable("KullaniciRolleri");

            modelBuilder.Entity<Kullanici>()
                .HasIndex(k => k.OgrenciNo)
                .IsUnique();

            modelBuilder.Entity<Derslik>()
                .HasIndex(d => d.Ad)
                .IsUnique();

            modelBuilder.Entity<KutuphaneMasasi>()
                .HasIndex(m => m.MasaNo)
                .IsUnique();

            modelBuilder.Entity<Ders>()
                .HasOne(d => d.Derslik)
                .WithMany(d => d.Dersler)
                .HasForeignKey(d => d.DerslikId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<Ders>()
                .HasOne(d => d.Akademisyen)
                .WithMany(a => a.Dersler)
                .HasForeignKey(d => d.AkademisyenId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<Ders>()
                .HasIndex(d => d.Kod);

            modelBuilder.Entity<Mekan>()
                .Property(m => m.Tur)
                .HasConversion<string>()
                .HasMaxLength(20);

            modelBuilder.Entity<Mekan>()
                .Property(m => m.Geometri)
                .HasColumnType("jsonb");

            modelBuilder.Entity<Derslik>()
                .HasOne(d => d.Mekan)
                .WithMany(m => m.Derslikler)
                .HasForeignKey(d => d.MekanId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<KullaniciDersi>()
                .HasOne(kd => kd.Kullanici)
                .WithMany(k => k.Dersleri)
                .HasForeignKey(kd => kd.KullaniciId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<KullaniciDersi>()
                .HasIndex(kd => new { kd.KullaniciId, kd.DersKodu })
                .IsUnique();

            modelBuilder.Entity<Sinav>()
                .Property(s => s.Tur)
                .HasConversion<string>()
                .HasMaxLength(20);

            modelBuilder.Entity<Sinav>()
                .HasOne(s => s.Derslik)
                .WithMany()
                .HasForeignKey(s => s.DerslikId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<KutuphaneRezervasyonu>()
                .HasOne(r => r.Masa)
                .WithMany(m => m.Rezervasyonlar)
                .HasForeignKey(r => r.MasaId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<KutuphaneRezervasyonu>()
                .HasOne(r => r.Kullanici)
                .WithMany(k => k.KutuphaneRezervasyonlari)
                .HasForeignKey(r => r.KullaniciId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<KutuphaneRezervasyonu>()
                .HasIndex(r => new { r.MasaId, r.Baslangic });

            modelBuilder.Entity<KutuphaneRezervasyonu>()
                .HasIndex(r => new { r.KullaniciId, r.Baslangic });

            modelBuilder.Entity<KayipEsya>()
                .HasOne(e => e.BildirenKullanici)
                .WithMany(k => k.BildirilenEsyalar)
                .HasForeignKey(e => e.BildirenKullaniciId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<Duyuru>()
                .HasOne(d => d.Yazar)
                .WithMany(k => k.Duyurular)
                .HasForeignKey(d => d.YazarId)
                .OnDelete(DeleteBehavior.SetNull);

            // Etkinliğin yapıldığı bina silinirse etkinlik kalsın, sadece harita bağlantısı kalksın.
            modelBuilder.Entity<Etkinlik>()
                .HasOne(e => e.Mekan)
                .WithMany()
                .HasForeignKey(e => e.MekanId)
                .OnDelete(DeleteBehavior.SetNull);

            modelBuilder.Entity<Etkinlik>()
                .HasIndex(e => e.Tarih);

            modelBuilder.Entity<YemekMenusu>()
                .HasIndex(m => new { m.Tarih, m.Ogun })
                .IsUnique();

            modelBuilder.Entity<YemekMenusu>()
                .Property(m => m.Ogun)
                .HasConversion<string>()
                .HasMaxLength(10)
                .HasDefaultValue(OgunTuru.Ogle);

            modelBuilder.Entity<KantinUrunu>()
                .HasOne(u => u.Mekan)
                .WithMany(m => m.Urunler)
                .HasForeignKey(u => u.MekanId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<KantinUrunu>()
                .Property(u => u.Kategori)
                .HasConversion<string>()
                .HasMaxLength(30);

            modelBuilder.Entity<KantinUrunu>()
                .Property(u => u.Fiyat)
                .HasPrecision(8, 2);

            modelBuilder.Entity<RingHatti>()
                .HasIndex(h => h.Ad)
                .IsUnique();

            // Bir durak aynı hatta bir kez yer alır; sıra numarası da hat içinde tekrar etmez.
            modelBuilder.Entity<RingHattiDuragi>()
                .HasIndex(d => new { d.RingHattiId, d.MekanId })
                .IsUnique();

            modelBuilder.Entity<RingHattiDuragi>()
                .HasIndex(d => new { d.RingHattiId, d.Sira })
                .IsUnique();

            modelBuilder.Entity<RingHattiDuragi>()
                .HasOne(d => d.RingHatti)
                .WithMany(h => h.Duraklar)
                .HasForeignKey(d => d.RingHattiId)
                .OnDelete(DeleteBehavior.Cascade);

            // Hatta kullanılan bir durak mekanı silinemesin.
            modelBuilder.Entity<RingHattiDuragi>()
                .HasOne(d => d.Mekan)
                .WithMany()
                .HasForeignKey(d => d.MekanId)
                .OnDelete(DeleteBehavior.Restrict);

            modelBuilder.Entity<RingSeferi>()
                .HasOne(s => s.RingHatti)
                .WithMany(h => h.Seferler)
                .HasForeignKey(s => s.RingHattiId)
                .OnDelete(DeleteBehavior.Cascade);

            modelBuilder.Entity<RingSeferi>()
                .Property(s => s.GunTuru)
                .HasConversion<string>()
                .HasMaxLength(10);

            modelBuilder.Entity<RingSeferi>()
                .HasIndex(s => new { s.RingHattiId, s.GunTuru, s.KalkisSaati })
                .IsUnique();
        }
    }
}
