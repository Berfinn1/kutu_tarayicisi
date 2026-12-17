// ============================================================================
// Dosya: lib/services/ocr_ayristirma_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kamera veya galeriden seçilen ilaç kutusu fotoğrafındaki yazıları
// Google ML Kit (OCR) ile cihaz içinde okur, Regex ile doz/tablet/SKT
// değerlerini ayrıştırır ve TurkiyeIlacBilgiBankasi ile eşleştirerek
// (bulanık Levenshtein eşleştirme dahil) ilacın TÜM prospektüs bilgilerini
// otomatik olarak getirir.
// Neden böyle yaptık?:
//   - İlaç kutusunun ön yüzünde sadece marka adı ve bazen mg/adet yazar;
//     aç/tok, ne işe yarar, uyarılar ve yan etkiler kutuda yazmaz.
//   - OCR metnini yerel bilgi bankasıyla eşleştirmek, kamera tek yüzü okuduğunda
//     bile hastanın işine yarayacak tüm bilgileri anında ve internetsiz getirir.
//   - SKT genelde yan kapakta olduğundan kullanıcı tarafından manuel girilir;
//     ancak taranan yüzde SKT varsa yine otomatik yakalanır.
// ============================================================================

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../data/turkiye_ilac_bilgi_bankasi.dart';
import '../models/ilac_bilgi_modeli.dart';

/// OCR + Regex + Bilgi Bankası eşleştirmesi sonucunda döndürülen kapsamlı sonuç.
class OcrTaramaSonucu {
  /// Fotoğraftan okunan ham metnin tamamı.
  final String hamMetin;

  /// Taranan fotoğrafın cihazdaki geçici dosya yolu (önizleme için).
  final String? fotografYolu;

  /// Eşleşen ilacın adı (bilgi bankasında varsa standart adı, yoksa OCR tahmini).
  final String? ilacAdi;

  /// Eşleşen etken madde.
  final String? etkenMadde;

  /// Doz bilgisi (kutudan okunmuşsa öncelikli, yoksa bilgi bankası varsayılanı).
  final String? dozMiktari;

  /// Kutu içi toplam tablet/kapsül sayısı (kutudan okunmuşsa öncelikli).
  final int? toplamTablet;

  /// Taranan yüzde okunabildiyse Son Kullanma Tarihi (aksi hâlde null — manuel girilir).
  final DateTime? sktTarihi;

  /// Bilgi bankasında eşleştiyse ilacın tüm prospektüs özeti.
  final IlacBilgiModeli? ilacBilgisi;

  const OcrTaramaSonucu({
    required this.hamMetin,
    this.fotografYolu,
    this.ilacAdi,
    this.etkenMadde,
    this.dozMiktari,
    this.toplamTablet,
    this.sktTarihi,
    this.ilacBilgisi,
  });

  /// En az bir anlamlı alan çıkarıldıysa true döner.
  bool get veriBulunduMu =>
      ilacBilgisi != null ||
      (ilacAdi != null && ilacAdi!.isNotEmpty) ||
      dozMiktari != null ||
      toplamTablet != null ||
      sktTarihi != null;

  /// İlaç yerel Türkiye İlaç Bilgi Bankası'nda başarıyla eşleşti mi?
  bool get bilgiBankasindaBulunduMu => ilacBilgisi != null;
}

/// Kamera/Galeri + Google ML Kit OCR + Regex + Bilgi Bankası ayrıştırma servisi.
class OcrAyristirmaServisi {
  static final OcrAyristirmaServisi ornek = OcrAyristirmaServisi._dahili();
  OcrAyristirmaServisi._dahili();

  final ImagePicker _resimSecici = ImagePicker();

  /// İlaç kutularında sık geçen ama ilaç adı olmayan genel ambalaj kelimeleri.
  static const List<String> _yokSayilacakKelimeler = [
    'film',
    'kaplı',
    'kapli',
    'tablet',
    'kapsül',
    'kapsul',
    'ağızdan',
    'agizdan',
    'oral',
    'reçete',
    'recete',
    'sağlık',
    'saglik',
    'bakanlığı',
    'bakanligi',
    'çocukların',
    'cocuklarin',
    'ulaşamayacağı',
    'saklayınız',
    'skt',
    'stt',
    'exp',
    'parti',
    'lot',
    'gtin',
    'barkod',
    'atc',
    'şurup',
    'surup',
    'damla',
    'kutu',
    'için',
    'icin',
    'efervesan',
    'draje',
    'saşe',
    'sase',
  ];

  /// Kamera veya galeriden fotoğraf çeker ve Google ML Kit ile metni okur.
  /// Kullanıcı iptal ederse null döndürür.
  Future<OcrTaramaSonucu?> fotograftanTara({required ImageSource kaynak}) async {
    final secilenDosya = await _resimSecici.pickImage(
      source: kaynak,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );

    if (secilenDosya == null) return null;

    final girisResmi = InputImage.fromFilePath(secilenDosya.path);
    final metinTaniyici = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final taninanMetin = await metinTaniyici.processImage(girisResmi);
      return metniAyristir(
        taninanMetin.text,
        fotografYolu: secilenDosya.path,
      );
    } finally {
      // Bellek sızıntısını önlemek için native ML Kit kaynağı mutlaka kapatılır
      await metinTaniyici.close();
    }
  }

  /// Canlı sunumda kamera ışığı yetersiz olursa OCR + Bilgi Bankası + Etkileşim
  /// akışını göstermek için örnek Arveles 25 mg kutu metnini ayrıştırır.
  OcrTaramaSonucu ornekKutuSimuleEt() {
    const ornekKutuMetni = '''
ARVELES 25 mg
Film Kaplı Tablet
20 Film Tablet
Ağızdan alınır.
SKT: 11/2027
Parti No: TR2026A4
''';
    return metniAyristir(ornekKutuMetni);
  }

  /// Ham OCR metninden Regex + Türkiye İlaç Bilgi Bankası kullanarak tüm
  /// alanları çıkaran saf Dart algoritması (birim testlerle doğrulanır).
  static OcrTaramaSonucu metniAyristir(
    String hamMetin, {
    String? fotografYolu,
  }) {
    final temizMetin = hamMetin.trim();
    if (temizMetin.isEmpty) {
      return OcrTaramaSonucu(hamMetin: '', fotografYolu: fotografYolu);
    }

    // 1. Kutudan doğrudan Regex ile okunabilen sayısal alanlar
    final ocrDoz = _dozBul(temizMetin);
    final ocrTablet = _tabletSayisiBul(temizMetin);
    final ocrSkt = _sktTarihiBul(temizMetin);

    // 2. Ham metnin tamamında Türkiye İlaç Bilgi Bankası eşleştirmesi (fuzzy dahil)
    final eslesenBilgi = TurkiyeIlacBilgiBankasi.metindenIlacBul(temizMetin);

    if (eslesenBilgi != null) {
      // Bilgi bankasında bulundu: tüm prospektüs bilgilerini ekle.
      // Kutudan açıkça okunan mg ve tablet adedi varsa (ör. 1000 mg yerine 500 mg kutu)
      // kutudaki değer tercih edilir; okunamadıysa standart değer atanır.
      return OcrTaramaSonucu(
        hamMetin: temizMetin,
        fotografYolu: fotografYolu,
        ilacAdi: eslesenBilgi.ilacAdi,
        etkenMadde: eslesenBilgi.etkenMadde,
        dozMiktari: ocrDoz ?? eslesenBilgi.varsayilanDoz,
        toplamTablet: ocrTablet ?? eslesenBilgi.varsayilanTabletAdedi,
        sktTarihi: ocrSkt,
        ilacBilgisi: eslesenBilgi,
      );
    }

    // 3. Bilgi bankasında yoksa yalnızca OCR ile çıkarılan alanları döndür
    final ilacAdi = _ilacAdiBul(temizMetin);
    return OcrTaramaSonucu(
      hamMetin: temizMetin,
      fotografYolu: fotografYolu,
      ilacAdi: ilacAdi,
      dozMiktari: ocrDoz,
      toplamTablet: ocrTablet,
      sktTarihi: ocrSkt,
    );
  }

  /// Doz miktarını (ör: "500 mg", "500\nmg", "5OO mg", "160/4.5 mcg", "1000 IU") yakalar.
  static String? _dozBul(String metin) {
    // Sayıların içindeki OCR "O"/"o" -> "0" karışıklığını düzelt
    final duzeltilmis = metin.replaceAllMapped(
      RegExp(r'(\d)[Oo](?=\d|[Oo]|\s*(?:mg|mcg|µg|g|gr|ml|iu|ui))',
          caseSensitive: false),
      (m) => '${m.group(1)}0',
    ).replaceAllMapped(
      RegExp(r'(\d)[Oo](?=\d|\s*(?:mg|mcg|µg|g|gr|ml|iu|ui))',
          caseSensitive: false),
      (m) => '${m.group(1)}0',
    );

    final dozDeseni = RegExp(
      r'(\d+(?:[.,/]\d+)?)\s*(mg|mcg|µg|g|gr|ml|iu|ui)\b',
      caseSensitive: false,
      multiLine: true,
    );
    final eslesme = dozDeseni.firstMatch(duzeltilmis);
    if (eslesme == null) return null;

    final sayi = eslesme.group(1)!.replaceAll(',', '.');
    final birim = eslesme.group(2)!;
    final normalizeBirim =
        birim.toLowerCase() == 'iu' || birim.toLowerCase() == 'ui'
            ? 'IU'
            : birim.toLowerCase();
    return '$sayi $normalizeBirim';
  }

  /// Kutu içindeki tablet/kapsül adedini yakalar (ör: "20 Film Tablet", "20 tb", "30 kaps.").
  static int? _tabletSayisiBul(String metin) {
    final tabletDeseni = RegExp(
      r'(\d{1,3})\s*(?:film\s*kapl[ıi]\s*|enterik\s*kapl[ıi]\s*|film\s*|çiğneme\s*|efervesan\s*|mikropellet\s*|yumuşak\s*|f\.?\s*k\.?\s*)?(tablet|kaps[üu]l|kaps\.?|tb\.?|tab\.?|draje|sa[şs]e|ampul|adet|puf)\b',
      caseSensitive: false,
    );
    final eslesme = tabletDeseni.firstMatch(metin);
    if (eslesme == null) return null;

    final sayi = int.tryParse(eslesme.group(1)!);
    if (sayi != null && sayi >= 1 && sayi <= 500) {
      return sayi;
    }
    return null;
  }

  /// Taranan yüzde varsa SKT / EXP / STT etiketli veya AA/YYYY, GG.AA.YYYY tarihini yakalar.
  static DateTime? _sktTarihiBul(String metin) {
    final tamTarihDeseni = RegExp(
      r'(?:SKT|STT|EXP|S\.K\.T\.?|SON\s*KULLANMA)?\s*[:.\-]?\s*(\d{2})[./\-](\d{2})[./\-](20\d{2})',
      caseSensitive: false,
    );
    final tamEslesme = tamTarihDeseni.firstMatch(metin);
    if (tamEslesme != null) {
      final gun = int.tryParse(tamEslesme.group(1)!);
      final ay = int.tryParse(tamEslesme.group(2)!);
      final yil = int.tryParse(tamEslesme.group(3)!);
      if (gun != null &&
          ay != null &&
          yil != null &&
          ay >= 1 &&
          ay <= 12 &&
          gun >= 1 &&
          gun <= 31) {
        return DateTime(yil, ay, gun);
      }
    }

    final ayYilDeseni = RegExp(
      r'(?:SKT|STT|EXP|S\.K\.T\.?|SON\s*KULLANMA)?\s*[:.\-]?\s*(\d{2})[./\-](20\d{2})',
      caseSensitive: false,
    );
    final ayYilEslesme = ayYilDeseni.firstMatch(metin);
    if (ayYilEslesme != null) {
      final ay = int.tryParse(ayYilEslesme.group(1)!);
      final yil = int.tryParse(ayYilEslesme.group(2)!);
      if (ay != null && yil != null && ay >= 1 && ay <= 12) {
        return DateTime(yil, ay + 1, 0);
      }
    }

    final kisaDesen = RegExp(
      r'(?:SKT|STT|EXP|S\.K\.T\.?)\s*[:.\-]?\s*(\d{2})[./\-](\d{2})\b',
      caseSensitive: false,
    );
    final kisaEslesme = kisaDesen.firstMatch(metin);
    if (kisaEslesme != null) {
      final ay = int.tryParse(kisaEslesme.group(1)!);
      final kisaYil = int.tryParse(kisaEslesme.group(2)!);
      if (ay != null && kisaYil != null && ay >= 1 && ay <= 12) {
        return DateTime(2000 + kisaYil, ay + 1, 0);
      }
    }

    return null;
  }

  /// Bilgi bankasında eşleşmeyen nadir ilaçlar için ilk anlamlı satırı ad olarak seçer.
  static String? _ilacAdiBul(String metin) {
    final satirlar = metin
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.length >= 3)
        .toList();

    for (final satir in satirlar) {
      final temizSatir = satir
          .replaceAll(
            RegExp(r'\d+(?:[.,/]\d+)?\s*(mg|mcg|µg|g|gr|ml|iu|ui)\b',
                caseSensitive: false),
            '',
          )
          .replaceAll(RegExp(r'[^a-zA-ZçğıöşüÇĞİÖŞÜ0-9\-\s]'), '')
          .trim();

      if (temizSatir.length < 3) continue;

      final kucuk = temizSatir.toLowerCase();
      if (RegExp(r'^[\d\s\-]+$').hasMatch(kucuk)) continue;

      final yokSayilsinMi = _yokSayilacakKelimeler
          .any((kelime) => kucuk == kelime || kucuk.startsWith('$kelime '));
      if (yokSayilsinMi) continue;

      final kelimeler = temizSatir.split(RegExp(r'\s+')).take(3).join(' ');
      return _basHarfBuyut(kelimeler);
    }

    return null;
  }

  static String _basHarfBuyut(String metin) {
    return metin
        .split(' ')
        .where((k) => k.isNotEmpty)
        .map((k) => k[0].toUpperCase() + k.substring(1).toLowerCase())
        .join(' ');
  }
}
