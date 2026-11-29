using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace api.Migrations
{
    /// <inheritdoc />
    public partial class YemekMenusuOgunVeKalori : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_YemekMenuleri_Tarih",
                table: "YemekMenuleri");

            migrationBuilder.AddColumn<int>(
                name: "AnaYemekKalori",
                table: "YemekMenuleri",
                type: "integer",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "CorbaKalori",
                table: "YemekMenuleri",
                type: "integer",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Ogun",
                table: "YemekMenuleri",
                type: "character varying(10)",
                maxLength: 10,
                nullable: false,
                defaultValue: "Ogle");

            migrationBuilder.AddColumn<int>(
                name: "TatliKalori",
                table: "YemekMenuleri",
                type: "integer",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "YanYemekKalori",
                table: "YemekMenuleri",
                type: "integer",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_YemekMenuleri_Tarih_Ogun",
                table: "YemekMenuleri",
                columns: new[] { "Tarih", "Ogun" },
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_YemekMenuleri_Tarih_Ogun",
                table: "YemekMenuleri");

            migrationBuilder.DropColumn(
                name: "AnaYemekKalori",
                table: "YemekMenuleri");

            migrationBuilder.DropColumn(
                name: "CorbaKalori",
                table: "YemekMenuleri");

            migrationBuilder.DropColumn(
                name: "Ogun",
                table: "YemekMenuleri");

            migrationBuilder.DropColumn(
                name: "TatliKalori",
                table: "YemekMenuleri");

            migrationBuilder.DropColumn(
                name: "YanYemekKalori",
                table: "YemekMenuleri");

            migrationBuilder.CreateIndex(
                name: "IX_YemekMenuleri_Tarih",
                table: "YemekMenuleri",
                column: "Tarih",
                unique: true);
        }
    }
}
