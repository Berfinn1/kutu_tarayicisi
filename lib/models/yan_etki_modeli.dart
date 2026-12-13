// ============================================================================
// Dosya: lib/models/yan_etki_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kullanıcının ilaç aldıktan sonra yaşadığı yan etkileri (ör: baş dönmesi,
// mide yanması) şiddet derecesiyle birlikte kaydetmesini sağlayan veri modelidir.
// Neden böyle yaptık?: Doktor muayenesinde hangi ilacın ne zaman ve ne şiddette
// yan etki yaptığını unutmamak için yapılandırılmış bir günlük tutuyoruz.
// ============================================================================

/// Bir yan etki günlüğü kaydını temsil eden sınıf.
class YanEtkiModeli {
  /// SQLite benzersiz kayıt kimliği.
  final int? id;

  /// İlişkili ilacın veritabanı ID'si (ilaç silinse bile kayıt adı korunur).
  final int? ilacId;

  /// Yan etkinin ilişkili olduğu ilacın adı.
  final String ilacAdi;

  /// Yaşanan belirtinin kısa başlığı (ör: "Mide bulantısı", "Uyku hali").
  final String belirti;

  /// Belirtinin 1 (Çok Hafif) ile 5 (Çok Şiddetli) arasındaki şiddet derecesi.
  final int siddet;

  /// Kullanıcının eklediği detaylı gözlem notu.
  final String aciklama;

  /// Yan etkinin kaydedildiği tarih ve saat.
  final DateTime tarih;

  YanEtkiModeli({
    this.id,
    this.ilacId,
    required this.ilacAdi,
    required this.belirti,
    required this.siddet,
    this.aciklama = '',
    DateTime? tarih,
  }) : tarih = tarih ?? DateTime.now();

  /// Sayısal şiddet derecesini kullanıcı dostu Türkçe etikete dönüştürür.
  String get siddetEtiketi {
    switch (siddet) {
      case 1:
        return 'Çok Hafif';
      case 2:
        return 'Hafif';
      case 3:
        return 'Orta';
      case 4:
        return 'Şiddetli';
      case 5:
        return 'Çok Şiddetli';
      default:
        return 'Orta';
    }
  }

  /// SQLite'a kaydetmek için Map dönüşümü.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ilac_id': ilacId,
      'ilac_adi': ilacAdi,
      'belirti': belirti,
      'siddet': siddet,
      'aciklama': aciklama,
      'tarih': tarih.toIso8601String(),
    };
  }

  /// SQLite satırından YanEtkiModeli nesnesi oluşturur.
  factory YanEtkiModeli.fromMap(Map<String, dynamic> map) {
    return YanEtkiModeli(
      id: map['id'] as int?,
      ilacId: map['ilac_id'] as int?,
      ilacAdi: map['ilac_adi'] as String? ?? 'Genel',
      belirti: map['belirti'] as String? ?? '',
      siddet: map['siddet'] as int? ?? 3,
      aciklama: map['aciklama'] as String? ?? '',
      tarih: map['tarih'] != null
          ? (DateTime.tryParse(map['tarih'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  /// Güncelleme işlemlerinde mevcut kaydın kopyasını oluşturur.
  YanEtkiModeli copyWith({
    int? id,
    int? ilacId,
    String? ilacAdi,
    String? belirti,
    int? siddet,
    String? aciklama,
    DateTime? tarih,
  }) {
    return YanEtkiModeli(
      id: id ?? this.id,
      ilacId: ilacId ?? this.ilacId,
      ilacAdi: ilacAdi ?? this.ilacAdi,
      belirti: belirti ?? this.belirti,
      siddet: siddet ?? this.siddet,
      aciklama: aciklama ?? this.aciklama,
      tarih: tarih ?? this.tarih,
    );
  }
}
