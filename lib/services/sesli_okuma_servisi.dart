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

  FlutterTts _tts = FlutterTts();

  /// Şu anda sesli okuma yapılıyorsa true, durduğunda/bittiğinde false olur.
  final ValueNotifier<bool> okuyorMuDinleyici = ValueNotifier<bool>(false);

  /// Anlık okuma durumunu döndürür.
  bool get okuyorMu => okuyorMuDinleyici.value;

  /// TTS motorunu ve olay dinleyicilerini yapılandırır.
  Future<void> _motoruYapilandir(FlutterTts motor) async {
    motor.setStartHandler(() {
      okuyorMuDinleyici.value = true;
    });
    motor.setCompletionHandler(() {
      okuyorMuDinleyici.value = false;
    });
    motor.setCancelHandler(() {
      okuyorMuDinleyici.value = false;
    });
    motor.setErrorHandler((_) {
      okuyorMuDinleyici.value = false;
    });

    await motor.awaitSpeakCompletion(false);
    await motor.setLanguage('tr-TR');
    await motor.setSpeechRate(0.46);
    await motor.setVolume(1.0);
    await motor.setPitch(1.0);
  }

  /// Verilen herhangi bir Türkçe metni sesli olarak okur.
  /// Kamera veya bildirim sonrası Android ses motoru kilitlendiyse otomatik
  /// olarak taze bir TTS oturumu açarak sesi garanti altına alır.
  Future<void> metinOku(String metin) async {
    final temizMetin = metin.trim();
    if (temizMetin.isEmpty) return;

    try {
      await _tts.stop();
    } catch (_) {}

    // Mevcut oturumu kapatıp Android ses odağını (Audio Focus) tazelemek için
    // her okumada temiz bir TTS örneği yapılandırılır.
    _tts = FlutterTts();
    await _motoruYapilandir(_tts);

    await Future<void>.delayed(const Duration(milliseconds: 100));
    okuyorMuDinleyici.value = true;

    final sonuc = await _tts.speak(temizMetin);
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
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
