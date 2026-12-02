// API'deki EtkinlikBilgisi'nin karşılığı. Tarih ve saat Türkiye saatiyle gelir.
class Etkinlik {
  final int id;
  final String baslik;
  final String aciklama;
  final String toplulukAdi;
  final DateTime tarih;
  final String saat;
  final String konum;
  final int? mekanId;
  final String? mekanAdi;
  final bool gectiMi;

  const Etkinlik({
    required this.id,
    required this.baslik,
    required this.aciklama,
    required this.toplulukAdi,
    required this.tarih,
    required this.saat,
    required this.konum,
    required this.mekanId,
    required this.mekanAdi,
    required this.gectiMi,
  });

  // Haritada gösterilebilmesi için bir binaya bağlı olmalı.
  bool get haritadaVarMi => mekanId != null;

  factory Etkinlik.fromJson(Map<String, dynamic> json) {
    final gun = DateTime.parse(json['gun'] as String);
    final saat = json['saat'] as String? ?? '00:00';
    final parcalar = saat.split(':');

    return Etkinlik(
      id: json['id'] as int,
      baslik: json['baslik'] as String? ?? '',
      aciklama: json['aciklama'] as String? ?? '',
      toplulukAdi: json['toplulukAdi'] as String? ?? '',
      tarih: DateTime(gun.year, gun.month, gun.day, int.parse(parcalar[0]), int.parse(parcalar[1])),
      saat: saat,
      konum: json['konum'] as String? ?? '',
      mekanId: json['mekanId'] as int?,
      mekanAdi: json['mekanAdi'] as String?,
      gectiMi: json['gectiMi'] as bool? ?? false,
    );
  }
}

String etkinlikTarihMetni(DateTime tarih) =>
    '${tarih.year}-${tarih.month.toString().padLeft(2, '0')}-${tarih.day.toString().padLeft(2, '0')}';
