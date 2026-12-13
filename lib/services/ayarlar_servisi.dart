// ============================================================================
// Dosya: lib/services/ayarlar_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kullanıcının erişilebilirlik ve uygulama tercihlerini (Büyük Yazı Modu,
// gecikme/erteleme süresi, acil bakıcı adı ve telefonu, ilk açılış durumu)
// SharedPreferences ile cihazda kalıcı olarak saklar.
// Neden böyle yaptık?: ValueNotifier kullanarak Büyük Yazı Modu açıldığı anda
// ek bir kütüphaneye gerek kalmadan tüm uygulamanın temasını anında yeniliyoruz.
// ============================================================================

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcı ayarlarını tek merkezden yöneten Singleton servis sınıfı.
class AyarlarServisi {
  static final AyarlarServisi ornek = AyarlarServisi._dahili();
  AyarlarServisi._dahili();

  // SharedPreferences anahtar isimleri
  static const String _anahtarBuyukYazi = 'buyuk_yazi_modu';
  static const String _anahtarErtelemeDakika = 'erteleme_dakika';
  static const String _anahtarBakiciAdi = 'acil_bakici_adi';
  static const String _anahtarBakiciTelefon = 'acil_bakici_telefon';
  static const String _anahtarHastaAdi = 'hasta_adi';
  static const String _anahtarIlkAcilis = 'ilk_acilis_tamamlandi';

  SharedPreferences? _tercihler;

  /// Büyük Yazı / Yaşlı Dostu Mod değiştiğinde MaterialApp'i otomatik güncelleyen dinleyici.
  final ValueNotifier<bool> buyukYaziModuDinleyici = ValueNotifier<bool>(false);

  /// Uygulama başlarken kayıtlı tercihleri bellekten yükler.
  Future<void> baslat() async {
    _tercihler = await SharedPreferences.getInstance();
    buyukYaziModuDinleyici.value =
        _tercihler?.getBool(_anahtarBuyukYazi) ?? false;
  }

  /// Büyük Yazı / Yaşlı Dostu Mod aktif mi?
  bool get buyukYaziModu => buyukYaziModuDinleyici.value;

  /// Büyük Yazı Modunu açar/kapatır ve diske kaydeder.
  Future<void> buyukYaziModuKaydet(bool aktif) async {
    buyukYaziModuDinleyici.value = aktif;
    await _tercihler?.setBool(_anahtarBuyukYazi, aktif);
  }

  /// İlaç saatinde içilmezse kaç dakika sonra tekrar uyarı verileceği (varsayılan: 15 dk).
  int get ertelemeDakika => _tercihler?.getInt(_anahtarErtelemeDakika) ?? 15;

  /// Erteleme / gecikme tolerans süresini kaydeder.
  Future<void> ertelemeDakikaKaydet(int dakika) async {
    await _tercihler?.setInt(_anahtarErtelemeDakika, dakika);
  }

  /// Rapor başlığında görünecek hasta adı.
  String get hastaAdi => _tercihler?.getString(_anahtarHastaAdi) ?? '';

  Future<void> hastaAdiKaydet(String ad) async {
    await _tercihler?.setString(_anahtarHastaAdi, ad.trim());
  }

  /// Acil durumda veya doktor raporunda görünecek bakıcı/yakın adı.
  String get acilBakiciAdi => _tercihler?.getString(_anahtarBakiciAdi) ?? '';

  Future<void> acilBakiciAdiKaydet(String ad) async {
    await _tercihler?.setString(_anahtarBakiciAdi, ad.trim());
  }

  /// Acil bakıcı telefon numarası.
  String get acilBakiciTelefon =>
      _tercihler?.getString(_anahtarBakiciTelefon) ?? '';

  Future<void> acilBakiciTelefonKaydet(String telefon) async {
    await _tercihler?.setString(_anahtarBakiciTelefon, telefon.trim());
  }

  /// Uygulamanın ilk kez açılıp açılmadığını kontrol eder (ilk açılışta demo veri sunmak için).
  bool get ilkAcilisTamamlandi =>
      _tercihler?.getBool(_anahtarIlkAcilis) ?? false;

  Future<void> ilkAcilisiIsaretle() async {
    await _tercihler?.setBool(_anahtarIlkAcilis, true);
  }
}
