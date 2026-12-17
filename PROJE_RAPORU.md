# ATATÜRK ÜNİVERSİTESİ BİLGİSAYAR MÜHENDİSLİĞİ
## 2026-2027 GÜZ DÖNEMİ — MOBİL PROGRAMLAMA DERSİ DÖNEM PROJESİ RAPORU

- **Proje Adı:** KutuTarayıcı Pro (Akıllı İlaç Kutusu Tarama, Doz, Stok ve Etkileşim Takip Uygulaması)
- **Sunum / Teslim Tarihi:** 24.12.2026 Perşembe (09:00–12:00, E6 Dersliği)
- **Değerlendirmeyi Yapan Öğretim Elemanları:** Arş. Gör. Satuk Buğrahan Öztürk, Arş. Gör. Mustafa Kaya
- **Grup Üyeleri:**
  - **1. Üye (Veri, İş Mantığı & Donanım Servisleri):** `[Ad Soyad - Öğrenci No]`
  - **2. Üye (Arayüz, Ekranlar & Kullanıcı Deneyimi):** `[Ad Soyad - Öğrenci No]`

---

## 1. Proje Konusu, Amacı ve Çözdüğü Problem

Kronik rahatsızlığı bulunan bireyler ve özellikle ileri yaştaki hastalar her gün birden fazla ilacı farklı saatlerde (aç/tok koşullarına uyarak) kullanmak zorundadır. Uygulamada sıkça karşılaşılan gerçek hayat problemleri şunlardır:
1. İlaç kutularındaki küçük yazıların okunamaması ve manuel ilaç girişinin zorluğu,
2. Birden fazla ilacın birlikte kullanılması durumunda **tehlikeli etken madde etkileşimlerinin** (ör. kan sulandırıcı + NSAİİ ağrı kesici) veya **aynı saatte aç/tok çakışmalarının** fark edilememesi,
3. İlaçların saatinde içilmesinin unutulması ya da kutudaki son hapların aniden bitip hastanın ilaçsız kalması,
4. Son Kullanma Tarihi (SKT) geçmiş ilaçların fark edilmeden kullanılması ve doktor kontrolünde yaşanan yan etkilerin unutulması.

**KutuTarayıcı Pro**, bu sorunlara tamamen cihaz içinde (internetsiz) çalışan, kamera ile kutu üzerindeki yazıyı okuyup otomatik form dolduran, anlık etkileşim/çakışma uyarısı veren, stok ve SKT takibi yapan ve yaşlı dostu sesli okuma + büyük yazı modu sunan bütüncül bir mobil çözüm geliştirmiştir.

---

## 2. Hedef Kullanıcı

- **Birincil Hedef Kitle:** Birden fazla düzenli ilaç veya takviye kullanan **kronik hastalar** (tansiyon, kalp, tiroid, diyabet vb.) ve **ileri yaştaki (60+) bireyler**.
- **İkincil Hedef Kitle:** Yaşlı yakınlarının ilaç düzenini ve yan etki geçmişini takip eden **aile bireyleri / bakıcılar** ve muayene sırasında hastanın güncel ilaç listesini hızlıca görmek isteyen **hekimler**.

---

## 3. Temel Özellikler ve Mobil Cihaz Özelliklerinin Kullanımı

Uygulama **4 işlevsel ekrandan** oluşmaktadır:
1. **Bugün / Günlük Doz Takvimi (`bugun_ekrani.dart`):** Günlük ilerleme yüzdesi, saat sırasına göre doz kartları, *İçildi* (stoğu otomatik 1 düşürür), *15 dk Ertele* ve *Sesli Oku* aksiyonları.
2. **Kutu Tarayıcı & İlaçlarım CRUD (`tarayici_ve_ilaclar_ekrani.dart`):** Kamera/Galeri OCR taraması, Regex ile otomatik alan doldurma, arama/filtreleme ve tam ilaç CRUD (ekleme, listeleme, güncelleme, silme, aktif/pasif yapma).
3. **Stok, SKT & Yan Etki Günlüğü (`stok_ve_analiz_ekrani.dart`):** Görsel stok çubukları, tahmini bitiş günü, son 3 tablette kırmızı eczane uyarısı, tek dokunuşla *+ Kutu* stok yenileme, SKT uyarıları, Yan Etki Günlüğü tam CRUD ve Doktor/Bakıcı Özet Raporu paylaşımı.
4. **Erişilebilirlik & Ayarlar (`ayarlar_ekrani.dart`):** Yaşlı Dostu Büyük Yazı Modu, gecikme/erteleme süresi seçimi (5/10/15/30 dk), hasta ve acil bakıcı bilgileri, canlı demo için 5 saniyelik test bildirimi ve TTS testi.

### Kullanılan Mobil Cihaz (Donanım / Sistem) Özellikleri
- **Kamera & Galeri + Cihaz İçi OCR:** `image_picker` ve `google_mlkit_text_recognition` ile ilaç kutusu fotoğrafından internetsiz metin okuma.
- **Yerel Bildirimler & Titreşim (Vibration / Haptics):** `flutter_local_notifications` + `timezone` ile günlük doz alarmları, gecikme toleranslı titreşimli erteleme bildirimi ve kritik stok bildirimi; `HapticFeedback` ile dokunsal geri bildirim.
- **Sesli Okuma (Text-to-Speech / Hoparlör):** `flutter_tts` ile Türkçe (`tr-TR`) yavaş ve net doz seslendirme.
- **Sistem Paylaşım Menüsü:** `share_plus` ile Doktor/Acil Bakıcı Özet Raporunu WhatsApp, SMS veya e-posta üzerinden paylaşma.

---

## 4. Kullanılan Teknolojiler

| Katman | Teknoloji / Paket | Kullanım Amacı |
| :--- | :--- | :--- |
| **Geliştirme Çatısı** | Flutter 3.27.4 (Dart 3) | Tek kod tabanıyla modern Material 3 Android uygulaması |
| **Yerel Veritabanı** | SQLite (`sqflite` + `path`) | İlaçlar, günlük doz geçmişi ve yan etki kayıtları |
| **Ayarlar Deposu** | `shared_preferences` | Büyük Yazı Modu, gecikme süresi, hasta/bakıcı bilgileri |
| **Kamera & OCR** | `image_picker`, `google_mlkit_text_recognition` | İlaç kutusu fotoğrafı çekme ve cihaz içi metin tanıma |
| **Bildirim & Saat** | `flutter_local_notifications`, `timezone` | Zamanlanmış günlük/erteleme alarmları ve titreşim |
| **Erişilebilirlik** | `flutter_tts` | Türkçe sesli okuma (yaşlı/görme zorluğu desteği) |
| **Paylaşım & Tarih** | `share_plus`, `intl` | Doktor özet raporu paylaşımı ve tarih biçimlendirme |
| **CI/CD & APK Derleme** | GitHub Actions (`build_apk.yml`) | Otomatik `flutter analyze`, `flutter test` ve APK üretimi |

---

## 5. Veri Saklama Yapısı

Veriler tamamen kullanıcının cihazında yerel olarak **SQLite (`kutu_tarayici_pro.db`)** veritabanında 3 ilişkisel tabloda ve kullanıcı tercihleri **SharedPreferences** içinde saklanmaktadır:

1. **`ilaclar` Tablosu:** `id` (PK), `ilac_adi`, `etken_madde`, `doz_miktari`, `kullanim_kosulu`, `kullanim_saatleri` (virgülle ayrılmış saat listesi), `toplam_tablet`, `kalan_tablet`, `skt_tarihi` (ISO-8601), `notlar`, `aktif_mi`, `olusturulma_tarihi`.
2. **`doz_kayitlari` Tablosu:** `id` (PK), `ilac_id` (FK -> `ilaclar.id`), `tarih` (`YYYY-AA-GG`), `planlanan_saat`, `durum` (`icildi` / `ertelendi` / `bekliyor`), `islem_zamani`. `(ilac_id, tarih, planlanan_saat)` üçlüsü üzerinde `UNIQUE` kısıtı ile mükerrer kayıt engellenir.
3. **`yan_etkiler` Tablosu:** `id` (PK), `ilac_id`, `ilac_adi`, `belirti`, `siddet` (1–5), `aciklama`, `tarih`.

Tüm CRUD işlemleri Singleton tasarım desenine sahip `lib/database/veritabani_yardimcisi.dart` sınıfı üzerinden yönetilir.

---

## 6. Özgün ve Yaratıcı Özellikler

Proje, yönergede istenen en az 3 özgün özellik şartını aşarak **7 yaratıcı iş akışı** sunmaktadır:
1. **OCR + Regex + Bulanık Eşleştirme ile Akıllı Kutu Ayrıştırma (`ocr_ayristirma_servisi.dart`):** Kutu fotoğrafından okunan ham metni Regex ve **Levenshtein yakın eşleştirme** (`PAR0L` → `Parol`, `ARVFLES` → `Arveles`, `20 tb`, `500\nmg`) ile işler; ayrıca elle yazarken otomatik tamamlama önerileri sunar.
2. **Offline Türkiye İlaç Bilgi Bankası & Akıllı Dijital Prospektüs (`turkiye_ilac_bilgi_bankasi.dart`, `ilac_detay_ekrani.dart`):** Sağlık Bakanlığı İTS API'si halka açık olmadığı için uygulama içine gömülü **90+ temel ilaç / 200+ marka ve alternatif ad** içeren çevrimdışı bilgi bankası eklendi. Kutu okutulduğunda veya listeden ilaca dokunulduğunda *etken madde, ne işe yarar, aç/tok, alım şekli, önerilen saatler, günlük maks. doz, doz atlanırsa, besin/alkol etkileşimi, araç kullanımı rozeti, hamilelik/emzirme notu, kimler dikkat etmeli, yaygın yan etkiler ve saklama koşulu* otomatik açılır ve **tek tuşla sesli (TTS)** dinlenebilir.
3. **Anlık Yerel İlaç Etkileşim & Aç/Tok Çakışma Motoru (`etkilesim_motoru.dart`):** İnternet gerektirmeyen yerel kural motoru ile yeni ilaç eklenirken kan sulandırıcı + NSAİİ ağrı kesici, tiroid + mineral emilim etkileşimi, parasetamol çift kullanım riski, aynı saatteki Aç/Tok çakışmaları ve geçmiş SKT durumları anında tespit edilip kırmızı/turuncu kartlarla uyarılır.
4. **Akıllı Stok Takibi & Son 3 Tablet Eczane Uyarısı:** Her "İçildi" işaretinde stok 1 düşer, kalan gün tahmin edilir; son 3 tablete inildiğinde anında *"Eczaneye gitme zamanı"* bildirimi gönderilir.
5. **Gecikme Toleranslı Titreşimli Bildirim (`bildirim_servisi.dart`):** İlaç ertelendiğinde kullanıcının belirlediği süre (varsayılan 15 dk) sonra özel titreşim deseniyle (`[0, 400, 200, 400] ms`) tekrar uyarı verir.
6. **Yaşlı Dostu Erişilebilirlik Paketi (Büyük Yazı Modu + Türkçe TTS):** Tek anahtarla tüm arayüzdeki metinleri %22 büyüten ve yüksek kontrastlı temaya geçen mod + her dozu, tüm günü veya prospektüs özetini Türkçe sesli okuma.
7. **Tek Tıkla Doktor / Acil Bakıcı Özet Raporu (`rapor_paylasim_servisi.dart`):** Aktif ilaçlar, kritik stok/SKT uyarıları, yan etki günlüğü ve acil bakıcı telefonunu derleyip tek dokunuşla paylaşır.

---

## 7. Yapay Zeka Kullanım Açıklaması

Ders yönergesine uygun olarak proje geliştirme sürecinde yapay zeka desteğinin kapsamı aşağıda şeffaf biçimde belirtilmiştir:

- **Yapay Zekayı Hangi Amaçla Kullandık?:**
  - Proje mimarisinin 2 kişilik görev dağılımına uygun modüllere ayrılması,
  - Flutter paketlerinin (ML Kit OCR, SQLite, `flutter_local_notifications` v18 + `timezone`) güncel sürümleri ve Android Gradle *Core Library Desugaring* yapılandırmasının araştırılması,
  - Arayüz bileşenleri (Material 3 kartlar, formlar) ve birim test şablonları için ilk kod taslaklarının oluşturulması,
  - Türkçe kod yorumlarının ve teknik dokümantasyonun düzenlenmesi.
- **Hangi Çıktıları Doğrudan Kullandık?:**
  - Temel Flutter widget iskeletleri, standart SQLite `CREATE TABLE` sorgu taslakları ve GitHub Actions YAML iş akışı şablonu.
- **Hangi Bölümleri Kendimiz Geliştirdik / Özelleştirdik ve Doğruladık?:**
  - Türkiye'deki ilaç kutusu formatlarına özel **OCR Regex desenleri** (SKT/EXP `AA/YYYY`, `GG.AA.YYYY`, `mg/mcg/IU`, `Film Kaplı Tablet` ayrıştırmaları),
  - Türkiye'de yaygın kullanılan ilaçlara (Coraspin, Arveles, Majezik, Parol, Levotiron, Ferro vb.) göre oluşturulan **yerel etkileşim ve 30 dk içi Aç/Tok çakışma kural motoru**,
  - Android 14+ cihazlarda `SCHEDULE_EXACT_ALARM` izni kapalı olduğunda uygulamanın çökmesini önleyen **`exactAllowWhileIdle` -> `inexactAllowWhileIdle` geri dönüş (fallback)** bildirim mekanizması,
  - GitHub Actions derleme sırasında karşılaşılan gerçek uyumluluk sorunlarının giderilmesi (`flutter_tts` 4.2.5'in `compileSdk 36` / `minSdk 24` ve Kotlin K2 `FileAnalysisException` hatası nedeniyle kararlı `4.2.2` sürümüne sabitlenmesi, `AGP 8.7.3`, `Gradle 8.9`, `Kotlin 2.1.20` ve `NDK 27.0.12077973` yapılandırması),
  - Gerçek telefon testi sonrasında kamera OCR'ın yalnızca ilaç adını alması üzerine çevrimdışı **Türkiye İlaç Bilgi Bankası**, **Levenshtein bulanık eşleştirme** ve **Akıllı Dijital Prospektüs** ekranının eklenmesi,
  - Tüm kodun satır satır incelenmesi, Türkçe alan/fonksiyon isimlendirmesi, birim testlerin (`ocr_ayristirma_test.dart`, `etkilesim_motoru_test.dart`) doğrulanması ve gerçek Android cihaz üzerinde APK testleri.

---

## 8. Grup Üyelerinin Katkıları

Proje kaynak kodları 2 kişilik görev dağılımına göre açıkça ayrılmıştır:

| Grup Üyesi | Sorumluluk Alanı | Geliştirdiği / Sorumlu Olduğu Dosyalar |
| :--- | :--- | :--- |
| **1. Üye:** `[Ad Soyad]` | **Veri, İş Mantığı & Donanım Servisleri (Backend & Logic)** | `lib/models/*`, `lib/data/turkiye_ilac_bilgi_bankasi.dart`, `lib/database/veritabani_yardimcisi.dart`, `lib/services/*` (OCR+Regex, Etkileşim Motoru, Bildirim, TTS, Ayarlar, Rapor), `test/*`, `.github/workflows/build_apk.yml` |
| **2. Üye:** `[Ad Soyad]` | **Arayüz, Ekranlar & Kullanıcı Deneyimi (Frontend & UX)** | `lib/theme/uygulama_temasi.dart`, `lib/widgets/*`, `lib/screens/*` (4 ana ekran + `ilac_detay_ekrani.dart`), `lib/main.dart`, form doğrulamaları, yaşlı dostu erişilebilirlik ve APK saha testleri |
