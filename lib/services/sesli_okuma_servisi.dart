// ============================================================================
// Dosya: lib/services/sesli_okuma_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: flutter_tts paketini kullanarak yaşlı veya görme zorluğu yaşayan
// kullanıcılar için ilaç adını, dozunu, aç/tok bilgisini, gün özetini ve
// prospektüs bilgilerini anlaşılır Türkçe sesle okur.
// Neden böyle yaptık?: okuyorMuDinleyici (ValueNotifier<bool>) ile sesli
// okumanın aktif olup olmadığını tüm ekranlara canlı bildiriyoruz; böylece
// kullanıcı istediği anda "Durdur" butonuna basıp okumayı anında kesebilir.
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

  /// Şu anda sesli okuma yapılıyorsa true, durduğunda/bittiğinde false olur.
  /// "Günü Oku / Durdur" gibi butonlar bu dinleyici ile otomatik güncellenir.
  final ValueNotifier<bool> okuyorMuDinleyici = ValueNotifier<bool>(false);

  /// Anlık okuma durumunu döndürür.
  bool get okuyorMu => okuyorMuDinleyici.value;

  /// TTS motorunu Türkçe dilinde ve yaşlı dostu sakin hızda yapılandırır.
  Future<void> _hazirla() async {
    if (_hazir) return;
    try {
      await _tts.setLanguage('tr-TR');
      // 0.46 hızı yaşlı kullanıcılar için net ve anlaşılır bir konuşma temposudur
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      // Okuma başladığında, bittiğinde, iptal edildiğinde veya hata olduğunda durumu güncelle
      _tts.setStartHandler(() {
        okuyorMuDinleyici.value = true;
      });
      _tts.setCompletionHandler(() {
        okuyorMuDinleyici.value = false;
      });
      _tts.setCancelHandler(() {
        okuyorMuDinleyici.value = false;
      });
      _tts.setErrorHandler((_) {
        okuyorMuDinleyici.value = false;
      });

      _hazir = true;
    } catch (hata) {
      debugPrint('TTS başlatma uyarısı: $hata');
    }
  }

  /// Verilen herhangi bir Türkçe metni sesli olarak okur.
  Future<void> metinOku(String metin) async {
    await _hazirla();
    await _tts.stop();
    okuyorMuDinleyici.value = true;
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

  /// Devam eden sesli okumayı anında durdurur.
  Future<void> durdur() async {
    okuyorMuDinleyici.value = false;
    await _tts.stop();
  }
}
