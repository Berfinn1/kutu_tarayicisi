// ============================================================================
// Dosya: lib/theme/uygulama_temasi.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: Uygulamanın hem standart Material 3 tasarımını hem de hedef kitle
// (yaşlılar ve kronik hastalar) için özel geliştirilen "Büyük Yazı / Yüksek
// Kontrast (Yaşlı Dostu)" erişilebilirlik temasını tanımlar.
// Neden böyle yaptık?: Renk ve buton boyutlarını tek tema dosyasından yönetmek,
// tek bir anahtarla tüm 4 ekranın görünümünü tutarlı biçimde değiştirmemizi sağlar.
// ============================================================================

import 'package:flutter/material.dart';

/// KutuTarayıcı Pro'nun renk paletini ve erişilebilir tema oluşturucusunu barındırır.
class UygulamaTemasi {
  // Sağlık ve güven hissi veren ana renk paleti
  static const Color anaRenk = Color(0xFF0B6E75); // Derin medikal turkuaz
  static const Color vurguYesil = Color(0xFF1B8A5A); // "İçildi" / Güvenli yeşil
  static const Color tehlikeKirmizi = Color(0xFFC62828); // Etkileşim / Kritik stok
  static const Color uyariTuruncu = Color(0xFFD97706); // Erteleme / Yaklaşan SKT
  static const Color arkaPlan = Color(0xFFF3F7F8); // Gözü yormayan açık zemin

  /// buyukYaziModu true olduğunda butonlar büyür, kenarlıklar belirginleşir ve
  /// yüksek kontrastlı yaşlı dostu görünüm aktif olur.
  static ThemeData olustur({required bool buyukYaziModu}) {
    final renkSemasi = ColorScheme.fromSeed(
      seedColor: anaRenk,
      primary: buyukYaziModu ? const Color(0xFF064E54) : anaRenk,
      secondary: vurguYesil,
      error: tehlikeKirmizi,
      surface: Colors.white,
    );

    final butonYuksekligi = buyukYaziModu ? 56.0 : 46.0;
    final kartKenarlik = buyukYaziModu
        ? const BorderSide(color: Color(0xFF064E54), width: 1.8)
        : BorderSide(color: Colors.grey.shade200, width: 1.0);

    return ThemeData(
      useMaterial3: true,
      colorScheme: renkSemasi,
      scaffoldBackgroundColor: buyukYaziModu ? Colors.white : arkaPlan,
      appBarTheme: AppBarTheme(
        backgroundColor: buyukYaziModu ? const Color(0xFF064E54) : anaRenk,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: TextStyle(
          fontSize: buyukYaziModu ? 23 : 20,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: buyukYaziModu ? 2 : 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: kartKenarlik,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: Size(0, butonYuksekligi),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontSize: buyukYaziModu ? 17 : 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(0, butonYuksekligi),
          side: BorderSide(
            color: buyukYaziModu ? const Color(0xFF064E54) : anaRenk,
            width: buyukYaziModu ? 2 : 1.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: TextStyle(
            fontSize: buyukYaziModu ? 16 : 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: buyukYaziModu ? 18 : 14,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: renkSemasi.primary.withValues(alpha: 0.16),
        height: buyukYaziModu ? 78 : 68,
        labelTextStyle: WidgetStateProperty.all(
          TextStyle(
            fontSize: buyukYaziModu ? 13 : 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
