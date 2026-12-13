// ============================================================================
// Dosya: lib/services/ocr_ayristirma_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kamera veya galeriden seçilen ilaç kutusu fotoğrafındaki yazıları
// Google ML Kit (OCR) ile cihaz içinde okur ve Regex (Düzenli İfadeler)
// kullanarak ilaç adı, doz (mg/mcg/ml/IU), kutu içi tablet sayısı ve
// Son Kullanma Tarihini (SKT) otomatik ayrıştırır.
// Neden böyle yaptık?: OCR okuma ile Regex metin ayrıştırmasını ayırdık ki
// hem internet olmadan çalışsın hem de birim testlerle (unit test) Regex
// doğruluğunu kamera olmadan bile kanıtlayabilelim.
// ============================================================================

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

/// OCR + Regex işlemi sonucunda form alanlarına aktarılacak yapılandırılmış sonuç.
class OcrTaramaSonucu {
  /// Fotoğraftan okunan ham metnin tamamı (kullanıcıya şeffaf olarak gösterilir).
  final String hamMetin;

  /// Tahmin edilen ilaç adı (ör: "PAROL").
  final String? ilacAdi;

  /// Tahmin edilen etken madde (bilinen listede eşleşirse).
  final String? etkenMadde;

  /// Tahmin edilen doz bilgisi (ör: "500 mg", "50 mcg").
  final String? dozMiktari;

  /// Kutudaki tahmini toplam tablet/kapsül sayısı (ör: 20, 30).
  final int? toplamTablet;

  /// Kutudan okunan Son Kullanma Tarihi (SKT / EXP).
  final DateTime? sktTarihi;

  const OcrTaramaSonucu({
    required this.hamMetin,
    this.ilacAdi,
    this.etkenMadde,
    this.dozMiktari,
    this.toplamTablet,
    this.sktTarihi,
  });

  /// En az bir alan başarıyla çıkarıldıysa true döner.
  bool get veriBulunduMu =>
      (ilacAdi != null && ilacAdi!.isNotEmpty) ||
      dozMiktari != null ||
      toplamTablet != null ||
      sktTarihi != null;
}

/// Kamera/Galeri + Google ML Kit OCR + Regex ayrıştırma servisi.
class OcrAyristirmaServisi {
  static final OcrAyristirmaServisi ornek = OcrAyristirmaServisi._dahili();
  OcrAyristirmaServisi._dahili();

  final ImagePicker _resimSecici = ImagePicker();

  /// Yaygın Türk ilaç kutularında geçen ama ilaç adı olmayan genel kelimeler.
  /// İlaç adını ilk anlamlı satırdan seçerken bu kelimeler filtrelenir.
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
  ];

  /// Yaygın ilaç adlarından etken madde tahmini (etkileşim motoruna yardımcı olur).
  static const Map<String, String> _bilinenEtkenMaddeler = {
    'parol': 'Parasetamol',
    'minoset': 'Parasetamol',
    'tylol': 'Parasetamol',
    'coraspin': 'Asetilsalisilik Asit (Aspirin)',
    'aspirin': 'Asetilsalisilik Asit (Aspirin)',
    'ecopirin': 'Asetilsalisilik Asit (Aspirin)',
    'arveles': 'Deksketoprofen (NSAİİ)',
    'majezik': 'Flurbiprofen (NSAİİ)',
    'apranax': 'Naproksen (NSAİİ)',
    'nurofen': 'İbuprofen (NSAİİ)',
    'dolorex': 'Diklofenak (NSAİİ)',
    'voltaren': 'Diklofenak (NSAİİ)',
    'levotiron': 'Levotiroksin Sodyum',
    'euthyrox': 'Levotiroksin Sodyum',
    'augmentin': 'Amoksisilin + Klavulanik Asit',
    'devit': 'Kolekalsiferol (D3 Vitamini)',
    'ferro': 'Demir Sülfat',
    'maltofer': 'Demir III Hidroksit',
    'magnezinc': 'Magnezyum + Çinko',
    'delix': 'Ramipril',
    'beloc': 'Metoprolol',
  };

  /// Kamera veya galeriden fotoğraf çeker ve Google ML Kit ile metni okur.
  /// Kullanıcı iptal ederse null döndürür.
  Future<OcrTaramaSonucu?> fotograftanTara({required ImageSource kaynak}) async {
    final secilenDosya = await _resimSecici.pickImage(
      source: kaynak,
      // Çok yüksek çözünürlük bellek tüketimini artırır; 1600px OCR için idealdir.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
    );

    if (secilenDosya == null) return null;

    final girisResmi = InputImage.fromFilePath(secilenDosya.path);
    // Latin alfabesi (Türkçe dahil) için cihaz içi ML Kit metin tanıyıcı
    final metinTaniyici = TextRecognizer(script: TextRecognitionScript.latin);

    try {
      final taninanMetin = await metinTaniyici.processImage(girisResmi);
      return metniAyristir(taninanMetin.text);
    } finally {
      // Bellek sızıntısını önlemek için native ML Kit kaynağı mutlaka kapatılır
      await metinTaniyici.close();
    }
  }

  /// Canlı sunumda kamera ışığı yetersiz olursa OCR + Regex ayrıştırma motorunu
  /// gerçek bir ilaç kutusu metniyle göstermek için örnek metin döndürür.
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

  /// Ham OCR metninden Regex (Düzenli İfadeler) kullanarak ilaç adı, doz,
  /// tablet sayısı ve SKT bilgisini çıkaran saf Dart algoritması.
  static OcrTaramaSonucu metniAyristir(String hamMetin) {
    final temizMetin = hamMetin.trim();
    if (temizMetin.isEmpty) {
      return const OcrTaramaSonucu(hamMetin: '');
    }

    final doz = _dozBul(temizMetin);
    final tabletSayisi = _tabletSayisiBul(temizMetin);
    final skt = _sktTarihiBul(temizMetin);
    final ilacAdi = _ilacAdiBul(temizMetin);
    final etkenMadde = _etkenMaddeTahminEt(temizMetin, ilacAdi);

    return OcrTaramaSonucu(
      hamMetin: temizMetin,
      ilacAdi: ilacAdi,
      etkenMadde: etkenMadde,
      dozMiktari: doz,
      toplamTablet: tabletSayisi,
      sktTarihi: skt,
    );
  }

  /// Doz miktarını (ör: "500 mg", "25mg", "50 mcg", "1000 IU", "1 g") yakalar.
  static String? _dozBul(String metin) {
    final dozDeseni = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(mg|mcg|µg|g|gr|ml|iu|ui)\b',
      caseSensitive: false,
    );
    final eslesme = dozDeseni.firstMatch(metin);
    if (eslesme == null) return null;

    final sayi = eslesme.group(1)!.replaceAll(',', '.');
    final birim = eslesme.group(2)!;
    final normalizeBirim =
        birim.toLowerCase() == 'iu' || birim.toLowerCase() == 'ui'
            ? 'IU'
            : birim.toLowerCase();
    return '$sayi $normalizeBirim';
  }

  /// Kutu içindeki tablet/kapsül adedini yakalar (ör: "20 Film Tablet", "30 Kapsül").
  static int? _tabletSayisiBul(String metin) {
    final tabletDeseni = RegExp(
      r'(\d{1,3})\s*(?:film\s*kapl[ıi]\s*|film\s*|çiğneme\s*|efervesan\s*)?(tablet|kaps[üu]l|draje|sa[şs]e|ampul|adet)\b',
      caseSensitive: false,
    );
    final eslesme = tabletDeseni.firstMatch(metin);
    if (eslesme == null) return null;

    final sayi = int.tryParse(eslesme.group(1)!);
    // Gerçekçi kutu aralığı kontrolü (1 - 500 arası)
    if (sayi != null && sayi >= 1 && sayi <= 500) {
      return sayi;
    }
    return null;
  }

  /// SKT / EXP / STT etiketli veya standart AA/YYYY, GG.AA.YYYY biçimli tarihleri yakalar.
  static DateTime? _sktTarihiBul(String metin) {
    // 1. Öncelik: GG.AA.YYYY veya GG/AA/YYYY biçimi (ör: 28.05.2027)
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

    // 2. Öncelik: AA/YYYY veya AA.YYYY biçimi (Türkiye'de ilaç kutularında en yaygın format, ör: SKT: 11/2027)
    final ayYilDeseni = RegExp(
      r'(?:SKT|STT|EXP|S\.K\.T\.?|SON\s*KULLANMA)?\s*[:.\-]?\s*(\d{2})[./\-](20\d{2})',
      caseSensitive: false,
    );
    final ayYilEslesme = ayYilDeseni.firstMatch(metin);
    if (ayYilEslesme != null) {
      final ay = int.tryParse(ayYilEslesme.group(1)!);
      final yil = int.tryParse(ayYilEslesme.group(2)!);
      if (ay != null && yil != null && ay >= 1 && ay <= 12) {
        // Ay/Yıl formatında o ayın son günü kabul edilir (DateTime(yil, ay + 1, 0))
        return DateTime(yil, ay + 1, 0);
      }
    }

    // 3. Öncelik: AA/YY biçimi (ör: EXP 09/28) — yalnızca SKT/EXP etiketiyle birlikte aranır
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

  /// Kutudaki satırları tarayarak ilaç adına en uygun ilk anlamlı başlığı seçer.
  static String? _ilacAdiBul(String metin) {
    final satirlar = metin
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.length >= 3)
        .toList();

    for (final satir in satirlar) {
      // Satırdan doz (ör: "500 mg") ve fazla sayıları temizle
      final temizSatir = satir
          .replaceAll(
            RegExp(r'\d+(?:[.,]\d+)?\s*(mg|mcg|µg|g|gr|ml|iu|ui)\b',
                caseSensitive: false),
            '',
          )
          .replaceAll(RegExp(r'[^a-zA-ZçğıöşüÇĞİÖŞÜ0-9\-\s]'), '')
          .trim();

      if (temizSatir.length < 3) continue;

      final kucuk = temizSatir.toLowerCase();
      // Sadece rakamdan oluşan (barkod, tarih vb.) satırları atla
      if (RegExp(r'^[\d\s\-]+$').hasMatch(kucuk)) continue;

      // Genel uyarı/ambalaj kelimelerini içeren satırları atla
      final yokSayilsinMi = _yokSayilacakKelimeler
          .any((kelime) => kucuk == kelime || kucuk.startsWith('$kelime '));
      if (yokSayilsinMi) continue;

      // İlk 2-3 anlamlı kelimeyi baş harfi büyük biçimde döndür
      final kelimeler = temizSatir.split(RegExp(r'\s+')).take(3).join(' ');
      return _basHarfBuyut(kelimeler);
    }

    return null;
  }

  /// Bilinen ilaç isimlerinden etken madde tahmini yapar.
  static String? _etkenMaddeTahminEt(String hamMetin, String? ilacAdi) {
    final aranan = '${ilacAdi ?? ''} $hamMetin'.toLowerCase();
    for (final girdi in _bilinenEtkenMaddeler.entries) {
      if (aranan.contains(girdi.key)) {
        return girdi.value;
      }
    }
    return null;
  }

  /// Örn: "PAROL EXTRA" -> "Parol Extra" biçimine getirir.
  static String _basHarfBuyut(String metin) {
    return metin
        .split(' ')
        .where((k) => k.isNotEmpty)
        .map((k) => k[0].toUpperCase() + k.substring(1).toLowerCase())
        .join(' ');
  }
}
