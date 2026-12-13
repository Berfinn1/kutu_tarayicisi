// ============================================================================
// Dosya: test/etkilesim_motoru_test.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri - Test)
// Amaç: Yerel İlaç Etkileşim & Aç/Tok Çakışma Motoru'nun yüksek riskli
// ilaç etkileşimlerini, aynı saatteki Aç/Tok çakışmalarını ve geçmiş SKT
// durumlarını eksiksiz yakaladığını otomatik doğrular.
// ============================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:kutu_tarayicisi/models/etkilesim_uyari_modeli.dart';
import 'package:kutu_tarayicisi/models/ilac_modeli.dart';
import 'package:kutu_tarayicisi/services/etkilesim_motoru.dart';

void main() {
  group('İlaç Etkileşim ve Aç/Tok Çakışma Motoru Testleri', () {
    test('Coraspin (Kan sulandirici) + Arveles (NSAII) yuksek risk verir', () {
      final mevcutCoraspin = IlacModeli(
        id: 1,
        ilacAdi: 'Coraspin',
        etkenMadde: 'Asetilsalisilik Asit',
        dozMiktari: '100 mg',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['09:00'],
        toplamTablet: 30,
        kalanTablet: 10,
      );

      final adayArveles = IlacModeli(
        ilacAdi: 'Arveles',
        etkenMadde: 'Deksketoprofen',
        dozMiktari: '25 mg',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['14:00'],
        toplamTablet: 20,
        kalanTablet: 20,
      );

      final uyarilar = EtkilesimMotoru.analizEt(
        adayIlac: adayArveles,
        mevcutIlaclar: [mevcutCoraspin],
      );

      expect(
        uyarilar.any(
          (u) =>
              u.kategori == 'İlaç Etkileşimi' &&
              u.seviye == UyariSeviyesi.yuksek,
        ),
        isTrue,
      );
    });

    test('Ayni saatte Ac Karnina ve Tok Karnina ilac cakisma uyarisi uretir', () {
      final mevcutAc = IlacModeli(
        id: 2,
        ilacAdi: 'Levotiron',
        dozMiktari: '50 mcg',
        kullanimKosulu: 'Aç Karnına',
        kullanimSaatleri: ['08:00'],
        toplamTablet: 100,
        kalanTablet: 50,
      );

      final adayTok = IlacModeli(
        ilacAdi: 'Parol',
        dozMiktari: '500 mg',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['08:15'],
        toplamTablet: 20,
        kalanTablet: 20,
      );

      final uyarilar = EtkilesimMotoru.analizEt(
        adayIlac: adayTok,
        mevcutIlaclar: [mevcutAc],
      );

      expect(
        uyarilar.any((u) => u.kategori == 'Aç/Tok Çakışması'),
        isTrue,
      );
    });

    test('Son kullanma tarihi gecmis ilac yuksek riskli SKT uyarisi verir', () {
      final gecmisSktIlac = IlacModeli(
        ilacAdi: 'Devit-3',
        dozMiktari: '1000 IU',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['13:00'],
        toplamTablet: 30,
        kalanTablet: 10,
        sktTarihi: DateTime(2020, 1, 1),
      );

      final uyarilar = EtkilesimMotoru.analizEt(
        adayIlac: gecmisSktIlac,
        mevcutIlaclar: const [],
      );

      expect(
        uyarilar.any(
          (u) =>
              u.kategori == 'SKT Uyarısı' && u.seviye == UyariSeviyesi.yuksek,
        ),
        isTrue,
      );
    });
  });
}
