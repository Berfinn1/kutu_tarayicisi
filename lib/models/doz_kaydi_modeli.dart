// ============================================================================
// Dosya: lib/models/doz_kaydi_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Bir ilacın belirli bir gün ve saatteki doz durumunu ("icildi",
// "ertelendi", "bekliyor") kalıcı olarak saklayan veri modelidir.
// Neden böyle yaptık?: İlaç tablosundan ayrı bir doz geçmişi tablosu tutmak,
// hem günlük takip yüzdesini hesaplamayı hem de doktor raporunda geçmiş uyumu
// göstermeyi kolaylaştırır.
// ============================================================================

/// Günlük ilaç dozunun alınıp alınmadığını tutan kayıt sınıfı.
class DozKaydiModeli {
  /// SQLite benzersiz kayıt kimliği.
  final int? id;

  /// Hangi ilaca ait olduğunu gösteren yabancı anahtar (ilaclar.id).
  final int ilacId;

  /// Dozun ait olduğu gün ("YYYY-AA-GG" biçiminde, ör: "2026-12-24").
  final String tarih;

  /// İlacın planlanan saati ("SS:DD" biçiminde, ör: "08:00").
  final String planlananSaat;

  /// Dozun güncel durumu: "icildi", "ertelendi" veya "bekliyor".
  final String durum;

  /// Kullanıcının "İçildi" veya "Ertele" butonuna bastığı tam zaman damgası.
  final DateTime islemZamani;

  DozKaydiModeli({
    this.id,
    required this.ilacId,
    required this.tarih,
    required this.planlananSaat,
    required this.durum,
    DateTime? islemZamani,
  }) : islemZamani = islemZamani ?? DateTime.now();

  /// SQLite tablosuna kaydetmek için Map formatına çevirir.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ilac_id': ilacId,
      'tarih': tarih,
      'planlanan_saat': planlananSaat,
      'durum': durum,
      'islem_zamani': islemZamani.toIso8601String(),
    };
  }

  /// SQLite satırından DozKaydiModeli nesnesi oluşturur.
  factory DozKaydiModeli.fromMap(Map<String, dynamic> map) {
    return DozKaydiModeli(
      id: map['id'] as int?,
      ilacId: map['ilac_id'] as int,
      tarih: map['tarih'] as String? ?? '',
      planlananSaat: map['planlanan_saat'] as String? ?? '',
      durum: map['durum'] as String? ?? 'bekliyor',
      islemZamani: map['islem_zamani'] != null
          ? (DateTime.tryParse(map['islem_zamani'] as String) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}
