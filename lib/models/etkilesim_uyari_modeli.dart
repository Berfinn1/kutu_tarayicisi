// ============================================================================
// Dosya: lib/models/etkilesim_uyari_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Etkileşim ve Çakışma Motoru'nun ürettiği uyarıları (etken madde
// etkileşimi, aç/tok saat çakışması veya SKT riski) standart biçimde taşır.
// Neden böyle yaptık?: Uyarıların önem seviyesine (yüksek/orta/bilgi) göre
// arayüzde kırmızı veya turuncu kartlarla net şekilde ayrıştırılmasını sağlar.
// ============================================================================

/// Uyarının kritik düzeyini belirleyen numaralandırma.
enum UyariSeviyesi {
  /// Kırmızı uyarı: Doktor/eczacı danışmadan birlikte kullanılmamalı (örn. kan sulandırıcı + NSAİİ).
  yuksek,

  /// Turuncu uyarı: Saat aralığı veya aç/tok düzeni gözden geçirilmeli.
  orta,

  /// Mavi bilgi notu: Hatırlatma veya genel önlem.
  bilgi,
}

/// İlaç ekleme/düzenleme veya kontrol sırasında üretilen tek bir uyarı kaydı.
class EtkilesimUyariModeli {
  /// Uyarının kısa ve dikkat çekici başlığı.
  final String baslik;

  /// Hastanın anlayacağı sade Türkçe açıklama ve öneri.
  final String aciklama;

  /// Uyarının ciddiyet seviyesi (yuksek / orta / bilgi).
  final UyariSeviyesi seviye;

  /// Hangi kategoriye girdiği: "İlaç Etkileşimi", "Aç/Tok Çakışması" veya "SKT Uyarısı".
  final String kategori;

  /// Çakışmanın yaşandığı mevcut ilacın adı (varsa).
  final String? ilgiliIlacAdi;

  const EtkilesimUyariModeli({
    required this.baslik,
    required this.aciklama,
    required this.seviye,
    required this.kategori,
    this.ilgiliIlacAdi,
  });
}
