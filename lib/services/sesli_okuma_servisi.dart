// ============================================================================
// Dosya: lib/services/sesli_okuma_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: flutter_tts paketini kullanarak yaşlı veya görme zorluğu yaşayan
// kullanıcılar için ilaç adını, dozunu, aç/tok bilgisini ve kalan stoğu
// anlaşılır Türkçe sesle okur.
// Neden böyle yaptık?: Konuşma hızını (0.46) yaşlıların rahat anlayabileceği
// sakin bir tempoya sabitledik ve yeni bir okuma başlatmadan önce önceki
// konuşmayı durdurarak seslerin üst üste binmesini engelledik.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../models/ilac_modeli.dart';

/// Türkçe Metin Okuma (Text-to-Speech) erişilebilirlik servisi.
class SesliOkumaServisi {
  static final SesliOkumaServisi ornek = SesliOkumaServisi._dahili();
  SesliOkumaServisi._dahili();

  final FlutterTts _tts = FlutterTts();
  bool _hazir = false;

  /// TTS motorunu Türkçe dilinde ve yaşlı dostu sakin hızda yapılandırır.
  Future<void> _hazirla() async {
    if (_hazir) return;
    try {
      await _tts.setLanguage('tr-TR');
      // 0.46 hızı yaşlı kullanıcılar için net ve anlaşılır bir konuşma temposudur
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _hazir = true;
    } catch (hata) {
      debugPrint('TTS başlatma uyarısı: $hata');
    }
  }

  /// Verilen herhangi bir Türkçe metni sesli olarak okur.
  Future<void> metinOku(String metin) async {
    await _hazirla();
    await _tts.stop();
    await _tts.speak(metin);
  }

  /// Tek bir ilaç doz kartının bilgilerini anlaşılır cümle hâlinde seslendirir.
  Future<void> dozBilgisiOku({
    required IlacModeli ilac,
    required String saat,
    required String durum,
  }) async {
    final durumMetni = durum == 'icildi'
        ? 'Bu doz içildi olarak işaretlendi.'
        : durum == 'ertelendi'
            ? 'Bu doz ertelendi.'
            : 'Bu doz henüz içilmedi.';

    final stokUyari = ilac.kritikStokMu
        ? ' Dikkat, kutuda sadece ${ilac.kalanTablet} tablet kaldı, eczaneye gitme zamanı.'
        : ' Kalan stok ${ilac.kalanTablet} tablet.';

    final cumle =
        'Saat $saat dozu: ${ilac.ilacAdi}, ${ilac.dozMiktari}. '
        '${ilac.kullanimKosulu} alınacak. $durumMetni$stokUyari';

    await metinOku(cumle);
  }

  /// Devam eden sesli okumayı durdurur.
  Future<void> durdur() async {
    await _tts.stop();
  }
}
