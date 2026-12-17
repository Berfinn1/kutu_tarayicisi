// ============================================================================
// Dosya: lib/screens/ilac_detay_ekrani.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: "Akıllı Dijital Prospektüs / İlaç Bilgi Kartı" ekranıdır.
// İki durumda açılır:
//   1. Kamera/Galeri OCR taraması sonrası: Eşleşen ilacın bilgi bankasındaki
//      TÜM prospektüs bilgilerini gösterir ve "Bu Bilgilerle İlaçlarıma Ekle"
//      butonuyla formu tek tıkla dolu olarak açar.
//   2. İlaçlarım veya Bugün ekranında kayıtlı bir ilaca dokunulduğunda:
//      İlacın hem kayıtlı stok/SKT/saat bilgilerini hem de prospektüs özetini
//      gösterir.
// Neden böyle yaptık?: Küçük puntolu kağıt prospektüsleri okumakta zorlanan
// yaşlı/kronik hastalar için tüm kritik uyarıları ikonlu, renkli kartlarla ve
// tek dokunuşla "Bilgileri Sesli Dinle" (TTS) özelliğiyle sunuyoruz.
// ============================================================================

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/turkiye_ilac_bilgi_bankasi.dart';
import '../models/ilac_bilgi_modeli.dart';
import '../models/ilac_modeli.dart';
import '../services/sesli_okuma_servisi.dart';
import '../theme/uygulama_temasi.dart';

/// Bir ilacın tüm bilgi bankası prospektüs özetini gösteren detay ekranı.
class IlacDetayEkrani extends StatelessWidget {
  /// OCR sonrası veya bilgi bankası aramasından gelen detaylı prospektüs bilgisi.
  final IlacBilgiModeli? ilacBilgisi;

  /// Kayıtlı bir ilaca tıklandıysa kullanıcının kendi stok/SKT/saat kaydı.
  final IlacModeli? kayitliIlac;

  /// OCR taramasından çekilen kutu fotoğrafının yolu (varsa).
  final String? fotografYolu;

  /// Tarama sonrası "Bu Bilgilerle İlaçlarıma Ekle" butonunu göstermek için true olur.
  final bool eklemeModu;

  /// OCR'dan gelen özel doz/tablet değerlerini önizlemede göstermek için.
  final String? gosterilecekDoz;
  final int? gosterilecekAdet;

  /// Kayıtlı ilaç modunda üstteki "Düzenle" butonuna basıldığında çağrılır.
  final VoidCallback? onDuzenle;

  const IlacDetayEkrani({
    super.key,
    this.ilacBilgisi,
    this.kayitliIlac,
    this.fotografYolu,
    this.eklemeModu = false,
    this.gosterilecekDoz,
    this.gosterilecekAdet,
    this.onDuzenle,
  });

  /// İlacın en önemli prospektüs bilgilerini anlaşılır Türkçe cümleyle seslendirir.
  Future<void> _bilgileriSesliOku() async {
    final bilgi = ilacBilgisi;
    final kayit = kayitliIlac;

    if (bilgi == null && kayit != null) {
      await SesliOkumaServisi.ornek.metinOku(
        '${kayit.ilacAdi}, ${kayit.dozMiktari}. ${kayit.kullanimKosulu} alınacak. '
        'Kalan stok ${kayit.kalanTablet} tablet. ${kayit.notlar}',
      );
      return;
    }

    if (bilgi == null) return;

    final metin =
        '${bilgi.ilacAdi}, ${gosterilecekDoz ?? kayit?.dozMiktari ?? bilgi.varsayilanDoz}. '
        'Kategori: ${bilgi.kategori}. Etken madde: ${bilgi.etkenMadde}. '
        'Ne işe yarar? ${bilgi.neIseYarar} '
        'Nasıl kullanılır? ${bilgi.kullanimKosulu}. ${bilgi.nasilAlinir} '
        'Önemli uyarı: ${bilgi.besinAlkolUyarisi} '
        '${bilgi.aracKullanimiEtiketi}. '
        'Kimler dikkat etmeli? ${bilgi.kimlerDikkatEtmeli}';

    await SesliOkumaServisi.ornek.metinOku(metin);
  }

  Color _aracRengi(AracKullanimDurumu durum) {
    switch (durum) {
      case AracKullanimDurumu.guvenli:
        return UygulamaTemasi.vurguYesil;
      case AracKullanimDurumu.dikkatliOlun:
        return UygulamaTemasi.uyariTuruncu;
      case AracKullanimDurumu.onerilmez:
        return UygulamaTemasi.tehlikeKirmizi;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bilgi = ilacBilgisi;
    final kayit = kayitliIlac;
    final baslikAd = bilgi?.ilacAdi ?? kayit?.ilacAdi ?? 'İlaç Bilgisi';
    final doz = gosterilecekDoz ?? kayit?.dozMiktari ?? bilgi?.varsayilanDoz ?? '';
    final adet = gosterilecekAdet ?? kayit?.toplamTablet ?? bilgi?.varsayilanTabletAdedi;
    final sktBicim = DateFormat('dd.MM.yyyy');

    final fotoMevcut = fotografYolu != null &&
        fotografYolu!.isNotEmpty &&
        File(fotografYolu!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('İlaç Bilgi Kartı'),
        actions: [
          IconButton(
            tooltip: 'Sesli Okumayı Durdur',
            icon: const Icon(Icons.stop_circle_outlined),
            onPressed: () => SesliOkumaServisi.ornek.durdur(),
          ),
          if (!eklemeModu && onDuzenle != null)
            IconButton(
              tooltip: 'Düzenle',
              icon: const Icon(Icons.edit_rounded),
              onPressed: onDuzenle,
            ),
        ],
      ),
      // Tarama sonrası kullanıcı doğrudan tek tıkla "İlaçlarıma Ekle" yapabilsin
      bottomNavigationBar: eklemeModu
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: UygulamaTemasi.vurguYesil,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.add_task_rounded),
                  label: const Text('Bu Bilgilerle İlaçlarıma Ekle'),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. EŞLEŞME BİLGİ BANDI (Tarama modunda)
          if (eklemeModu && bilgi != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: UygulamaTemasi.vurguYesil.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: UygulamaTemasi.vurguYesil),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified_rounded, color: UygulamaTemasi.vurguYesil),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Türkiye İlaç Bilgi Bankası ile eşleşti! Aşağıdaki tüm bilgiler otomatik getirildi.',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),

          // 2. ÜST ÖZET KARTI (Fotoğraf varsa + İsim + Rozetler + Sesli Dinle)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (fotoMevcut)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(fotografYolu!),
                            width: 78,
                            height: 78,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: UygulamaTemasi.anaRenk.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.medication_rounded,
                            size: 36,
                            color: UygulamaTemasi.anaRenk,
                          ),
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$baslikAd ${doz.isNotEmpty ? "($doz)" : ""}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (bilgi != null || (kayit?.etkenMadde.isNotEmpty ?? false))
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Etken Madde: ${bilgi?.etkenMadde ?? kayit!.etkenMadde}',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (bilgi != null)
                        Chip(
                          label: Text(
                            bilgi.kategori,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: UygulamaTemasi.anaRenk,
                          visualDensity: VisualDensity.compact,
                        ),
                      if (bilgi != null)
                        Chip(
                          label: Text(bilgi.form),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (adet != null)
                        Chip(
                          label: Text('Kutu: $adet adet'),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (bilgi != null)
                        Chip(
                          label: Text(bilgi.receteTuru),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ValueListenableBuilder<bool>(
                      valueListenable:
                          SesliOkumaServisi.ornek.okuyorMuDinleyici,
                      builder: (context, okuyorMu, _) {
                        return OutlinedButton.icon(
                          style: okuyorMu
                              ? OutlinedButton.styleFrom(
                                  foregroundColor:
                                      UygulamaTemasi.tehlikeKirmizi,
                                  iconColor: UygulamaTemasi.tehlikeKirmizi,
                                  side: const BorderSide(
                                    color: UygulamaTemasi.tehlikeKirmizi,
                                    width: 1.5,
                                  ),
                                )
                              : null,
                          onPressed: () {
                            if (okuyorMu) {
                              SesliOkumaServisi.ornek.durdur();
                            } else {
                              _bilgileriSesliOku();
                            }
                          },
                          icon: Icon(
                            okuyorMu
                                ? Icons.stop_circle_rounded
                                : Icons.volume_up_rounded,
                          ),
                          label: Text(
                            okuyorMu
                                ? 'Sesli Okumayı Durdur'
                                : 'Bilgileri Sesli Dinle',
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. KULLANICININ KAYITLI PLANI (İlaçlarım ekranından açıldıysa)
          if (kayit != null)
            _BilgiBolumKarti(
              baslik: 'Kayıtlı Kullanım Planınız',
              ikon: Icons.event_note_rounded,
              renk: UygulamaTemasi.anaRenk,
              satirlar: [
                _BolumSatiri('Kullanım Koşulu', kayit.kullanimKosulu),
                _BolumSatiri('Saatler', kayit.kullanimSaatleri.join(', ')),
                _BolumSatiri(
                  'Kalan Stok',
                  '${kayit.kalanTablet} / ${kayit.toplamTablet} tablet (~${kayit.tahminiKalanGun} gün)',
                ),
                _BolumSatiri(
                  'Son Kullanma Tarihi (SKT)',
                  kayit.sktTarihi != null
                      ? sktBicim.format(kayit.sktTarihi!)
                      : 'Henüz girilmedi (Düzenle ile ekleyebilirsiniz)',
                ),
                if (kayit.notlar.isNotEmpty)
                  _BolumSatiri('Kişisel Notunuz', kayit.notlar),
              ],
            ),

          // 4. BİLGİ BANKASI PROSPEKTÜS ÖZETİ
          if (bilgi != null) ...[
            _BilgiBolumKarti(
              baslik: 'Ne İşe Yarar?',
              ikon: Icons.help_outline_rounded,
              renk: UygulamaTemasi.anaRenk,
              satirlar: [
                _BolumSatiri('Kullanım Amacı', bilgi.neIseYarar),
              ],
            ),
            _BilgiBolumKarti(
              baslik: 'Nasıl Kullanılır?',
              ikon: Icons.schedule_rounded,
              renk: UygulamaTemasi.vurguYesil,
              satirlar: [
                _BolumSatiri('Aç / Tok Durumu', bilgi.kullanimKosulu),
                _BolumSatiri('Alım Şekli', bilgi.nasilAlinir),
                _BolumSatiri(
                  'Önerilen Örnek Saatler',
                  bilgi.onerilenSaatler.join(', '),
                ),
                _BolumSatiri('Günlük Maksimum Doz', bilgi.gunlukMaksDoz),
                _BolumSatiri('Doz Atlanırsa', bilgi.dozAtlanirsa),
              ],
            ),
            _BilgiBolumKarti(
              baslik: 'Güvenlik & Etkileşim Uyarıları',
              ikon: Icons.shield_outlined,
              renk: UygulamaTemasi.tehlikeKirmizi,
              satirlar: [
                _BolumSatiri(
                  'Araç & Makine Kullanımı',
                  bilgi.aracKullanimiEtiketi,
                  vurguluRenk: _aracRengi(bilgi.aracKullanimi),
                ),
                _BolumSatiri('Besin, İçecek & Alkol', bilgi.besinAlkolUyarisi),
                _BolumSatiri('Hamilelik & Emzirme', bilgi.hamilelikEmzirme),
                _BolumSatiri(
                  'Kimler Dikkatli Kullanmalı?',
                  bilgi.kimlerDikkatEtmeli,
                ),
              ],
            ),

            // Yaygın Yan Etkiler
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.monitor_heart_outlined,
                          color: UygulamaTemasi.uyariTuruncu,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Olası Yaygın Yan Etkiler',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: bilgi.yayginYanEtkiler
                          .map(
                            (etki) => Chip(
                              label: Text(etki),
                              backgroundColor: UygulamaTemasi.uyariTuruncu
                                  .withValues(alpha: 0.12),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),

            // Saklama Koşulu
            _BilgiBolumKarti(
              baslik: 'Saklama Koşulu',
              ikon: Icons.thermostat_rounded,
              renk: UygulamaTemasi.anaRenk,
              satirlar: [
                _BolumSatiri('Evde Saklama', bilgi.saklamaKosulu),
              ],
            ),
          ] else ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: UygulamaTemasi.anaRenk),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Bu ilaç henüz yerel Türkiye İlaç Bilgi Bankası\'nda bulunmuyor. '
                        'Yalnızca kayıtlı kendi bilgileriniz görüntülenmektedir.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // 5. TIBBİ BİLGİLENDİRME & SORUMLULUK NOTU
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.black54),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    TurkiyeIlacBilgiBankasi.tibbiBilgilendirmeNotu,
                    style: TextStyle(fontSize: 12.5, color: Colors.black87, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _BolumSatiri {
  final String etiket;
  final String deger;
  final Color? vurguluRenk;

  const _BolumSatiri(this.etiket, this.deger, {this.vurguluRenk});
}

class _BilgiBolumKarti extends StatelessWidget {
  final String baslik;
  final IconData ikon;
  final Color renk;
  final List<_BolumSatiri> satirlar;

  const _BilgiBolumKarti({
    required this.baslik,
    required this.ikon,
    required this.renk,
    required this.satirlar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(ikon, color: renk),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    baslik,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: renk,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            ...satirlar.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.etiket,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.deger,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.35,
                        fontWeight: s.vurguluRenk != null
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: s.vurguluRenk,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
