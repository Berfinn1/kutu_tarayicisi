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
  bool _dinleyicilerKuruldu = false;

  /// Şu anda sesli okuma yapılıyorsa true, durduğunda/bittiğinde false olur.
  /// "Günü Oku / Durdur" gibi butonlar bu dinleyici ile otomatik güncellenir.
  final ValueNotifier<bool> okuyorMuDinleyici = ValueNotifier<bool>(false);

  /// Anlık okuma durumunu döndürür.
  bool get okuyorMu => okuyorMuDinleyici.value;

  /// TTS motorunu Türkçe dilinde ve yaşlı dostu sakin hızda yapılandırır.
  Future<void> _hazirla() async {
    try {
      if (!_dinleyicilerKuruldu) {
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
        _dinleyicilerKuruldu = true;
      }

      // Her okuma öncesi dil, hız ve ses seviyesini tazeleyerek Android motoru
      // uyku/kilit moduna geçtiyse uyandırır.
      await _tts.awaitSpeakCompletion(false);
      await _tts.setLanguage('tr-TR');
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
    } catch (hata) {
      debugPrint('TTS başlatma uyarısı: $hata');
    }
  }

  /// Verilen herhangi bir Türkçe metni sesli olarak okur.
  Future<void> metinOku(String metin) async {
    final temizMetin = metin.trim();
    if (temizMetin.isEmpty) return;

    await _hazirla();

    // Önceki okuma takılı kaldıysa durdurup 120 ms motorun nefes almasını bekle
    await _tts.stop();
    await Future<void>.delayed(const Duration(milliseconds: 120));

    okuyorMuDinleyici.value = true;
    final sonuc = await _tts.speak(temizMetin);

    // Eğer motor başlatılamadıysa (sonuç != 1) butonu kilitli bırakma
    if (sonuc != 1) {
      okuyorMuDinleyici.value = false;
    }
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
