import '../core/turkiye_saati.dart';

const gunAdlari = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

class YonetimDersi {
  const YonetimDersi({
    required this.id,
    required this.kod,
    required this.dersAdi,
    required this.labMi,
    required this.grup,
    required this.gun,
    required this.baslangic,
    required this.bitis,
    this.derslikId,
    this.derslikAdi,
    this.mekanAdi,
    this.akademisyenId,
    this.akademisyenAdi,
  });

  final int id;
  final String kod;
  final String dersAdi;
  final bool labMi;
  final String grup;
  final int gun;
  final int baslangic;
  final int bitis;
  final int? derslikId;
  final String? derslikAdi;
  final String? mekanAdi;
  final int? akademisyenId;
  final String? akademisyenAdi;

  String get gunAdi => gun >= 1 && gun <= 7 ? gunAdlari[gun - 1] : '';

  String get saatAraligi => '${TurkiyeSaati.saatMetni(baslangic)}-${TurkiyeSaati.saatMetni(bitis)}';

  String get yerMetni {
    final derslik = derslikAdi;
    if (derslik == null) return 'Derslik yok';
    final mekan = mekanAdi;
    return mekan == null || mekan.isEmpty ? derslik : '$derslik · $mekan';
  }

  factory YonetimDersi.fromJson(Map<String, dynamic> json) => YonetimDersi(
        id: json['id'] as int,
        kod: json['kod'] as String? ?? '',
        dersAdi: json['dersAdi'] as String? ?? '',
        labMi: json['labMi'] as bool? ?? false,
        grup: json['grup'] as String? ?? '',
        gun: json['gun'] as int? ?? 1,
        baslangic: TurkiyeSaati.dakikayaCevir(json['baslangic'] as String),
        bitis: TurkiyeSaati.dakikayaCevir(json['bitis'] as String),
        derslikId: json['derslikId'] as int?,
        derslikAdi: json['derslikAdi'] as String?,
        mekanAdi: json['mekanAdi'] as String?,
        akademisyenId: json['akademisyenId'] as int?,
        akademisyenAdi: json['akademisyenAdi'] as String?,
      );
}

class DerslikSecenegi {
  const DerslikSecenegi({required this.id, required this.ad, this.mekanAdi});

  final int id;
  final String ad;
  final String? mekanAdi;

  String get etiket {
    final mekan = mekanAdi;
    return mekan == null || mekan.isEmpty ? ad : '$ad · $mekan';
  }

  factory DerslikSecenegi.fromJson(Map<String, dynamic> json) => DerslikSecenegi(
        id: json['id'] as int,
        ad: json['ad'] as String? ?? '',
        mekanAdi: json['mekanAdi'] as String?,
      );
}

class AkademisyenSecenegi {
  const AkademisyenSecenegi({required this.id, required this.adSoyad});

  final int id;
  final String adSoyad;

  factory AkademisyenSecenegi.fromJson(Map<String, dynamic> json) =>
      AkademisyenSecenegi(id: json['id'] as int, adSoyad: json['adSoyad'] as String? ?? '');
}

class DersSecenekleri {
  const DersSecenekleri({required this.derslikler, required this.akademisyenler, required this.gruplar});

  final List<DerslikSecenegi> derslikler;
  final List<AkademisyenSecenegi> akademisyenler;
  final List<String> gruplar;

  factory DersSecenekleri.fromJson(Map<String, dynamic> json) => DersSecenekleri(
        derslikler: (json['derslikler'] as List<dynamic>? ?? [])
            .map((e) => DerslikSecenegi.fromJson(e as Map<String, dynamic>))
            .toList(),
        akademisyenler: (json['akademisyenler'] as List<dynamic>? ?? [])
            .map((e) => AkademisyenSecenegi.fromJson(e as Map<String, dynamic>))
            .toList(),
        gruplar: (json['gruplar'] as List<dynamic>? ?? []).cast<String>(),
      );
}

class YonetimMasasi {
  const YonetimMasasi({
    required this.id,
    required this.masaNo,
    required this.kat,
    required this.kapasite,
    required this.prizVarMi,
    required this.aktifMi,
  });

  final int id;
  final String masaNo;
  final int kat;
  final int kapasite;
  final bool prizVarMi;
  final bool aktifMi;

  factory YonetimMasasi.fromJson(Map<String, dynamic> json) => YonetimMasasi(
        id: json['id'] as int,
        masaNo: json['masaNo'] as String? ?? '',
        kat: json['kat'] as int? ?? 0,
        kapasite: json['kapasite'] as int? ?? 1,
        prizVarMi: json['prizVarMi'] as bool? ?? false,
        aktifMi: json['aktifMi'] as bool? ?? true,
      );
}

String katAdi(int kat) => switch (kat) {
      0 => 'Zemin Kat',
      < 0 => 'Bodrum ${-kat}. Kat',
      _ => '$kat. Kat',
    };

class MasaIslemSonucu {
  const MasaIslemSonucu({required this.masa, required this.ileriRezervasyonSayisi});

  final YonetimMasasi masa;
  final int ileriRezervasyonSayisi;

  factory MasaIslemSonucu.fromJson(Map<String, dynamic> json) => MasaIslemSonucu(
        masa: YonetimMasasi.fromJson(json['masa'] as Map<String, dynamic>),
        ileriRezervasyonSayisi: json['ileriRezervasyonSayisi'] as int? ?? 0,
      );
}
