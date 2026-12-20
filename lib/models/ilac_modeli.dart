// ============================================================================
// Dosya: lib/models/ilac_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kullanıcının kayıtlı bir ilacını temsil eden ana veri modelidir.
// ============================================================================

/// Uygulamadaki her bir ilaç veya takviye kaydını temsil eden sınıf.
class IlacModeli {
  final int? id;
  final String ilacAdi;
  final String etkenMadde;
  final String dozMiktari;
  final String kullanimKosulu;
  final List<String> kullanimSaatleri;

  /// Haftanın hangi günlerinde kullanılacağı (1=Pazartesi ... 7=Pazar).
  /// Boş veya [1,2,3,4,5,6,7] ise her gün kullanılır.
  final List<int> kullanimGunleri;

  final int toplamTablet;
  final int kalanTablet;
  final DateTime? sktTarihi;
  final String notlar;
  final bool aktifMi;
  final DateTime olusturulmaTarihi;

  static const List<int> tumGunler = [1, 2, 3, 4, 5, 6, 7];

  static const Map<int, String> gunKisaAdlari = {
    1: 'Pzt',
    2: 'Sal',
    3: 'Çar',
    4: 'Per',
    5: 'Cum',
    6: 'Cmt',
    7: 'Paz',
  };

  IlacModeli({
    this.id,
    required this.ilacAdi,
    this.etkenMadde = '',
    required this.dozMiktari,
    required this.kullanimKosulu,
    required this.kullanimSaatleri,
    List<int>? kullanimGunleri,
    required this.toplamTablet,
    required this.kalanTablet,
    this.sktTarihi,
    this.notlar = '',
    this.aktifMi = true,
    DateTime? olusturulmaTarihi,
  })  : kullanimGunleri = (kullanimGunleri == null || kullanimGunleri.isEmpty)
            ? List<int>.from(tumGunler)
            : (List<int>.from(kullanimGunleri)..sort()),
        olusturulmaTarihi = olusturulmaTarihi ?? DateTime.now();

  /// İlacın haftanın her günü kullanılıp kullanılmadığını döndürür.
  bool get herGunMu => kullanimGunleri.length >= 7;

  /// Verilen haftanın gününde (DateTime.weekday: 1=Pzt..7=Paz) bu ilaç alınacak mı?
  bool gundeKullanilirMi(int haftaGunu) {
    return herGunMu || kullanimGunleri.contains(haftaGunu);
  }

  /// Bugün bu ilacın alınma günü mü?
  bool get bugunKullanilirMi => gundeKullanilirMi(DateTime.now().weekday);

  /// Ekranda gösterilecek gün özeti (ör: "Her gün" veya "Pzt, Çar, Cum").
  String get kullanimGunleriMetni {
    if (herGunMu) return 'Her gün';
    return kullanimGunleri
        .map((g) => gunKisaAdlari[g] ?? '')
        .where((s) => s.isNotEmpty)
        .join(', ');
  }

  bool get kritikStokMu => kalanTablet <= 3;

  bool get stokBittiMi => kalanTablet <= 0;

  int? get sktKalanGun {
    if (sktTarihi == null) return null;
    final bugun = DateTime.now();
    final bugunSifir = DateTime(bugun.year, bugun.month, bugun.day);
    final hedefSifir =
        DateTime(sktTarihi!.year, sktTarihi!.month, sktTarihi!.day);
    return hedefSifir.difference(bugunSifir).inDays;
  }

  bool get sktGecmisMi {
    final kalan = sktKalanGun;
    return kalan != null && kalan < 0;
  }

  bool get sktYaklasiyorMu {
    final kalan = sktKalanGun;
    return kalan != null && kalan >= 0 && kalan <= 30;
  }

  /// Haftalık kullanım sıklığını da hesaba katarak tahmini kalan günü hesaplar.
  int get tahminiKalanGun {
    if (kalanTablet <= 0) return 0;
    final gunlukDoz = kullanimSaatleri.isEmpty ? 1 : kullanimSaatleri.length;
    final aktifGunSayisi = kullanimGunleri.isEmpty ? 7 : kullanimGunleri.length;
    final gunlukOrtalamaDoz = (gunlukDoz * aktifGunSayisi) / 7.0;
    if (gunlukOrtalamaDoz <= 0) return kalanTablet;
    return (kalanTablet / gunlukOrtalamaDoz).ceil();
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ilac_adi': ilacAdi,
      'etken_madde': etkenMadde,
      'doz_miktari': dozMiktari,
      'kullanim_kosulu': kullanimKosulu,
      'kullanim_saatleri': kullanimSaatleri.join(','),
      'kullanim_gunleri': kullanimGunleri.join(','),
      'toplam_tablet': toplamTablet,
      'kalan_tablet': kalanTablet,
      'skt_tarihi': sktTarihi?.toIso8601String(),
      'notlar': notlar,
      'aktif_mi': aktifMi ? 1 : 0,
      'olusturulma_tarihi': olusturulmaTarihi.toIso8601String(),
    };
  }

  factory IlacModeli.fromMap(Map<String, dynamic> map) {
    final saatMetni = (map['kullanim_saatleri'] as String? ?? '').trim();
    final saatListesi = saatMetni.isEmpty
        ? <String>[]
        : saatMetni
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

    final gunMetni = (map['kullanim_gunleri'] as String? ?? '').trim();
    final gunListesi = gunMetni.isEmpty
        ? List<int>.from(tumGunler)
        : gunMetni
            .split(',')
            .map((e) => int.tryParse(e.trim()))
            .whereType<int>()
            .where((g) => g >= 1 && g <= 7)
            .toList();

    return IlacModeli(
      id: map['id'] as int?,
      ilacAdi: map['ilac_adi'] as String? ?? '',
      etkenMadde: map['etken_madde'] as String? ?? '',
      dozMiktari: map['doz_miktari'] as String? ?? '',
      kullanimKosulu: map['kullanim_kosulu'] as String? ?? 'Tok Karnına',
      kullanimSaatleri: saatListesi,
      kullanimGunleri: gunListesi.isEmpty ? List<int>.from(tumGunler) : gunListesi,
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

  IlacModeli copyWith({
    int? id,
    String? ilacAdi,
    String? etkenMadde,
    String? dozMiktari,
    String? kullanimKosulu,
    List<String>? kullanimSaatleri,
    List<int>? kullanimGunleri,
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
      kullanimGunleri: kullanimGunleri ?? this.kullanimGunleri,
      toplamTablet: toplamTablet ?? this.toplamTablet,
      kalanTablet: kalanTablet ?? this.kalanTablet,
      sktTarihi: sktTemizle ? null : (sktTarihi ?? this.sktTarihi),
      notlar: notlar ?? this.notlar,
      aktifMi: aktifMi ?? this.aktifMi,
      olusturulmaTarihi: olusturulmaTarihi ?? this.olusturulmaTarihi,
    );
  }
}

