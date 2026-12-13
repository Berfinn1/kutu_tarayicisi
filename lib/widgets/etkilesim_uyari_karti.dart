// ============================================================================
// Dosya: lib/widgets/etkilesim_uyari_karti.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: Etkileşim Motoru'nun ürettiği ilaç etkileşimi, aç/tok çakışması veya
// SKT uyarılarını önem derecesine göre renkli ve dikkat çekici kartlar hâlinde
// gösteren yeniden kullanılabilir arayüz bileşenidir.
// Neden böyle yaptık?: Aynı uyarı tasarımını hem İlaç Ekleme formunda hem de
// İlaçlarım ekranında kod tekrarı yapmadan kullanabilmek için ayrı widget yaptık.
// ============================================================================

import 'package:flutter/material.dart';

import '../models/etkilesim_uyari_modeli.dart';
import '../theme/uygulama_temasi.dart';

/// Tek bir EtkilesimUyariModeli nesnesini renkli uyarı kutusu olarak çizer.
class EtkilesimUyariKarti extends StatelessWidget {
  final EtkilesimUyariModeli uyari;

  const EtkilesimUyariKarti({
    super.key,
    required this.uyari,
  });

  @override
  Widget build(BuildContext context) {
    final bool yuksekMi = uyari.seviye == UyariSeviyesi.yuksek;
    final bool ortaMi = uyari.seviye == UyariSeviyesi.orta;

    final Color anaRenk = yuksekMi
        ? UygulamaTemasi.tehlikeKirmizi
        : ortaMi
            ? UygulamaTemasi.uyariTuruncu
            : UygulamaTemasi.anaRenk;

    final IconData ikon = yuksekMi
        ? Icons.dangerous_rounded
        : ortaMi
            ? Icons.warning_amber_rounded
            : Icons.info_outline_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: anaRenk.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: anaRenk, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, color: anaRenk, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Kategori rozeti (İlaç Etkileşimi / Aç-Tok Çakışması / SKT Uyarısı)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: anaRenk,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    uyari.kategori.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  uyari.baslik,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: anaRenk,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  uyari.aciklama,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
