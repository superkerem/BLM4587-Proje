using System;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql.EntityFrameworkCore.PostgreSQL.Metadata;

#nullable disable

namespace api.Migrations
{
    /// <inheritdoc />
    public partial class RingSeferleri : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "RingHatlari",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    Ad = table.Column<string>(type: "character varying(60)", maxLength: 60, nullable: false),
                    Renk = table.Column<string>(type: "text", nullable: false),
                    Aciklama = table.Column<string>(type: "character varying(300)", maxLength: 300, nullable: true),
                    AktifMi = table.Column<bool>(type: "boolean", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RingHatlari", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "RingHattiDuraklari",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    RingHattiId = table.Column<int>(type: "integer", nullable: false),
                    MekanId = table.Column<int>(type: "integer", nullable: false),
                    Sira = table.Column<int>(type: "integer", nullable: false),
                    DakikaFarki = table.Column<int>(type: "integer", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RingHattiDuraklari", x => x.Id);
                    table.ForeignKey(
                        name: "FK_RingHattiDuraklari_Mekanlar_MekanId",
                        column: x => x.MekanId,
                        principalTable: "Mekanlar",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_RingHattiDuraklari_RingHatlari_RingHattiId",
                        column: x => x.RingHattiId,
                        principalTable: "RingHatlari",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateTable(
                name: "RingSeferleri",
                columns: table => new
                {
                    Id = table.Column<int>(type: "integer", nullable: false)
                        .Annotation("Npgsql:ValueGenerationStrategy", NpgsqlValueGenerationStrategy.IdentityByDefaultColumn),
                    RingHattiId = table.Column<int>(type: "integer", nullable: false),
                    KalkisSaati = table.Column<TimeOnly>(type: "time without time zone", nullable: false),
                    GunTuru = table.Column<string>(type: "character varying(10)", maxLength: 10, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_RingSeferleri", x => x.Id);
                    table.ForeignKey(
                        name: "FK_RingSeferleri_RingHatlari_RingHattiId",
                        column: x => x.RingHattiId,
                        principalTable: "RingHatlari",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.CreateIndex(
                name: "IX_RingHatlari_Ad",
                table: "RingHatlari",
                column: "Ad",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RingHattiDuraklari_MekanId",
                table: "RingHattiDuraklari",
                column: "MekanId");

            migrationBuilder.CreateIndex(
                name: "IX_RingHattiDuraklari_RingHattiId_MekanId",
                table: "RingHattiDuraklari",
                columns: new[] { "RingHattiId", "MekanId" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RingHattiDuraklari_RingHattiId_Sira",
                table: "RingHattiDuraklari",
                columns: new[] { "RingHattiId", "Sira" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_RingSeferleri_RingHattiId_GunTuru_KalkisSaati",
                table: "RingSeferleri",
                columns: new[] { "RingHattiId", "GunTuru", "KalkisSaati" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "RingHattiDuraklari");

            migrationBuilder.DropTable(
                name: "RingSeferleri");

            migrationBuilder.DropTable(
                name: "RingHatlari");
        }
    }
}
