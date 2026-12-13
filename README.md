# KutuTarayıcı Pro

**Atatürk Üniversitesi Bilgisayar Mühendisliği — 2026-2027 Güz Dönemi Mobil Programlama Dönem Projesi**

Yaşlılar ve kronik hastalar için geliştirilmiş; **cihaz içi OCR + Regex ilaç kutusu tarama**, **yerel ilaç etkileşimi & aç/tok çakışma uyarı motoru**, **akıllı stok & SKT takibi**, **gecikme toleranslı titreşimli bildirimler**, **Türkçe sesli okuma (TTS)** ve **Doktor/Bakıcı Özet Raporu paylaşımı** sunan Flutter mobil uygulamasıdır.

---

## Özellikler (4 İşlevsel Ekran)

1. **Bugün / Günlük Doz Takvimi (`lib/screens/bugun_ekrani.dart`)**
   - Günlük ilerleme özeti, saat sırasına göre doz kartları
   - **İçtim** (SQLite doz kaydı + otomatik stok düşümü + son 3 tablette eczane bildirimi)
   - **Ertele** (gecikme toleranslı titreşimli tekrar bildirim)
   - **Sesli Oku** (`flutter_tts` ile Türkçe doz ve gün özeti okuma)
2. **Kutu Tarayıcı & İlaçlarım (`lib/screens/tarayici_ve_ilaclar_ekrani.dart`)**
   - Kamera veya galeriden **Google ML Kit OCR** ile metin okuma + **Regex** ile ilaç adı, doz (`mg/mcg/IU`), tablet adedi ve SKT ayrıştırma
   - **Anlık İlaç Etkileşim & Aç/Tok Çakışma Motoru** (Kan sulandırıcı + NSAİİ, Tiroid + Mineral, Parasetamol tekrarı, 30 dk içi Aç/Tok çakışması, geçmiş SKT kontrolü)
   - Tam İlaç CRUD (Ekleme, Listeleme, Arama/Filtreleme, Güncelleme, Silme)
3. **Stok, SKT & Yan Etki Günlüğü (`lib/screens/stok_ve_analiz_ekrani.dart`)**
   - Kalan tablet ilerleme çubuğu, tahmini bitiş günü, son 3 tablette **"Eczaneye gitme zamanı"** uyarısı ve tek tıkla **+ Kutu** yenileme
   - Yan Etki Günlüğü tam CRUD (1–5 şiddet derecesi, hızlı belirti seçimi)
   - **Doktor / Acil Bakıcı Özet Raporu** önizleme ve `share_plus` ile paylaşma
4. **Erişilebilirlik & Ayarlar (`lib/screens/ayarlar_ekrani.dart`)**
   - Tek dokunuşla **Büyük Yazı / Yaşlı Dostu Mod** (yüksek kontrast + %22 büyük yazı)
   - Gecikme/erteleme süresi seçimi (5 / 10 / 15 / 30 dk)
   - Hasta ve Acil Bakıcı bilgileri kaydı
   - Canlı demo araçları (**5 sn Test Bildirimi**, **TTS Testi**, **Demo Veri Yükle**)

---

## 2 Kişilik Rol Dağılımı ve Klasör Mimarisi

```text
lib/
├── main.dart                                # Ortak giriş noktası ve 4 sekmeli ana iskelet
├── models/                                  # [1. Kişi] Veri modelleri (İlaç, Doz, Yan Etki, Uyarı)
├── database/
│   └── veritabani_yardimcisi.dart           # [1. Kişi] SQLite (sqflite) tabloları ve CRUD
├── services/                                # [1. Kişi] OCR+Regex, Etkileşim Motoru, Bildirim, TTS, Rapor, Ayarlar
├── theme/
│   └── uygulama_temasi.dart                 # [2. Kişi] Normal ve Yaşlı Dostu (Büyük Yazı) tema
├── widgets/                                 # [2. Kişi] İlaç & Yan Etki CRUD formları, Uyarı kartı
└── screens/                                 # [2. Kişi] 4 işlevsel ekran
test/                                        # OCR Regex ve Etkileşim Motoru birim testleri
.github/workflows/build_apk.yml              # Otomatik analiz + test + Android APK derleme
```

---

## GitHub Actions Üzerinden Hazır APK İndirme

Bilgisayarınızda Flutter veya Android Studio kurulu olmasa bile bu repo GitHub'a yüklendiğinde `.github/workflows/build_apk.yml` otomatik çalışır:
1. GitHub deposunda **Actions** sekmesine girin.
2. En son yeşil tikli **Android APK Otomatik Derleme** koşusuna tıklayın.
3. Sayfanın altındaki **Artifacts** bölümünden **`KutuTarayiciPro-Android-APK`** dosyasını indirin, zip içinden `app-release.apk` dosyasını çıkarıp Android telefonunuza kurun.

## Yerel Geliştirme (Flutter Kurulu Bilgisayarda)

```bash
flutter pub get
flutter analyze
flutter test
flutter run
# Release APK üretmek için:
flutter build apk --release
```

## Proje Dokümanları
- [PROJE_RAPORU.md](PROJE_RAPORU.md) — Ders yönergesindeki 8 başlığı kapsayan kısa proje raporu
- [SUNUM_REHBERI.md](SUNUM_REHBERI.md) — 24 Aralık canlı sunum ve demo savunma rehberi
