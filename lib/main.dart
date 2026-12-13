// ============================================================================
// Dosya: lib/main.dart
// Sorumlu Rol: Ortak Giriş Noktası (1. Kişi Servis Başlatma + 2. Kişi Ana İskelet)
// Amaç: KutuTarayıcı Pro uygulamasının başlangıç noktasıdır.
//   1. SharedPreferences ayarlarını ve yerel bildirim kanalını başlatır.
//   2. Uygulama ilk kez açılıyorsa (veritabanı boşsa) örnek demo ilaçları yükler.
//   3. ValueListenableBuilder ile "Büyük Yazı / Yaşlı Dostu Mod" değiştiğinde
//      tüm uygulamanın tema ve yazı ölçeğini (TextScaler) canlı olarak yeniler.
//   4. 4 işlevsel ekran arasında alt gezinme çubuğu (NavigationBar) ile geçiş yapar.
// Neden böyle yaptık?: IndexedStack yerine seçili ekranı + ortak veriSurumu
// sayacını kullanmak hem bellek dostudur hem de bir ekranda yapılan CRUD
// işleminin diğer ekranlara anında yansımasını garanti eder.
// ============================================================================

import 'package:flutter/material.dart';

import 'database/veritabani_yardimcisi.dart';
import 'screens/ayarlar_ekrani.dart';
import 'screens/bugun_ekrani.dart';
import 'screens/stok_ve_analiz_ekrani.dart';
import 'screens/tarayici_ve_ilaclar_ekrani.dart';
import 'services/ayarlar_servisi.dart';
import 'services/bildirim_servisi.dart';
import 'theme/uygulama_temasi.dart';

/// Uygulamanın başlangıç (main) fonksiyonu.
Future<void> main() async {
  // Asenkron eklentileri (SQLite, SharedPreferences, Bildirim) çağırmadan önce zorunludur
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Kullanıcı tercihlerini (Büyük Yazı Modu, gecikme süresi vb.) yükle
  await AyarlarServisi.ornek.baslat();

  // 2. Bildirim sistemini ve Türkiye saat dilimini hazırla
  await BildirimServisi.ornek.baslat();

  // 3. Uygulama telefonda ilk kez açılıyorsa kullanıcının boş ekran görmemesi için
  // gerçekçi örnek ilaç ve yan etki verilerini tek seferlik yükle
  if (!AyarlarServisi.ornek.ilkAcilisTamamlandi) {
    final mevcutlar = await VeritabaniYardimcisi.ornek.tumIlaclariGetir();
    if (mevcutlar.isEmpty) {
      await VeritabaniYardimcisi.ornek.demoVerileriYukle();
    }
    await AyarlarServisi.ornek.ilkAcilisiIsaretle();
  }

  runApp(const KutuTarayiciProUygulamasi());
}

/// Kök MaterialApp widget'ı. Erişilebilirlik modunu canlı olarak dinler.
class KutuTarayiciProUygulamasi extends StatelessWidget {
  const KutuTarayiciProUygulamasi({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AyarlarServisi.ornek.buyukYaziModuDinleyici,
      builder: (context, buyukYaziModu, _) {
        return MaterialApp(
          title: 'KutuTarayıcı Pro',
          debugShowCheckedModeBanner: false,
          theme: UygulamaTemasi.olustur(buyukYaziModu: buyukYaziModu),
          // Yaşlı Dostu Mod açıldığında tüm uygulama metinleri %22 büyütülür
          builder: (context, child) {
            final medya = MediaQuery.of(context);
            return MediaQuery(
              data: medya.copyWith(
                textScaler: buyukYaziModu
                    ? const TextScaler.linear(1.22)
                    : medya.textScaler,
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const AnaIskeletEkrani(),
        );
      },
    );
  }
}

/// 4 işlevsel ekran arasında geçişi ve ortak veri yenilemesini yöneten ana iskelet.
class AnaIskeletEkrani extends StatefulWidget {
  const AnaIskeletEkrani({super.key});

  @override
  State<AnaIskeletEkrani> createState() => _AnaIskeletEkraniState();
}

class _AnaIskeletEkraniState extends State<AnaIskeletEkrani> {
  /// Seçili alt sekme indeksi (0: Bugün, 1: Tarayıcı & İlaçlar, 2: Stok & Yan Etki, 3: Ayarlar).
  int _seciliSekme = 0;

  /// Herhangi bir ekranda veri değiştiğinde artırılır; böylece diğer ekranlar da yenilenir.
  int _veriSurumu = 0;

  void _veriDegisti() {
    setState(() {
      _veriSurumu++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ekranlar = <Widget>[
      BugunEkrani(
        veriSurumu: _veriSurumu,
        onVeriDegisti: _veriDegisti,
        onIlacEkleyeGit: () => setState(() => _seciliSekme = 1),
      ),
      TarayiciVeIlaclarEkrani(
        veriSurumu: _veriSurumu,
        onVeriDegisti: _veriDegisti,
      ),
      StokVeAnalizEkrani(
        veriSurumu: _veriSurumu,
        onVeriDegisti: _veriDegisti,
      ),
      AyarlarEkrani(
        onVeriDegisti: _veriDegisti,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _seciliSekme,
        children: ekranlar,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seciliSekme,
        onDestinationSelected: (yeniIndeks) {
          setState(() => _seciliSekme = yeniIndeks);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'Bugün',
          ),
          NavigationDestination(
            icon: Icon(Icons.document_scanner_outlined),
            selectedIcon: Icon(Icons.document_scanner_rounded),
            label: 'Tara & İlaç',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Stok & Not',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}
