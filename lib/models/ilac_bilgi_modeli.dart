// ============================================================================
// Dosya: lib/models/ilac_bilgi_modeli.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Uygulama içi "Türkiye İlaç Bilgi Bankası"ndaki her bir ilacın hastaya
// yönelik kapsamlı prospektüs özetini temsil eden veri modelidir.
// Neden böyle yaptık?: Türkiye'de Sağlık Bakanlığı İTS API'si halka açık
// olmadığı için kamera OCR ile ilacın adını tanıdığında (veya kullanıcı elle
// yazdığında) internetsiz ve anında tüm temel prospektüs bilgilerini gösterebilmek
// için yapılandırılmış, okunaklı bir model tasarladık.
// ============================================================================

/// Araç ve makine kullanımı açısından ilacın güvenlik düzeyi.
enum AracKullanimDurumu {
  /// Bilinen uyku hali / dikkat dağınıklığı etkisi yoktur.
  guvenli,

  /// Baş dönmesi veya hafif uyku yapabilir; araç kullanırken dikkat edilmelidir.
  dikkatliOlun,

  /// Belirgin uyku hali / refleks yavaşlaması yapabilir; araç kullanımı önerilmez.
  onerilmez,
}

/// Bir ilacın bilgi bankasındaki tüm hasta bilgilendirme (prospektüs özeti) alanları.
class IlacBilgiModeli {
  /// İlacın Türkiye'deki standart ticari adı (ör: "Parol", "Arveles").
  final String ilacAdi;

  /// OCR veya elle aramada eşleşecek alternatif yazımlar / kısa adlar / marka varyantları.
  final List<String> alternatifAdlar;

  /// İlacın ana tedavi grubu (ör: "Ağrı Kesici & Ateş Düşürücü", "Antibiyotik").
  final String kategori;

  /// İlacın etken maddesi (ör: "Parasetamol", "Deksketoprofen").
  final String etkenMadde;

  /// Kutudan mg okunamadığında kullanılacak standart doz (ör: "500 mg").
  final String varsayilanDoz;

  /// İlacın farmasötik formu (ör: "Film Kaplı Tablet", "Kapsül", "Saşe").
  final String form;

  /// Kutudan adet okunamadığında kullanılacak standart kutu içi adet (ör: 20, 30).
  final int varsayilanTabletAdedi;

  /// Reçete durumu (ör: "Reçeteli", "Reçetesiz", "Takviye Edici Gıda").
  final String receteTuru;

  /// Hastanın anlayacağı sade Türkçe ile ilacın ne işe yaradığı.
  final String neIseYarar;

  /// Önerilen kullanım koşulu: "Aç Karnına", "Tok Karnına" veya "Fark Etmez".
  final String kullanimKosulu;

  /// İlacın ağızdan nasıl alınması gerektiği (ör: "Bol su ile çiğnemeden yutunuz.").
  final String nasilAlinir;

  /// Önerilen örnek günlük saatler (ör: ["09:00", "21:00"]).
  final List<String> onerilenSaatler;

  /// 24 saat içinde aşılmaması gereken genel üst sınır bilgisi.
  final String gunlukMaksDoz;

  /// Bir doz unutulursa hastanın ne yapması gerektiği.
  final String dozAtlanirsa;

  /// Besin, süt ürünleri, greyfurt, kafein veya alkol ile önemli etkileşim uyarısı.
  final String besinAlkolUyarisi;

  /// Araç ve makine kullanımına etkisi.
  final AracKullanimDurumu aracKullanimi;

  /// Hamilelik ve emzirme dönemi için genel bilgilendirme notu.
  final String hamilelikEmzirme;

  /// Kimlerin kullanmadan önce mutlaka doktora danışması gerektiği.
  final String kimlerDikkatEtmeli;

  /// En sık bildirilen olası yan etkiler listesi.
  final List<String> yayginYanEtkiler;

  /// İlacın evde nasıl saklanması gerektiği.
  final String saklamaKosulu;

  /// İlaç formundaki "Kullanım Notu" alanına otomatik aktarılacak kısa özet not.
  final String kisaNot;

  const IlacBilgiModeli({
    required this.ilacAdi,
    this.alternatifAdlar = const [],
    required this.kategori,
    required this.etkenMadde,
    required this.varsayilanDoz,
    this.form = 'Tablet',
    required this.varsayilanTabletAdedi,
    this.receteTuru = 'Reçeteli',
    required this.neIseYarar,
    required this.kullanimKosulu,
    this.nasilAlinir = 'Bir bardak bol su ile çiğnemeden yutunuz.',
    required this.onerilenSaatler,
    required this.gunlukMaksDoz,
    this.dozAtlanirsa =
        'Hatırladığınızda alınız. Sonraki doza çok yaklaştıysanız unutulan dozu atlayınız; asla çift doz almayınız.',
    this.besinAlkolUyarisi =
        'Alkol ile birlikte kullanılması önerilmez. Özel bir besin kısıtlaması yoksa doktorunuzun önerdiği düzende alınız.',
    this.aracKullanimi = AracKullanimDurumu.guvenli,
    this.hamilelikEmzirme =
        'Hamilelik ve emzirme döneminde yalnızca doktorunuzun onayı ile kullanınız.',
    required this.kimlerDikkatEtmeli,
    required this.yayginYanEtkiler,
    this.saklamaKosulu =
        '25°C altındaki oda sıcaklığında, ışıktan ve nemden uzak, çocukların ulaşamayacağı yerde saklayınız.',
    required this.kisaNot,
  });

  /// Araç kullanımı durumunu arayüzde gösterilecek kısa Türkçe etikete çevirir.
  String get aracKullanimiEtiketi {
    switch (aracKullanimi) {
      case AracKullanimDurumu.guvenli:
        return 'Araç kullanımına uygun';
      case AracKullanimDurumu.dikkatliOlun:
        return 'Araç kullanırken dikkatli olun';
      case AracKullanimDurumu.onerilmez:
        return 'Uyku yapabilir — araç önerilmez';
    }
  }
}
