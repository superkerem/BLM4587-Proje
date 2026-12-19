namespace api.Dtos
{
    public record RingDuragiBilgisi(
        int Id,
        int Sira,
        string Ad,
        int? DurakNo,
        double Enlem,
        double Boylam,
        int DakikaFarki,
        bool Kampus);

    public record RingKalkislari(List<string> HaftaIci, List<string> Cumartesi, List<string> Pazar);

    public record RingHattiBilgisi(
        int Id,
        string Ad,
        string Kod,
        string Yon,
        string Renk,
        string? Aciklama,
        int? Km,
        int? Dakika,
        List<RingDuragiBilgisi> Duraklar,
        RingKalkislari Kalkislar);

    public record RingSeferiBilgisi(int Id, string Kalkis, List<string> Varislar);

    public record RingSeferleriYaniti(
        int HatId,
        string Kod,
        string Yon,
        string Gun,
        string GunAdi,
        List<RingDuragiBilgisi> Duraklar,
        List<RingSeferiBilgisi> Seferler);

    public record DuraktanGecenHat(
        int HatId,
        string Kod,
        string Yon,
        string Renk,
        int Sira,
        string? SiradakiSaat,
        int? KalanDakika);

    public record DurakSiradakiYaniti(
        int DurakId,
        string Ad,
        int? DurakNo,
        bool Kampus,
        string Gun,
        string Simdi,
        List<DuraktanGecenHat> Hatlar);
}
