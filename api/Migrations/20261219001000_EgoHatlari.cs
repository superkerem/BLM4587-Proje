using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace api.Migrations
{
    public partial class EgoHatlari : Migration
    {
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.Sql("""
                DELETE FROM "RingSeferleri"
                WHERE "RingHattiId" IN (
                    SELECT "Id" FROM "RingHatlari"
                    WHERE "Ad" IN ('Ring 1 - Kampüs İçi', 'Ring 2 - Teknokent'));
                """);

            migrationBuilder.Sql("""
                DELETE FROM "RingHattiDuraklari"
                WHERE "RingHattiId" IN (
                    SELECT "Id" FROM "RingHatlari"
                    WHERE "Ad" IN ('Ring 1 - Kampüs İçi', 'Ring 2 - Teknokent'));
                """);

            migrationBuilder.Sql("""
                DELETE FROM "RingHatlari"
                WHERE "Ad" IN ('Ring 1 - Kampüs İçi', 'Ring 2 - Teknokent');
                """);

            migrationBuilder.Sql("""
                DELETE FROM "Mekanlar" m
                WHERE m."Tur" = 'RingDuragi'
                  AND m."Ad" IN (
                      'Yurtlar Ring Durağı',
                      'Yemekhane Ring Durağı',
                      'Bilgisayar Mühendisliği Ring Durağı',
                      'Mühendislik Dekanlığı Ring Durağı',
                      'Spor Bilimleri Ring Durağı',
                      'Teknokent Ring Durağı')
                  AND NOT EXISTS (SELECT 1 FROM "RingHattiDuraklari" d WHERE d."MekanId" = m."Id")
                  AND NOT EXISTS (SELECT 1 FROM "Derslikler" x WHERE x."MekanId" = m."Id")
                  AND NOT EXISTS (SELECT 1 FROM "Etkinlikler" x WHERE x."MekanId" = m."Id")
                  AND NOT EXISTS (SELECT 1 FROM "KantinUrunleri" x WHERE x."MekanId" = m."Id");
                """);
        }

        protected override void Down(MigrationBuilder migrationBuilder)
        {
        }
    }
}
