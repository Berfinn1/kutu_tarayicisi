// ============================================================================
// Dosya: lib/services/rapor_paylasim_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Kullanıcının aktif ilaçlarını, kritik stok/SKT uyarılarını ve son
// yan etki günlüğünü derleyerek okunaklı bir "Doktor / Acil Bakıcı Özet Raporu"
// oluşturur ve share_plus ile WhatsApp, SMS veya E-posta üzerinden paylaşır.
// Neden böyle yaptık?: Kronik hastalar doktor muayenesinde veya acil durumda
// kullandıkları tüm ilaçları ezberden söylemekte zorlanır; tek tıkla paylaşım
// gerçek hayatta çok yüksek fayda sağlar.
// ============================================================================

import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ilac_modeli.dart';
import '../models/yan_etki_modeli.dart';
import 'ayarlar_servisi.dart';

/// Doktor ve bakıcı için metin tabanlı sağlık özet raporu üreten ve paylaşan servis.
class RaporPaylasimServisi {
  /// Mevcut ilaç ve yan etki listesinden düzenli Türkçe özet rapor metni üretir.
  static String raporMetniOlustur({
    required List<IlacModeli> ilaclar,
    required List<YanEtkiModeli> yanEtkiler,
  }) {
    final tarihBicim = DateFormat('dd.MM.yyyy HH:mm');
    final sktBicim = DateFormat('dd.MM.yyyy');
    final ayarlar = AyarlarServisi.ornek;

    final tampon = StringBuffer();
    tampon.writeln('====================================');
    tampon.writeln('KUTUTARAYICI PRO - DOKTOR / BAKICI ÖZET RAPORU');
    tampon.writeln('Oluşturma Tarihi: ${tarihBicim.format(DateTime.now())}');

    if (ayarlar.hastaAdi.isNotEmpty) {
      tampon.writeln('Hasta Adı: ${ayarlar.hastaAdi}');
    }
    if (ayarlar.acilBakiciAdi.isNotEmpty ||
        ayarlar.acilBakiciTelefon.isNotEmpty) {
      tampon.writeln(
        'Acil Bakıcı: ${ayarlar.acilBakiciAdi.isEmpty ? "Belirtilmedi" : ayarlar.acilBakiciAdi} '
        '(${ayarlar.acilBakiciTelefon.isEmpty ? "-" : ayarlar.acilBakiciTelefon})',
      );
    }
    tampon.writeln('====================================\n');

    // 1. Aktif İlaçlar Listesi
    final aktifler = ilaclar.where((i) => i.aktifMi).toList();
    tampon.writeln('1) AKTİF KULLANILAN İLAÇLAR (${aktifler.length} adet)');
    if (aktifler.isEmpty) {
      tampon.writeln('- Kayıtlı aktif ilaç bulunmuyor.');
    } else {
      for (var idx = 0; idx < aktifler.length; idx++) {
        final ilac = aktifler[idx];
        final saatler = ilac.kullanimSaatleri.isEmpty
            ? 'Belirtilmedi'
            : ilac.kullanimSaatleri.join(', ');
        final sktBilgi = ilac.sktTarihi != null
            ? sktBicim.format(ilac.sktTarihi!)
            : 'Girilmedi';

        tampon.writeln(
          '${idx + 1}. ${ilac.ilacAdi} (${ilac.dozMiktari})'
          '${ilac.etkenMadde.isNotEmpty ? " - ${ilac.etkenMadde}" : ""}',
        );
        tampon.writeln(
          '   • Kullanım: ${ilac.kullanimKosulu} | Saatler: $saatler',
        );
        tampon.writeln(
          '   • Stok: ${ilac.kalanTablet}/${ilac.toplamTablet} tablet '
          '(~${ilac.tahminiKalanGun} gün) | SKT: $sktBilgi',
        );
        if (ilac.notlar.isNotEmpty) {
          tampon.writeln('   • Not: ${ilac.notlar}');
        }
      }
    }

    // 2. Kritik Stok ve SKT Uyarıları
    final kritikIlaclar = aktifler
        .where((i) => i.kritikStokMu || i.sktGecmisMi || i.sktYaklasiyorMu)
        .toList();
    tampon.writeln('\n2) DİKKAT GEREKTİREN UYARILAR');
    if (kritikIlaclar.isEmpty) {
      tampon.writeln('- Kritik stok veya yaklaşan SKT uyarısı bulunmuyor.');
    } else {
      for (final ilac in kritikIlaclar) {
        if (ilac.kritikStokMu) {
          tampon.writeln(
            '- [KRİTİK STOK] ${ilac.ilacAdi}: Son ${ilac.kalanTablet} tablet kaldı (Eczaneye gitme zamanı).',
          );
        }
        if (ilac.sktGecmisMi) {
          tampon.writeln(
            '- [SKT GEÇMİŞ] ${ilac.ilacAdi}: Son kullanma tarihi dolmuş!',
          );
        } else if (ilac.sktYaklasiyorMu) {
          tampon.writeln(
            '- [SKT YAKLAŞIYOR] ${ilac.ilacAdi}: ${ilac.sktKalanGun} gün kaldı.',
          );
        }
      }
    }

    // 3. Son Yan Etki Kayıtları
    tampon.writeln('\n3) SON YAN ETKİ GÜNLÜĞÜ (${yanEtkiler.length} kayıt)');
    if (yanEtkiler.isEmpty) {
      tampon.writeln('- Kayıtlı yan etki gözlenmedi.');
    } else {
      for (final kayit in yanEtkiler.take(10)) {
        tampon.writeln(
          '- [${tarihBicim.format(kayit.tarih)}] ${kayit.ilacAdi}: '
          '${kayit.belirti} (Şiddet: ${kayit.siddet}/5 - ${kayit.siddetEtiketi})',
        );
        if (kayit.aciklama.isNotEmpty) {
          tampon.writeln('  Açıklama: ${kayit.aciklama}');
        }
      }
    }

    tampon.writeln('\nNot: Bu özet KutuTarayıcı Pro mobil uygulaması ile oluşturulmuştur.');
    return tampon.toString();
  }

  /// Oluşturulan raporu işletim sisteminin paylaşım menüsüyle (WhatsApp, E-posta vb.) paylaşır.
  static Future<void> raporuPaylas({
    required List<IlacModeli> ilaclar,
    required List<YanEtkiModeli> yanEtkiler,
  }) async {
    final metin = raporMetniOlustur(ilaclar: ilaclar, yanEtkiler: yanEtkiler);
    await Share.share(
      metin,
      subject: 'KutuTarayıcı Pro - Doktor / Bakıcı İlaç Özet Raporu',
    );
  }
}
