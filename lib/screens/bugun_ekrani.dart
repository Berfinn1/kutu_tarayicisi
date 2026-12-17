// ============================================================================
// Dosya: lib/screens/bugun_ekrani.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: 1. Ekran — Bugün / Günlük Doz Takvimi.
// Kullanıcının bugün alması gereken tüm ilaç dozlarını saat sırasına göre
// gösterir ve şu işlemleri sunar:
//   - "İçildi": Dozu kaydeder, kalan stoğu 1 düşer, son 3 hapta eczane uyarısı verir.
//   - "15 dk Ertele": Gecikme toleranslı titreşimli bildirim kurar.
//   - "Sesli Oku": İlacın saat, doz ve aç/tok bilgisini Türkçe seslendirir (TTS).
// Neden böyle yaptık?: Kronik hastaların "Bugün hangi ilacımı içtim?" sorusuna
// tek ekranda büyük, net ve yüksek kontrastlı kartlarla cevap verebilmek için.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/turkiye_ilac_bilgi_bankasi.dart';
import '../database/veritabani_yardimcisi.dart';
import '../models/doz_kaydi_modeli.dart';
import '../models/ilac_modeli.dart';
import '../services/ayarlar_servisi.dart';
import '../services/bildirim_servisi.dart';
import '../services/sesli_okuma_servisi.dart';
import '../theme/uygulama_temasi.dart';
import 'ilac_detay_ekrani.dart';

/// Tek bir günlük doz satırını (ilaç + saat + mevcut durum) bir arada tutan yardımcı sınıf.
class _GunlukDozOgesi {
  final IlacModeli ilac;
  final String saat;
  final String durum; // 'bekliyor', 'icildi', 'ertelendi'

  const _GunlukDozOgesi({
    required this.ilac,
    required this.saat,
    required this.durum,
  });
}

/// 1. Ekran: Günlük İlaç Doz Takvimi.
class BugunEkrani extends StatefulWidget {
  /// Diğer sekmelerde veri değiştiğinde ekranı yenilemek için sürüm sayacı.
  final int veriSurumu;

  /// Bu ekranda stok/doz değiştiğinde diğer sekmeleri haberdar eder.
  final VoidCallback onVeriDegisti;

  /// Kullanıcının "Tarayıcı & İlaçlar" sekmesine hızlı geçmesi için callback.
  final VoidCallback onIlacEkleyeGit;

  const BugunEkrani({
    super.key,
    required this.veriSurumu,
    required this.onVeriDegisti,
    required this.onIlacEkleyeGit,
  });

  @override
  State<BugunEkrani> createState() => _BugunEkraniState();
}

class _BugunEkraniState extends State<BugunEkrani> {
  List<_GunlukDozOgesi> _bugunkuDozlar = [];
  bool _yukleniyor = true;

  /// Veritabanında gün anahtarı olarak kullanılan standart tarih metni: "2026-12-24"
  String get _bugunAnahtari => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  @override
  void didUpdateWidget(covariant BugunEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.veriSurumu != widget.veriSurumu) {
      _verileriYukle();
    }
  }

  /// Aktif ilaçları ve bugünkü doz kayıtlarını SQLite'tan okuyup saat sırasına dizer.
  Future<void> _verileriYukle() async {
    final aktifIlaclar = await VeritabaniYardimcisi.ornek.aktifIlaclariGetir();
    final bugunKayitlari = await VeritabaniYardimcisi.ornek
        .gunlukDozKayitlariniGetir(_bugunAnahtari);

    // Hızlı arama için (ilacId_saat -> DozKaydiModeli) haritası oluştur
    final kayitHaritasi = <String, DozKaydiModeli>{};
    for (final k in bugunKayitlari) {
      kayitHaritasi['${k.ilacId}_${k.planlananSaat}'] = k;
    }

    final dozListesi = <_GunlukDozOgesi>[];
    for (final ilac in aktifIlaclar) {
      for (final saat in ilac.kullanimSaatleri) {
        final kayit = kayitHaritasi['${ilac.id}_$saat'];
        dozListesi.add(
          _GunlukDozOgesi(
            ilac: ilac,
            saat: saat,
            durum: kayit?.durum ?? 'bekliyor',
          ),
        );
      }
    }

    // Dozları sabahtan akşama doğru saat sırasına göre sırala
    dozListesi.sort((a, b) => a.saat.compareTo(b.saat));

    if (!mounted) return;
    setState(() {
      _bugunkuDozlar = dozListesi;
      _yukleniyor = false;
    });
  }

  /// "İçildi" butonuna basıldığında:
  /// 1. Doz kaydını SQLite'a 'icildi' olarak kaydeder.
  /// 2. Kalan tablet sayısını 1 azaltır.
  /// 3. Kalan stok 3 veya daha azsa "Eczaneye gitme zamanı" bildirimi tetikler.
  Future<void> _dozIcildiIsaretle(_GunlukDozOgesi oge) async {
    if (oge.ilac.id == null) return;
    if (oge.durum == 'icildi') return;

    // Dokunsal geri bildirim (yaşlı kullanıcı bastığını hissetsin)
    await HapticFeedback.mediumImpact();

    await VeritabaniYardimcisi.ornek.dozDurumuKaydet(
      ilacId: oge.ilac.id!,
      tarih: _bugunAnahtari,
      planlananSaat: oge.saat,
      durum: 'icildi',
    );

    final yeniStok = await VeritabaniYardimcisi.ornek.stokBirAzalt(oge.ilac);
    final guncelIlac = oge.ilac.copyWith(kalanTablet: yeniStok);

    // AKILLI STOK BİTİŞ UYARISI: Son 3 tablet veya altı kaldığında eczane bildirimi gönder
    if (guncelIlac.kritikStokMu) {
      await BildirimServisi.ornek.kritikStokBildirimiGoster(guncelIlac);
    }

    widget.onVeriDegisti();
    await _verileriYukle();

    if (!mounted) return;
    final mesaj = guncelIlac.kritikStokMu
        ? '${oge.ilac.ilacAdi} içildi! DİKKAT: Son $yeniStok tablet kaldı — Eczaneye gitme zamanı!'
        : '${oge.ilac.ilacAdi} (${oge.saat}) içildi olarak işaretlendi. Kalan: $yeniStok tablet.';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: guncelIlac.kritikStokMu
            ? UygulamaTemasi.tehlikeKirmizi
            : UygulamaTemasi.vurguYesil,
      ),
    );
  }

  /// "Ertele" butonuna basıldığında gecikme toleranslı bildirim kurar (varsayılan 15 dk).
  Future<void> _dozErtele(_GunlukDozOgesi oge) async {
    if (oge.ilac.id == null) return;
    final gecikmeDakika = AyarlarServisi.ornek.ertelemeDakika;

    await HapticFeedback.lightImpact();

    await VeritabaniYardimcisi.ornek.dozDurumuKaydet(
      ilacId: oge.ilac.id!,
      tarih: _bugunAnahtari,
      planlananSaat: oge.saat,
      durum: 'ertelendi',
    );

    await BildirimServisi.ornek.ertelemeBildirimiKur(
      ilac: oge.ilac,
      gecikmeDakika: gecikmeDakika,
    );

    await _verileriYukle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${oge.ilac.ilacAdi} $gecikmeDakika dakika ertelendi. Süre dolunca titreşimli bildirim gönderilecek.',
        ),
        backgroundColor: UygulamaTemasi.uyariTuruncu,
      ),
    );
  }

  /// Bugünün tüm bekleyen dozlarını tek dokunuşla Türkçe sesli özetler.
  /// Şu anda zaten sesli okuma yapılıyorsa okumayı anında durdurur.
  Future<void> _tumGunuSesliOkuVeyaDurdur() async {
    if (SesliOkumaServisi.ornek.okuyorMu) {
      await SesliOkumaServisi.ornek.durdur();
      return;
    }

    if (_bugunkuDozlar.isEmpty) {
      await SesliOkumaServisi.ornek.metinOku(
        'Bugün için planlanmış ilaç dozunuz bulunmuyor.',
      );
      return;
    }

    final icilen = _bugunkuDozlar.where((d) => d.durum == 'icildi').length;
    final bekleyenler =
        _bugunkuDozlar.where((d) => d.durum != 'icildi').toList();

    final tampon = StringBuffer();
    tampon.write(
      'Bugün toplam ${_bugunkuDozlar.length} doz ilacınız var. '
      '$icilen dozu içtiniz. ',
    );

    if (bekleyenler.isEmpty) {
      tampon.write('Tebrikler, bugünkü tüm ilaçlarınızı tamamladınız.');
    } else {
      tampon.write('Sıradaki bekleyen ilaçlarınız: ');
      for (final d in bekleyenler) {
        tampon.write(
          'Saat ${d.saat}, ${d.ilac.ilacAdi} ${d.ilac.dozMiktari}, ${d.ilac.kullanimKosulu}. ',
        );
      }
    }

    await SesliOkumaServisi.ornek.metinOku(tampon.toString());
  }

  @override
  Widget build(BuildContext context) {
    final ertelemeDk = AyarlarServisi.ornek.ertelemeDakika;
    final toplam = _bugunkuDozlar.length;
    final icilen = _bugunkuDozlar.where((d) => d.durum == 'icildi').length;
    final oran = toplam == 0 ? 0.0 : icilen / toplam;

    final bugunMetin = DateFormat('dd.MM.yyyy').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bugün • Doz Takvimi'),
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _verileriYukle,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Üst Günlük İlerleme Özet Kartı (tek "Günü Oku / Durdur" butonu ile)
                  _GunlukOzetKarti(
                    tarihMetin: bugunMetin,
                    icilenSayisi: icilen,
                    toplamSayisi: toplam,
                    oran: oran,
                    onSesliOkuVeyaDurdur: _tumGunuSesliOkuVeyaDurdur,
                  ),
                  const SizedBox(height: 14),

                  if (_bugunkuDozlar.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.medication_liquid_rounded,
                              size: 54,
                              color: UygulamaTemasi.anaRenk,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Henüz kayıtlı aktif ilacınız yok',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Kutu Tarayıcı ile ilacınızı kameraya okutarak veya elle ekleyerek günlük takviminizi oluşturabilirsiniz.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: UygulamaTemasi.anaRenk,
                                foregroundColor: Colors.white,
                                iconColor: Colors.white,
                              ),
                              onPressed: widget.onIlacEkleyeGit,
                              icon: const Icon(Icons.qr_code_scanner_rounded),
                              label: const Text('Kutu Tara / İlaç Ekle'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ..._bugunkuDozlar.map(
                      (oge) => _DozKarti(
                        oge: oge,
                        ertelemeDakika: ertelemeDk,
                        onIcildi: () => _dozIcildiIsaretle(oge),
                        onErtele: () => _dozErtele(oge),
                        onSesliOku: () async {
                          if (SesliOkumaServisi.ornek.okuyorMu) {
                            await SesliOkumaServisi.ornek.durdur();
                            return;
                          }
                          await SesliOkumaServisi.ornek.dozBilgisiOku(
                            ilac: oge.ilac,
                            saat: oge.saat,
                            durum: oge.durum,
                          );
                        },
                        onDetayAc: () {
                          final bilgi = TurkiyeIlacBilgiBankasi.metindenIlacBul(
                            '${oge.ilac.ilacAdi} ${oge.ilac.etkenMadde}',
                          );
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => IlacDetayEkrani(
                                ilacBilgisi: bilgi,
                                kayitliIlac: oge.ilac,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Bugün ekranının en üstündeki ilerleme çubuğu ve sesli özet kartı.
class _GunlukOzetKarti extends StatelessWidget {
  final String tarihMetin;
  final int icilenSayisi;
  final int toplamSayisi;
  final double oran;
  final VoidCallback onSesliOkuVeyaDurdur;

  const _GunlukOzetKarti({
    required this.tarihMetin,
    required this.icilenSayisi,
    required this.toplamSayisi,
    required this.oran,
    required this.onSesliOkuVeyaDurdur,
  });

  @override
  Widget build(BuildContext context) {
    final yuzde = (oran * 100).round();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [UygulamaTemasi.anaRenk, Color(0xFF0E8F96)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Tarih: $tarihMetin',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                ),
              ),
              // Sesli okuma çalışırken otomatik "Durdur" butonuna dönüşür
              ValueListenableBuilder<bool>(
                valueListenable: SesliOkumaServisi.ornek.okuyorMuDinleyici,
                builder: (context, okuyorMu, _) {
                  return TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      iconColor: Colors.white,
                      backgroundColor: okuyorMu
                          ? UygulamaTemasi.tehlikeKirmizi
                          : Colors.white.withValues(alpha: 0.20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    onPressed: onSesliOkuVeyaDurdur,
                    icon: Icon(
                      okuyorMu
                          ? Icons.stop_circle_rounded
                          : Icons.record_voice_over_rounded,
                      size: 18,
                    ),
                    label: Text(
                      okuyorMu ? 'Durdur' : 'Günü Oku',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Bugün $icilenSayisi / $toplamSayisi doz içildi (%$yuzde)',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: oran,
              minHeight: 10,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Her bir ilaç dozu için büyük, net ve 3 aksiyonlu (İçildi / Ertele / Sesli Oku) kart.
class _DozKarti extends StatelessWidget {
  final _GunlukDozOgesi oge;
  final int ertelemeDakika;
  final VoidCallback onIcildi;
  final VoidCallback onErtele;
  final VoidCallback onSesliOku;
  final VoidCallback onDetayAc;

  const _DozKarti({
    required this.oge,
    required this.ertelemeDakika,
    required this.onIcildi,
    required this.onErtele,
    required this.onSesliOku,
    required this.onDetayAc,
  });

  @override
  Widget build(BuildContext context) {
    final bool icildi = oge.durum == 'icildi';
    final bool ertelendi = oge.durum == 'ertelendi';

    final Color durumRengi = icildi
        ? UygulamaTemasi.vurguYesil
        : ertelendi
            ? UygulamaTemasi.uyariTuruncu
            : UygulamaTemasi.anaRenk;

    final String durumMetni =
        icildi ? 'İçildi' : (ertelendi ? 'Ertelendi' : 'Bekliyor');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Satır: Saat + İlaç Adı + Durum Rozeti
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: durumRengi.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.access_time_filled,
                          size: 16, color: durumRengi),
                      const SizedBox(width: 4),
                      Text(
                        oge.saat,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: durumRengi,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: onDetayAc,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${oge.ilac.ilacAdi} (${oge.ilac.dozMiktari})',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            decoration:
                                icildi ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        Text(
                          '${oge.ilac.kullanimKosulu} • Kalan: ${oge.ilac.kalanTablet} tablet',
                          style: TextStyle(
                            fontSize: 13,
                            color: oge.ilac.kritikStokMu
                                ? UygulamaTemasi.tehlikeKirmizi
                                : Colors.grey.shade700,
                            fontWeight: oge.ilac.kritikStokMu
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    durumMetni,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: durumRengi,
                  padding: EdgeInsets.zero,
                ),
              ],
            ),

            // Kritik stok veya geçmiş SKT varsa kart içinde anında uyar
            if (oge.ilac.kritikStokMu || oge.ilac.sktGecmisMi) ...[
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: UygulamaTemasi.tehlikeKirmizi.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: UygulamaTemasi.tehlikeKirmizi,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        oge.ilac.sktGecmisMi
                            ? 'SKT geçmiş ilaç! Kullanmadan önce kontrol ediniz.'
                            : 'Son ${oge.ilac.kalanTablet} tablet kaldı — Eczaneye gitme zamanı!',
                        style: const TextStyle(
                          color: UygulamaTemasi.tehlikeKirmizi,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Alt Aksiyon Butonları: İçildi | Ertele | Sesli Oku
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: icildi
                          ? Colors.grey.shade300
                          : UygulamaTemasi.vurguYesil,
                      foregroundColor:
                          icildi ? Colors.grey.shade700 : Colors.white,
                      iconColor: icildi ? Colors.grey.shade700 : Colors.white,
                    ),
                    onPressed: icildi ? null : onIcildi,
                    icon: Icon(
                      icildi ? Icons.check_circle : Icons.check_rounded,
                      size: 18,
                    ),
                    label: Text(icildi ? 'İçildi' : 'İçtim'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: OutlinedButton.icon(
                    onPressed: icildi ? null : onErtele,
                    icon: const Icon(Icons.snooze_rounded, size: 18),
                    label: Text('$ertelemeDakika dk'),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<bool>(
                  valueListenable: SesliOkumaServisi.ornek.okuyorMuDinleyici,
                  builder: (context, okuyorMu, _) {
                    return IconButton.filledTonal(
                      tooltip: okuyorMu ? 'Durdur' : 'Sesli Oku',
                      style: okuyorMu
                          ? IconButton.styleFrom(
                              backgroundColor: UygulamaTemasi.tehlikeKirmizi
                                  .withValues(alpha: 0.15),
                              foregroundColor: UygulamaTemasi.tehlikeKirmizi,
                            )
                          : null,
                      onPressed: onSesliOku,
                      icon: Icon(
                        okuyorMu
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
