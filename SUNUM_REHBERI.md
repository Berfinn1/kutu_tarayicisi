# KutuTarayıcı Pro — Canlı Sunum, Demo ve Savunma Rehberi

**Sunum Tarihi:** 24.12.2026 Perşembe, 09:00–12:00 (E6 Dersliği)  
**Değerlendiriciler:** Arş. Gör. Satuk Buğrahan Öztürk, Arş. Gör. Mustafa Kaya  

Bu rehber, sunumdan önce 20 dakika göz atarak projedeki her teknik kararı özgüvenle savunabilmeniz ve 5 dakikalık canlı demoda tam puan almanız için hazırlanmıştır.

---

## 1. Sunuma Gelmeden Önce Hazırlık Listesi
1. GitHub Actions'tan indirdiğiniz **`app-release.apk`** dosyasını Android telefonunuza kurun.
2. Yanınızda sınıfa **gerçek bir ilaç kutusu** (ör: Parol, Majezik veya Arveles) getirin; ayrıca yedeğiniz olsun diye telefon galerisinde net çekilmiş 1 ilaç kutusu fotoğrafı bulundurun.
3. Uygulama ilk açıldığında **4 örnek ilacı** (Coraspin [stok: 3], Levotiron [Aç 07:30], Parol, Devit-3 [SKT 18 gün]) otomatik yükler — sunumdan önce stokların tam demo hâlinde olduğundan emin olun (gerekirse *Ayarlar -> Örnek Demo İlaçları Yükle* kullanabilirsiniz).
4. Telefonun sesini açın (Türkçe **Sesli Oku / TTS** demosu için) ve **Bildirim İzni**nin açık olduğunu doğrulayın.

---

## 2. 5 Dakikalık "Tam Puan" Canlı Demo Akışı

### Adım 1 — Problem ve Giriş (30 sn)
> *"Kronik hastalar ve yaşlılar birden fazla ilacı farklı aç/tok saatlerinde kullanıyor. Kutu yazıları küçük olduğu için giriş zor, etkileşen ilaçlar fark edilmiyor ve son hap bitince hasta ilaçsız kalıyor. KutuTarayıcı Pro bunu tamamen internetsiz çözüyor."*

### Adım 2 — Ekran 1: Bugün Takvimi + Stok Uyarısı + TTS + Erteleme (60 sn)
1. **Bugün** sekmesinde günlük ilerleme çubuğunu gösterin.
2. **Coraspin (100 mg)** kartında **Sesli Oku** (hoparlör) butonuna basın -> Telefon Türkçe seslendirsin.
3. **Coraspin** kartında **İçtim** butonuna basın -> Stok `3`'ten `2`'ye düşer ve anında kırmızı **"Eczaneye gitme zamanı!"** bildirimi + uyarı barı çıkar!
4. **Parol** kartında **15 dk** (Ertele) butonuna basın -> Gecikme toleranslı titreşimli bildirim kurulduğunu gösterin.

### Adım 3 — Ekran 2: OCR + Dijital Prospektüs + Anlık İlaç Etkileşim Şovu! (90 sn)
1. **Tara & İlaç** sekmesine geçin.
2. Yanınızdaki gerçek ilaç kutusunun ön yüzünü **Kameradan Tara** ile okutun (sınıfta ışık loşsa **Örnek Kutu Metniyle OCR & Etkileşim Test Et** butonuna basın!).
3. **1. ETKİLEYİCİ AN (Akıllı Prospektüs):** Kutu okunur okunmaz **İlaç Bilgi Kartı** açılır — *ne işe yarar, aç/tok, maks. doz, araç kullanımı, besin/alkol uyarısı, yan etkiler, saklama koşulu* hepsi otomatik gelir! **Bilgileri Sesli Dinle**'ye basıp 2 saniye dinletin, ardından **"Bu Bilgilerle İlaçlarıma Ekle"** deyin.
4. **2. ETKİLEYİCİ AN (Anlık Etkileşim):** Form tüm alanlarla dolu açılır **VE ANINDA KIRMIZI UYARI ÇIKAR:**
   > **`İLAÇ ETKİLEŞİMİ: Kan Sulandırıcı + Ağrı Kesici (NSAİİ) Riski (Coraspin)`**
5. Ayrıca kullanım koşulunu **Aç Karnına** ve saati **09:00** yaparsanız aynı anda **Aç/Tok Saat Çakışması** uyarısını da canlı gösterebilirsiniz!
6. İlacı kaydedip listede bir ilaca dokunarak prospektüsünü açın, **Düzenle** ve **Sil** (CRUD) işlemlerini kısaca gösterin.

### Adım 4 — Ekran 3: Stok, SKT, Yan Etki Günlüğü & Doktor Raporu (60 sn)
1. **Stok & Not** sekmesinde kırmızı kritik stok kartında **+ Kutu** butonuna basıp stoğun yenilendiğini gösterin.
2. **Devit-3** üzerindeki yaklaşan SKT uyarısını gösterin.
3. **Yan Etki Günlüğü**nden hızlı bir belirti ekleyip düzenleyin.
4. Üstteki **Doktor / Acil Bakıcı Özet Raporu -> Önizle / Raporu Paylaş** ile WhatsApp/paylaşım menüsünün açıldığını gösterin.

### Adım 5 — Ekran 4: Yaşlı Dostu Mod & Canlı Bildirim Testi (60 sn)
1. **Ayarlar** sekmesine geçin.
2. **Büyük Yazı / Yaşlı Dostu Mod** anahtarını açın -> Tüm arayüzün anında yüksek kontrastlı ve %22 büyük hâle geldiğini gösterin.
3. **Test Bildirimi Gönder (5 sn sonra)** butonuna basın -> 5 saniye sonra telefon titreyip gerçek Android bildirimini göstersin!

---

## 3. Asistanların Sorabileceği Kritik Sorular ve Net Cevapları

### 1. Kişi (Veri, İş Mantığı & Donanım Servisleri) İçin Sorular

| Olası Soru | Kısa ve Net Cevap |
| :--- | :--- |
| **Veriler nerede ve nasıl saklanıyor?** | `sqflite` ile cihazda `kutu_tarayici_pro.db` SQLite dosyasında 3 tabloda (`ilaclar`, `doz_kayitlari`, `yan_etkiler`) saklanıyor. Ayarlar (Büyük Yazı Modu, gecikme süresi, bakıcı tel) ise `shared_preferences` içinde tutuluyor. |
| **İlaç ekle / sil / güncelle hangi fonksiyonlarla çalışıyor?** | `lib/database/veritabani_yardimcisi.dart` dosyasındaki Singleton `VeritabaniYardimcisi.ornek` üzerinden `ilacEkle()`, `tumIlaclariGetir()`, `ilacGuncelle()`, `ilacSil()` ve yan etkiler için `yanEtkiEkle()`, `yanEtkiGuncelle()`, `yanEtkiSil()` fonksiyonları çalışır. |
| **OCR internet gerektiriyor mu? Metni nasıl ayrıştırıyorsunuz?** | Hayır, `google_mlkit_text_recognition` tamamen cihaz içinde (offline) çalışır. Okunan ham metin `ocr_ayristirma_servisi.dart` içinde Regex + `turkiye_ilac_bilgi_bankasi.dart` **Levenshtein bulanık eşleştirme** (`PAR0L` → `Parol`) ile eşleştirilir ve tüm prospektüs bilgileri otomatik doldurulur. |
| **Neden barkod/İTS yerine OCR + yerel bilgi bankası kullandınız?** | İTS karekodu içinde ilaç adı değil yalnızca sayısal GTIN kodu bulunur ve Sağlık Bakanlığı İTS API'si halka açık değildir. Aynı ilacın 20'lik ve 30'luk kutusunun barkodu bile farklı olduğundan OCR ile kutu adını okuyup yerel bilgi bankasından eşleştirmek hem tüm kutu boylarında hem de internetsiz %100 çalışır. |
| **İlaç etkileşim motoru nasıl çalışıyor?** | `lib/services/etkilesim_motoru.dart` içindeki `EtkilesimMotoru.analizEt()` fonksiyonu, aday ilacın adı ve etken maddesini mevcut aktif ilaçlarla kıyaslar (Kan sulandırıcı+NSAİİ, Tiroid+Mineral, Çift Parasetamol), aynı zamanda 30 dakika içindeki Aç/Tok çakışmalarını ve SKT'yi denetler. |
| **Geliştirme sırasında karşılaştığınız teknik bir zorluk oldu mu?** *(Çok güçlü savunma hikayesi!)* | Evet! 1) `flutter_local_notifications` v18 için Android `build.gradle`'da `coreLibraryDesugaringEnabled = true` açtık ve Android 14+ için `exactAllowWhileIdle` → `inexactAllowWhileIdle` fallback yazdık. 2) GitHub Actions APK derlemesinde `flutter_tts 4.2.5` paketi `compileSdk 36 / minSdk 24` istedi ve Kotlin K2 derleyicisinde `FileAnalysisException` verdi; `flutter_tts: 4.2.2`'ye sabitleyip `AGP 8.7.3`, `Gradle 8.9`, `Kotlin 2.1.20` ve `NDK 27.0.12077973` ile çözdük. 3) Gerçek telefon testinde OCR'ın yalnızca kutu adını aldığını görüp 90+ ilaçlık offline **Türkiye İlaç Bilgi Bankası** ve **Akıllı Prospektüs** ekranını ekledik. |

### 2. Kişi (Arayüz, Ekranlar & UX) İçin Sorular

| Olası Soru | Kısa ve Net Cevap |
| :--- | :--- |
| **Büyük Yazı / Yaşlı Dostu Mod tüm ekranları anında nasıl güncelliyor?** | `AyarlarServisi` içindeki `buyukYaziModuDinleyici` (`ValueNotifier<bool>`) değiştiğinde `lib/main.dart` içindeki `ValueListenableBuilder` tetiklenir; hem `UygulamaTemasi.olustur(buyukYaziModu: true)` yüksek kontrast temayı uygular hem de `MediaQuery` üzerinden `TextScaler.linear(1.22)` ile metinleri büyütür. |
| **İlaç ekleme formunda yanlış/boş veri girişini nasıl engelliyorsunuz?** | `lib/widgets/ilac_form_penceresi.dart` içinde Flutter `Form` ve `GlobalKey<FormState>` kullandık. İlaç adı boşsa, tablet sayısı 0 veya harfse, ya da hiç saat seçilmediyse kayıt engellenir. Ayrıca yüksek riskli etkileşim varsa kaydetmeden önce `AlertDialog` ile ikinci onay alınır. |
| **Bir ekranda ilaç silince veya "İçtim" deyince diğer ekranlar nasıl güncelleniyor?** | `main.dart` içindeki `AnaIskeletEkrani` ortak bir `_veriSurumu` sayacı tutuyor. Herhangi bir ekranda CRUD işlemi yapıldığında `onVeriDegisti()` çağrılır, sayaç artar ve diğer ekranlar `didUpdateWidget` üzerinden SQLite'tan güncel veriyi otomatik yeniler. |
| **Kamera izni verilmezse veya ışık kötüyse kullanıcı ne yapıyor?** | `TarayiciVeIlaclarEkrani` içinde hem Kameradan Tara hem Galeriden Seç hem de elle ekleme seçeneği mevcuttur; ayrıca `try/catch` ile hata mesajı kullanıcıya güvenli biçimde gösterilir. |
