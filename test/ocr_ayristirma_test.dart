// ============================================================================
// Dosya: test/ocr_ayristirma_test.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri - Test)
// Amaç: OcrAyristirmaServisi.metniAyristir() Regex ayrıştırma algoritmasının
// ve TurkiyeIlacBilgiBankasi (tam + bulanık Levenshtein eşleştirme) motorunun
// gerçek Türk ilaç kutusu metinlerini doğru ayrıştırdığını test eder.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:kutu_tarayicisi/data/turkiye_ilac_bilgi_bankasi.dart';
import 'package:kutu_tarayicisi/services/ocr_ayristirma_servisi.dart';

void main() {
  group('OCR + Regex + Bilgi Bankası Ayrıştırma Testleri', () {
    test('Arveles kutu metninden ad, mg, tablet, SKT ve prospektus gelir', () {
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
      expect(sonuc.bilgiBankasindaBulunduMu, isTrue);
      expect(sonuc.ilacBilgisi!.kullanimKosulu, 'Tok Karnına');
      expect(sonuc.ilacBilgisi!.yayginYanEtkiler, isNotEmpty);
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
      // Kutuda 30 yazdığı için varsayılan 20 yerine 30 korunmalı
      expect(sonuc.toplamTablet, 30);
      expect(sonuc.etkenMadde, 'Parasetamol');
      expect(sonuc.sktTarihi, DateTime(2028, 8, 15));
    });

    test('Sadece ilac adi okunsa bile bilgi bankasi tum alanlari doldurur', () {
      // OCR sadece "PAR0L" (0 ile) okusa bile bulanık eşleştirme Parol'ü bulmalı
      final sonuc = OcrAyristirmaServisi.metniAyristir('PAR0L');

      expect(sonuc.ilacAdi, 'Parol');
      expect(sonuc.dozMiktari, '500 mg');
      expect(sonuc.toplamTablet, 20);
      expect(sonuc.etkenMadde, 'Parasetamol');
      expect(sonuc.bilgiBankasindaBulunduMu, isTrue);
    });

    test('Bulanik eslestirme 1 harf OCR hatasini (ARVFLES) tolere eder', () {
      final sonuc = OcrAyristirmaServisi.metniAyristir('ARVFLES');
      expect(sonuc.ilacAdi, 'Arveles');
      expect(sonuc.bilgiBankasindaBulunduMu, isTrue);
    });

    test('Kisaltma (20 tb) ve alt satira bolunmus doz (500\\nmg) okunur', () {
      const kutuMetni = 'PAROL\n500\nmg\n20 tb';
      final sonuc = OcrAyristirmaServisi.metniAyristir(kutuMetni);
      expect(sonuc.dozMiktari, '500 mg');
      expect(sonuc.toplamTablet, 20);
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
      expect(sonuc.ilacBilgisi!.kullanimKosulu, 'Aç Karnına');
      expect(sonuc.sktTarihi!.year, 2029);
      expect(sonuc.sktTarihi!.month, 6);
    });

    test('Otomatik tamamlama onerileri par sorgusunda Parol dondurur', () {
      final oneriler = TurkiyeIlacBilgiBankasi.onerileriGetir('par');
      expect(oneriler, isNotEmpty);
      expect(oneriler.first.ilacAdi, 'Parol');
    });

    test('Nitrofurantoin / Piyeloseptyl kutusu bilgi bankasindan eslesir', () {
      final sonuc = OcrAyristirmaServisi.metniAyristir('Nitrofurantoin 50 mg');
      expect(sonuc.bilgiBankasindaBulunduMu, isTrue);
      expect(sonuc.etkenMadde, 'Nitrofurantoin');
      expect(sonuc.dozMiktari, '50 mg');
      expect(sonuc.ilacBilgisi!.kullanimKosulu, 'Tok Karnına');
    });

    test('Bos metinde uygulama cokmeden bos sonuc dondurur', () {
      final sonuc = OcrAyristirmaServisi.metniAyristir('   ');
      expect(sonuc.veriBulunduMu, isFalse);
      expect(sonuc.ilacAdi, isNull);
      expect(sonuc.bilgiBankasindaBulunduMu, isFalse);
    });
  });
}
