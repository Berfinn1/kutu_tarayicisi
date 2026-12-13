// ============================================================================
// Dosya: lib/models/ilac_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kullanıcının kayıtlı bir ilacını temsil eden ana veri modelidir.
// Neden böyle yaptık?: Veritabanından (SQLite) gelen satırları ham Map yerine
// tip güvenli Dart nesnelerine çevirmek hata riskini azaltır; ayrıca stok ve
// Son Kullanma Tarihi (SKT) hesaplamalarını tek merkezde (getter olarak) tutar.
// ============================================================================

/// Uygulamadaki her bir ilaç veya takviye kaydını temsil eden sınıf.
class IlacModeli {
  /// SQLite tarafından otomatik atanan benzersiz kayıt kimliği (Primary Key).
  final int? id;

  /// İlacın kutu üzerindeki ticari adı (ör: "Parol", "Coraspin").
  final String ilacAdi;

  /// Etkileşim kontrolü için isteğe bağlı etken madde (ör: "Parasetamol", "Aspirin").
  final String etkenMadde;

  /// İlacın doz gücü (ör: "500 mg", "100 mg", "50 mcg").
  final String dozMiktari;

  /// Kullanım koşulu: "Aç Karnına", "Tok Karnına" veya "Fark Etmez".
  final String kullanimKosulu;

  /// Günlük alınma saatleri listesi (ör: ["08:00", "20:00"]).
  /// SQLite'ta virgülle birleştirilmiş metin olarak saklanır.
  final List<String> kullanimSaatleri;

  /// Kutudaki toplam tablet/kapsül sayısı (ör: 20, 30).
  final int toplamTablet;

  /// Kullanıcının elinde kalan güncel tablet sayısı.
  /// Her "İçildi" işaretinde 1 azaltılır.
  final int kalanTablet;

  /// İlacın Son Kullanma Tarihi (SKT). OCR ile veya elle girilebilir.
  final DateTime? sktTarihi;

  /// Kullanıcının eklediği özel not (ör: "Bol su ile içilecek").
  final String notlar;

  /// İlaç hâlâ aktif olarak kullanılıyor mu? (Pasif ilaçlar günlük takvimde görünmez.)
  final bool aktifMi;

  /// Kaydın oluşturulduğu tarih.
  final DateTime olusturulmaTarihi;

  IlacModeli({
    this.id,
    required this.ilacAdi,
    this.etkenMadde = '',
    required this.dozMiktari,
    required this.kullanimKosulu,
    required this.kullanimSaatleri,
    required this.toplamTablet,
    required this.kalanTablet,
    this.sktTarihi,
    this.notlar = '',
    this.aktifMi = true,
    DateTime? olusturulmaTarihi,
  }) : olusturulmaTarihi = olusturulmaTarihi ?? DateTime.now();

  /// Kalan tablet sayısı 3 veya daha azsa "Eczaneye gitme zamanı" uyarısı tetiklenir.
  bool get kritikStokMu => kalanTablet <= 3;

  /// Stok tamamen bitti mi kontrolü.
  bool get stokBittiMi => kalanTablet <= 0;

  /// Son Kullanma Tarihine kalan gün sayısını hesaplar (negatifse süresi geçmiştir).
  int? get sktKalanGun {
    if (sktTarihi == null) return null;
    final bugun = DateTime.now();
    final bugunSifir = DateTime(bugun.year, bugun.month, bugun.day);
    final hedefSifir =
        DateTime(sktTarihi!.year, sktTarihi!.month, sktTarihi!.day);
    return hedefSifir.difference(bugunSifir).inDays;
  }

  /// İlacın son kullanma tarihi geçmiş mi?
  bool get sktGecmisMi {
    final kalan = sktKalanGun;
    return kalan != null && kalan < 0;
  }

  /// İlacın son kullanma tarihine 30 gün veya daha az kaldıysa yaklaşan uyarı verir.
  bool get sktYaklasiyorMu {
    final kalan = sktKalanGun;
    return kalan != null && kalan >= 0 && kalan <= 30;
  }

  /// Günlük doz sayısına göre kalan hapların tahmini kaç gün yeteceğini hesaplar.
  int get tahminiKalanGun {
    if (kalanTablet <= 0) return 0;
    final gunlukDoz = kullanimSaatleri.isEmpty ? 1 : kullanimSaatleri.length;
    return (kalanTablet / gunlukDoz).ceil();
  }

  /// Nesneyi SQLite veritabanına yazmak için Map (anahtar-değer) yapısına çevirir.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ilac_adi': ilacAdi,
      'etken_madde': etkenMadde,
      'doz_miktari': dozMiktari,
      'kullanim_kosulu': kullanimKosulu,
      // Saat listesi SQLite'ta metin olarak saklanır: "08:00,20:00"
      'kullanim_saatleri': kullanimSaatleri.join(','),
      'toplam_tablet': toplamTablet,
      'kalan_tablet': kalanTablet,
      // Tarihler standart ISO-8601 metni olarak kaydedilir (sıralama ve okuma kolaylığı için)
      'skt_tarihi': sktTarihi?.toIso8601String(),
      'notlar': notlar,
      // SQLite boolean desteklemediği için 1 (true) veya 0 (false) saklanır
      'aktif_mi': aktifMi ? 1 : 0,
      'olusturulma_tarihi': olusturulmaTarihi.toIso8601String(),
    };
  }

  /// SQLite'tan okunan bir satırı (Map) tekrar IlacModeli nesnesine dönüştürür.
  factory IlacModeli.fromMap(Map<String, dynamic> map) {
    final saatMetni = (map['kullanim_saatleri'] as String? ?? '').trim();
    final saatListesi = saatMetni.isEmpty
        ? <String>[]
        : saatMetni
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    return IlacModeli(
      id: map['id'] as int?,
      ilacAdi: map['ilac_adi'] as String? ?? '',
      etkenMadde: map['etken_madde'] as String? ?? '',
      dozMiktari: map['doz_miktari'] as String? ?? '',
      kullanimKosulu: map['kullanim_kosulu'] as String? ?? 'Tok Karnına',
      kullanimSaatleri: saatListesi,
      toplamTablet: map['toplam_tablet'] as int? ?? 20,
      kalanTablet: map['kalan_tablet'] as int? ?? 20,
      sktTarihi: map['skt_tarihi'] != null
          ? DateTime.tryParse(map['skt_tarihi'] as String)
          : null,
      notlar: map['notlar'] as String? ?? '',
      aktifMi: (map['aktif_mi'] as int? ?? 1) == 1,
      olusturulmaTarihi: map['olusturulma_tarihi'] != null
          ? (DateTime.tryParse(map['olusturulma_tarihi'] as String) ??
              DateTime.now())
          : DateTime.now(),
    );
  }

  /// Var olan bir ilaç nesnesinin yalnızca belirli alanlarını değiştirip kopyasını üretir.
  /// (Örn: Sadece kalanTablet alanını 1 azaltırken kullanılır.)
  IlacModeli copyWith({
    int? id,
    String? ilacAdi,
    String? etkenMadde,
    String? dozMiktari,
    String? kullanimKosulu,
    List<String>? kullanimSaatleri,
    int? toplamTablet,
    int? kalanTablet,
    DateTime? sktTarihi,
    bool sktTemizle = false,
    String? notlar,
    bool? aktifMi,
    DateTime? olusturulmaTarihi,
  }) {
    return IlacModeli(
      id: id ?? this.id,
      ilacAdi: ilacAdi ?? this.ilacAdi,
      etkenMadde: etkenMadde ?? this.etkenMadde,
      dozMiktari: dozMiktari ?? this.dozMiktari,
      kullanimKosulu: kullanimKosulu ?? this.kullanimKosulu,
      kullanimSaatleri: kullanimSaatleri ?? this.kullanimSaatleri,
      toplamTablet: toplamTablet ?? this.toplamTablet,
      kalanTablet: kalanTablet ?? this.kalanTablet,
      sktTarihi: sktTemizle ? null : (sktTarihi ?? this.sktTarihi),
      notlar: notlar ?? this.notlar,
      aktifMi: aktifMi ?? this.aktifMi,
      olusturulmaTarihi: olusturulmaTarihi ?? this.olusturulmaTarihi,
    );
  }
}
