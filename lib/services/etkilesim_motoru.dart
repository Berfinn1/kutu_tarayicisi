// ============================================================================
// Dosya: lib/services/etkilesim_motoru.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: KutuTarayıcı Pro'nun en özgün özelliklerinden biri olan "Yerel İlaç
// Etkileşim & Aç/Tok Çakışma Kontrol Motoru"dur.
// Neden böyle yaptık?: Harici bir API'ye bağımlı kalmadan tamamen cihaz içinde
// çalışan yerel bir kural tablosu tasarladık. Böylece kullanıcı yeni bir ilaç
// eklerken veya saat değiştirirken anında (milisaniyeler içinde ve internetsiz)
// ciddi etken madde etkileşimlerini, aynı etken madde tekrarını, aynı saatteki
// Aç/Tok çakışmalarını ve geçmiş SKT risklerini tespit edebiliyoruz.
// ============================================================================

import '../models/etkilesim_uyari_modeli.dart';
import '../models/ilac_modeli.dart';

/// İki ilaç grubu arasındaki klinik etkileşim kuralını tanımlayan yardımcı sınıf.
class _EtkilesimKurali {
  final String baslik;
  final String aciklama;
  final UyariSeviyesi seviye;
  final List<String> grupA;
  final List<String> grupB;

  const _EtkilesimKurali({
    required this.baslik,
    required this.aciklama,
    required this.seviye,
    required this.grupA,
    required this.grupB,
  });
}

/// İlaç etkileşimi, aynı etken madde tekrarı, aç/tok saat çakışması ve SKT kontrol motoru.
class EtkilesimMotoru {
  // Türkiye'de sık kullanılan ilaçlar ve etken maddeler için yerel kural tablosu
  static const List<String> _kanSulandiricilar = [
    'aspirin',
    'coraspin',
    'ecopirin',
    'asetilsalisilik',
    'coumadin',
    'varfarin',
    'plavix',
    'klopidogrel',
    'xarelto',
    'eliquis',
  ];

  static const List<String> _nsaiiAgriKesiciler = [
    'arveles',
    'deksketoprofen',
    'majezik',
    'flurbiprofen',
    'apranax',
    'naproksen',
    'nurofen',
    'advil',
    'ibuprofen',
    'dolorex',
    'voltaren',
    'diklofenak',
    'etol',
    'meloksikam',
  ];

  static const List<String> _tiroidIlaclari = [
    'levotiron',
    'euthyrox',
    'levotiroksin',
    'tiromel',
  ];

  static const List<String> _mineralTakviyeleri = [
    'demir',
    'ferro',
    'maltofer',
    'gyno-ferro',
    'kalsiyum',
    'calcimax',
    'magnezinc',
    'magnezyum',
    'magnorm',
  ];

  static const List<String> _parasetamolGrubu = [
    'parol',
    'minoset',
    'tylol',
    'parasetamol',
    'a-ferin',
    'katarin',
    'gripin',
    'calpol',
  ];

  static const List<String> _tansiyonAceArbGrubu = [
    'delix',
    'ramipril',
    'enalapril',
    'lisinopril',
    'valsartan',
    'diovan',
    'co-diovan',
    'losartan',
    'atacand',
  ];

  static const List<String> _kinolonTetrasiklinAntibiyotik = [
    'cipro',
    'siprofloksasin',
    'moksifloksasin',
    'avelox',
    'doksisiklin',
    'monodoks',
    'tetrasiklin',
  ];

  /// Kural listesi: Bir ilaç grupA'da, diğer ilaç grupB'de ise uyarı üretilir.
  static const List<_EtkilesimKurali> _kurallar = [
    _EtkilesimKurali(
      baslik: 'Kan Sulandırıcı + Ağrı Kesici (NSAİİ) Riski',
      aciklama:
          'Bu iki ilaç birlikte kullanıldığında mide tahrişi ve kanama riski artabilir. Doktor veya eczacı onayı olmadan birlikte almayınız.',
      seviye: UyariSeviyesi.yuksek,
      grupA: _kanSulandiricilar,
      grupB: _nsaiiAgriKesiciler,
    ),
    _EtkilesimKurali(
      baslik: 'Tiroid İlacı + Mineral Takviyesi Emilim Etkileşimi',
      aciklama:
          'Demir, kalsiyum veya magnezyum takviyeleri tiroid ilacının emilimini ciddi oranda azaltır. İki ilaç arasında en az 4 saat bırakmanız önerilir.',
      seviye: UyariSeviyesi.yuksek,
      grupA: _tiroidIlaclari,
      grupB: _mineralTakviyeleri,
    ),
    _EtkilesimKurali(
      baslik: 'Tansiyon İlacı + Ağrı Kesici (NSAİİ) Etkileşimi',
      aciklama:
          'NSAİİ grubu ağrı kesiciler tansiyon ilacının etkisini azaltabilir ve böbrek yükünü artırabilir. Düzenli birlikte kullanımda doktorunuza danışınız.',
      seviye: UyariSeviyesi.orta,
      grupA: _tansiyonAceArbGrubu,
      grupB: _nsaiiAgriKesiciler,
    ),
    _EtkilesimKurali(
      baslik: 'Antibiyotik + Mineral Takviyesi Emilim Uyarısı',
      aciklama:
          'Demir, kalsiyum veya magnezyum bu antibiyotiğin vücuda emilimini azaltabilir. Aralarında en az 2-3 saat bırakınız.',
      seviye: UyariSeviyesi.orta,
      grupA: _kinolonTetrasiklinAntibiyotik,
      grupB: _mineralTakviyeleri,
    ),
  ];

  /// Yeni eklenen veya güncellenen bir ilacı, kullanıcının mevcut aktif ilaçlarına
  /// karşı tüm kurallarla (Etkileşim + Çift Etken Madde + Aç/Tok + SKT) denetler.
  static List<EtkilesimUyariModeli> analizEt({
    required IlacModeli adayIlac,
    required List<IlacModeli> mevcutIlaclar,
  }) {
    final uyarilar = <EtkilesimUyariModeli>[];

    // 1. SKT (Son Kullanma Tarihi) Kontrolü
    if (adayIlac.sktGecmisMi) {
      uyarilar.add(
        const EtkilesimUyariModeli(
          baslik: 'Son Kullanma Tarihi Geçmiş İlaç!',
          aciklama:
              'Bu ilacın son kullanma tarihi dolmuştur. Kesinlikle kullanmayınız ve eczaneye danışarak imha ediniz.',
          seviye: UyariSeviyesi.yuksek,
          kategori: 'SKT Uyarısı',
        ),
      );
    } else if (adayIlac.sktYaklasiyorMu) {
      uyarilar.add(
        EtkilesimUyariModeli(
          baslik: 'SKT Yaklaşıyor (${adayIlac.sktKalanGun} gün kaldı)',
          aciklama:
              'Bu ilacın son kullanma tarihine 30 günden az kaldı. Kullanmadan önce tarihi tekrar kontrol ediniz.',
          seviye: UyariSeviyesi.orta,
          kategori: 'SKT Uyarısı',
        ),
      );
    }

    final adayMetin = _normalizeMetin(adayIlac);

    // 2. Mevcut aktif ilaçlarla tek tek karşılaştırma
    for (final mevcut in mevcutIlaclar) {
      // Düzenleme yaparken ilacı kendisiyle kıyaslamamak için ID kontrolü
      if (adayIlac.id != null && mevcut.id == adayIlac.id) continue;
      if (!mevcut.aktifMi) continue;

      final mevcutMetin = _normalizeMetin(mevcut);

      // 2a. Kural tablosundaki ilaç-ilaç etkileşimlerini kontrol et
      for (final kural in _kurallar) {
        final ciftEslesme1 =
            _gruptaVarMi(adayMetin, kural.grupA) &&
            _gruptaVarMi(mevcutMetin, kural.grupB);
        final ciftEslesme2 =
            _gruptaVarMi(adayMetin, kural.grupB) &&
            _gruptaVarMi(mevcutMetin, kural.grupA);

        if (ciftEslesme1 || ciftEslesme2) {
          uyarilar.add(
            EtkilesimUyariModeli(
              baslik: '${kural.baslik} (${mevcut.ilacAdi})',
              aciklama: kural.aciklama,
              seviye: kural.seviye,
              kategori: 'İlaç Etkileşimi',
              ilgiliIlacAdi: mevcut.ilacAdi,
            ),
          );
        }
      }

      // 2b. Aynı etken madde (Parasetamol) çift kullanım riski
      if (_gruptaVarMi(adayMetin, _parasetamolGrubu) &&
          _gruptaVarMi(mevcutMetin, _parasetamolGrubu)) {
        uyarilar.add(
          EtkilesimUyariModeli(
            baslik: 'Aynı Etken Madde (Parasetamol) Tekrarı: ${mevcut.ilacAdi}',
            aciklama:
                '${mevcut.ilacAdi} ile aynı etken maddeyi içeriyor. Günlük maksimum parasetamol dozunu aşmamak için birlikte dikkatli kullanılmalıdır.',
            seviye: UyariSeviyesi.yuksek,
            kategori: 'İlaç Etkileşimi',
            ilgiliIlacAdi: mevcut.ilacAdi,
          ),
        );
      }

      // 2c. Aynı saat (veya 30 dakika içi) Aç Karnına / Tok Karnına çakışması
      final acTokZitMi =
          (adayIlac.kullanimKosulu == 'Aç Karnına' &&
              mevcut.kullanimKosulu == 'Tok Karnına') ||
          (adayIlac.kullanimKosulu == 'Tok Karnına' &&
              mevcut.kullanimKosulu == 'Aç Karnına');

      if (acTokZitMi) {
        final cakisanSaat = _cakisanSaatBul(
          adayIlac.kullanimSaatleri,
          mevcut.kullanimSaatleri,
        );
        if (cakisanSaat != null) {
          uyarilar.add(
            EtkilesimUyariModeli(
              baslik: 'Aç/Tok Saat Çakışması ($cakisanSaat - ${mevcut.ilacAdi})',
              aciklama:
                  '${adayIlac.ilacAdi.isEmpty ? "Bu ilaç" : adayIlac.ilacAdi} "${adayIlac.kullanimKosulu}", '
                  '${mevcut.ilacAdi} ise "${mevcut.kullanimKosulu}" olarak yakın saatte ($cakisanSaat) planlanmış. '
                  'Aralarında en az 1 saat bırakmanız önerilir.',
              seviye: UyariSeviyesi.orta,
              kategori: 'Aç/Tok Çakışması',
              ilgiliIlacAdi: mevcut.ilacAdi,
            ),
          );
        }
      }
    }

    // Yüksek öncelikli uyarılar her zaman en üstte gösterilir
    uyarilar.sort((a, b) => a.seviye.index.compareTo(b.seviye.index));
    return uyarilar;
  }

  /// İlaç adı ve etken maddeyi küçük harfe çevirip tek aranabilir metin yapar.
  static String _normalizeMetin(IlacModeli ilac) {
    return '${ilac.ilacAdi} ${ilac.etkenMadde}'.toLowerCase();
  }

  /// Verilen metinde gruptaki anahtar kelimelerden herhangi biri geçiyor mu?
  static bool _gruptaVarMi(String metin, List<String> anahtarKelimeler) {
    return anahtarKelimeler.any((kelime) => metin.contains(kelime));
  }

  /// İki saat listesi arasında 30 dakika veya daha yakın çakışan saat varsa döndürür.
  static String? _cakisanSaatBul(List<String> saatlerA, List<String> saatlerB) {
    for (final sA in saatlerA) {
      final dakA = _dakikayaCevir(sA);
      if (dakA == null) continue;
      for (final sB in saatlerB) {
        final dakB = _dakikayaCevir(sB);
        if (dakB == null) continue;
        if ((dakA - dakB).abs() <= 30) {
          return sA;
        }
      }
    }
    return null;
  }

  /// "08:30" gibi bir saat metnini gün başından geçen dakika sayısına çevirir (510).
  static int? _dakikayaCevir(String saat) {
    final parcalar = saat.split(':');
    if (parcalar.length != 2) return null;
    final sa = int.tryParse(parcalar[0]);
    final dk = int.tryParse(parcalar[1]);
    if (sa == null || dk == null) return null;
    return sa * 60 + dk;
  }
}
