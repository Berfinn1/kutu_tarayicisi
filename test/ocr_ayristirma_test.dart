// ============================================================================
// Dosya: test/ocr_ayristirma_test.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri - Test)
// Amaç: OcrAyristirmaServisi.metniAyristir() Regex ayrıştırma algoritmasının
// gerçek Türk ilaç kutusu metinlerinden ilaç adı, doz (mg/mcg), tablet sayısı
// ve Son Kullanma Tarihini (SKT) doğru çıkardığını otomatik test eder.
// Neden böyle yaptık?: GitHub Actions her kod yüklemesinde bu testleri
// çalıştırarak OCR ayrıştırma mantığının bozulmadığını doğrular.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:kutu_tarayicisi/services/ocr_ayristirma_servisi.dart';

void main() {
  group('OCR + Regex Kutu Metni Ayrıştırma Testleri', () {
    test('Arveles kutu metninden ad, mg, tablet ve AA/YYYY SKT ayristirilir', () {
      const kutuMetni = '''
ARVELES 25 mg
Film Kaplı Tablet
20 Film Tablet
Ağızdan alınır.
SKT: 11/2027
''';

      final sonuc = OcrAyristirmaServisi.metniAyristir(kutuMetni);

      expect(sonuc.ilacAdi, 'Arveles');
      expect(sonuc.dozMiktari, '25 mg');
      expect(sonuc.toplamTablet, 20);
      expect(sonuc.etkenMadde, contains('Deksketoprofen'));
      expect(sonuc.sktTarihi, isNotNull);
      expect(sonuc.sktTarihi!.year, 2027);
      expect(sonuc.sktTarihi!.month, 11);
    });

    test('Parol kutu metninden tam tarih (GG.AA.YYYY) ve doz okunur', () {
      const kutuMetni = '''
PAROL 500 mg
30 Tablet
SKT: 15.08.2028
''';

      final sonuc = OcrAyristirmaServisi.metniAyristir(kutuMetni);

      expect(sonuc.ilacAdi, 'Parol');
      expect(sonuc.dozMiktari, '500 mg');
      expect(sonuc.toplamTablet, 30);
      expect(sonuc.etkenMadde, 'Parasetamol');
      expect(sonuc.sktTarihi, DateTime(2028, 8, 15));
    });

    test('Levotiron mcg dozu ve EXP AA/YY bicimi dogru okunur', () {
      const kutuMetni = '''
LEVOTIRON 50 mcg
100 Tablet
EXP 06/29
''';

      final sonuc = OcrAyristirmaServisi.metniAyristir(kutuMetni);

      expect(sonuc.ilacAdi, 'Levotiron');
      expect(sonuc.dozMiktari, '50 mcg');
      expect(sonuc.toplamTablet, 100);
      expect(sonuc.sktTarihi, isNotNull);
      expect(sonuc.sktTarihi!.year, 2029);
      expect(sonuc.sktTarihi!.month, 6);
    });

    test('Bos metinde uygulama cokmeden bos sonuc dondurur', () {
      final sonuc = OcrAyristirmaServisi.metniAyristir('   ');
      expect(sonuc.veriBulunduMu, isFalse);
      expect(sonuc.ilacAdi, isNull);
    });
  });
}
