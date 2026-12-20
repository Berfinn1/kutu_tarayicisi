// ============================================================================
// Dosya: lib/screens/stok_ve_analiz_ekrani.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: 3. Ekran — Akıllı Stok & SKT Takibi, Yan Etki Günlüğü (CRUD) ve
// Doktor / Acil Bakıcı Özet Raporu ekranıdır.
//   - Son 3 tablet ve altı için kırmızı "Eczaneye Gitme Zamanı" uyarısı + tek
//     tıkla "+ Yeni Kutu Ekle" stok yenileme özelliği sunar.
//   - Geçmiş ve yaklaşan (30 gün) SKT uyarılarını vurgular.
//   - Yan etki günlüğü üzerinde tam CRUD (Ekle/Listele/Düzenle/Sil) sağlar.
//   - Doktor/Bakıcı özet raporunu önizler ve share_plus ile paylaşır.
// Neden böyle yaptık?: İlaç stoğunu, miat takibini ve yan etkileri tek analiz
// ekranında birleştirerek hastanın doktor kontrolüne eksiksiz gitmesini sağlıyoruz.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../database/veritabani_yardimcisi.dart';
import '../models/ilac_modeli.dart';
import '../models/yan_etki_modeli.dart';
import '../services/rapor_paylasim_servisi.dart';
import '../theme/uygulama_temasi.dart';
import '../widgets/yan_etki_form_penceresi.dart';

/// 3. Ekran: Stok & SKT Analizi, Yan Etki Günlüğü ve Doktor Raporu Paylaşım.
class StokVeAnalizEkrani extends StatefulWidget {
  final int veriSurumu;
  final VoidCallback onVeriDegisti;

  const StokVeAnalizEkrani({
    super.key,
    required this.veriSurumu,
    required this.onVeriDegisti,
  });

  @override
  State<StokVeAnalizEkrani> createState() => _StokVeAnalizEkraniState();
}

class _StokVeAnalizEkraniState extends State<StokVeAnalizEkrani> {
  List<IlacModeli> _ilaclar = [];
  List<YanEtkiModeli> _yanEtkiler = [];
  bool _yukleniyor = true;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  @override
  void didUpdateWidget(covariant StokVeAnalizEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.veriSurumu != widget.veriSurumu) {
      _verileriYukle();
    }
  }

   /// İlaçları (kritik stoklar üstte olacak şekilde) ve yan etkileri SQLite'tan yükler
  Future<void> _verileriYukle() async {
    final ilaclar = await VeritabaniYardimcisi.ornek.tumIlaclariGetir();
    final yanEtkiler = await VeritabaniYardimcisi.ornek.tumYanEtkileriGetir();

    ilaclar.sort((a, b) => a.kalanTablet.compareTo(b.kalanTablet));

    if (!mounted) return;
    setState(() {
      _ilaclar = ilaclar;
      _yanEtkiler = yanEtkiler;
      _yukleniyor = false;
    });
  }

  /// Eczaneden yeni kutu alındığında ilacın stoğunu tek dokunuşla yeniler.
  Future<void> _yeniKutuEkle(IlacModeli ilac) async {
    final eklenecek = ilac.toplamTablet > 0 ? ilac.toplamTablet : 20;
    final yeniStok =
        await VeritabaniYardimcisi.ornek.stokYenile(ilac, eklenecek);
    widget.onVeriDegisti();
    await _verileriYukle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${ilac.ilacAdi} stoğuna +$eklenecek tablet eklendi. Güncel stok: $yeniStok tablet.',
        ),
        backgroundColor: UygulamaTemasi.vurguYesil,
      ),
    );
  }

  /// Yan etki ekleme veya düzenleme modal formunu açar.
  Future<void> _yanEtkiFormuAc({YanEtkiModeli? duzenlenecek}) async {
    final sonuc = await showModalBottomSheet<YanEtkiModeli>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => YanEtkiFormPenceresi(
        ilaclar: _ilaclar,
        duzenlenecekKayit: duzenlenecek,
      ),
    );

    if (sonuc == null) return;

    if (duzenlenecek == null) {
      await VeritabaniYardimcisi.ornek.yanEtkiEkle(sonuc);
    } else {
      await VeritabaniYardimcisi.ornek.yanEtkiGuncelle(sonuc);
    }

    widget.onVeriDegisti();
    await _verileriYukle();
  }

  /// Yan etki kaydını veritabanından siler.
  Future<void> _yanEtkiSil(YanEtkiModeli kayit) async {
    if (kayit.id == null) return;
    await VeritabaniYardimcisi.ornek.yanEtkiSil(kayit.id!);
    widget.onVeriDegisti();
    await _verileriYukle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yan etki kaydı silindi.')),
    );
  }

  /// Doktor / Bakıcı özet raporunu ekranda önizleme penceresinde gösterir.
  void _raporOnizle() {
    final raporMetni = RaporPaylasimServisi.raporMetniOlustur(
      ilaclar: _ilaclar,
      yanEtkiler: _yanEtkiler,
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Doktor / Bakıcı Özet Raporu'),
        content: SingleChildScrollView(
          child: SelectableText(
            raporMetni,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kapat'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: UygulamaTemasi.anaRenk,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              await RaporPaylasimServisi.raporuPaylas(
                ilaclar: _ilaclar,
                yanEtkiler: _yanEtkiler,
              );
            },
            icon: const Icon(Icons.share_rounded),
            label: const Text('Paylaş'),
          ),
        ],
      ),
    );
  }

  Color _siddetRengi(int siddet) {
    if (siddet >= 4) return UygulamaTemasi.tehlikeKirmizi;
    if (siddet == 3) return UygulamaTemasi.uyariTuruncu;
    return UygulamaTemasi.vurguYesil;
  }

  @override
  Widget build(BuildContext context) {
    final tarihBicim = DateFormat('dd.MM.yyyy HH:mm');
    final sktBicim = DateFormat('dd.MM.yyyy');
    final kritikSayisi = _ilaclar.where((i) => i.kritikStokMu).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Stok, SKT & Yan Etki',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _verileriYukle,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // 1. DOKTOR / ACİL BAKICI ÖZET RAPORU KARTI
                  Card(
                    color: const Color(0xFFE8F4F5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: UygulamaTemasi.anaRenk.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.medical_information_rounded,
                                color: UygulamaTemasi.anaRenk,
                                size: 26,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Doktor / Acil Bakıcı Özet Raporu',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Aktif ilaçlarınızı, stok/SKT durumunu ve yan etki geçmişinizi tek dokunuşla doktorunuza veya yakınıza gönderin.',
                            style: TextStyle(fontSize: 13.5),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _raporOnizle,
                                  icon: const Icon(Icons.visibility_rounded),
                                  label: const Text(
                                    'Önizle',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: UygulamaTemasi.anaRenk,
                                    foregroundColor: Colors.white,
                                    iconColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed: () =>
                                      RaporPaylasimServisi.raporuPaylas(
                                    ilaclar: _ilaclar,
                                    yanEtkiler: _yanEtkiler,
                                  ),
                                  icon: const Icon(Icons.share_rounded, size: 18),
                                  label: const Text(
                                    'Raporu Paylaş',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. AKILLI STOK VE SKT TAKİBİ
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Akıllı Stok & SKT Takibi',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (kritikSayisi > 0)
                        Chip(
                          label: Text(
                            '$kritikSayisi Kritik',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          backgroundColor: UygulamaTemasi.tehlikeKirmizi,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_ilaclar.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Takip edilecek kayıtlı ilaç bulunmuyor.'),
                      ),
                    )
                  else
                    ..._ilaclar.map((ilac) {
                      final oran = ilac.toplamTablet <= 0
                          ? 0.0
                          : (ilac.kalanTablet / ilac.toplamTablet)
                              .clamp(0.0, 1.0);
                      final renk = ilac.kritikStokMu
                          ? UygulamaTemasi.tehlikeKirmizi
                          : oran < 0.35
                              ? UygulamaTemasi.uyariTuruncu
                              : UygulamaTemasi.vurguYesil;

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${ilac.ilacAdi} (${ilac.dozMiktari})',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _yeniKutuEkle(ilac),
                                    icon: const Icon(
                                      Icons.add_box_rounded,
                                      size: 18,
                                    ),
                                    label: const Text('+ Kutu'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: oran,
                                  minHeight: 10,
                                  backgroundColor: Colors.grey.shade200,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(renk),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Kalan: ${ilac.kalanTablet} / ${ilac.toplamTablet} tablet (~${ilac.tahminiKalanGun} gün)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: renk,
                                      ),
                                    ),
                                  ),
                                  if (ilac.sktTarihi != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      'SKT: ${sktBicim.format(ilac.sktTarihi!)}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: ilac.sktGecmisMi
                                            ? UygulamaTemasi.tehlikeKirmizi
                                            : ilac.sktYaklasiyorMu
                                                ? UygulamaTemasi.uyariTuruncu
                                                : Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (ilac.kritikStokMu) ...[
                                const SizedBox(height: 6),
                                Text(
                                  '${ilac.ilacAdi}: Eczaneye gitme zamanı! (Son 3 tablet eşiğine ulaşıldı)',
                                  style: const TextStyle(
                                    color: UygulamaTemasi.tehlikeKirmizi,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                              if (ilac.sktGecmisMi || ilac.sktYaklasiyorMu) ...[
                                const SizedBox(height: 4),
                                Text(
                                  ilac.sktGecmisMi
                                      ? 'UYARI: ${ilac.ilacAdi} ilacının son kullanma tarihi geçmiş!'
                                      : 'UYARI: ${ilac.ilacAdi} ilacının son kullanma tarihine ${ilac.sktKalanGun} gün kaldı.',
                                  style: TextStyle(
                                    color: ilac.sktGecmisMi
                                        ? UygulamaTemasi.tehlikeKirmizi
                                        : UygulamaTemasi.uyariTuruncu,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 18),

                  // 3. YAN ETKİ GÜNLÜĞÜ (TAM CRUD)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'Yan Etki Günlüğü (${_yanEtkiler.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: UygulamaTemasi.anaRenk,
                          foregroundColor: Colors.white,
                          iconColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _yanEtkiFormuAc(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Not Ekle'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_yanEtkiler.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Henüz kayıtlı yan etki notu yok. İlaç sonrası yaşadığınız belirtileri buraya kaydedebilirsiniz.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    ..._yanEtkiler.map((kayit) {
                      final renk = _siddetRengi(kayit.siddet);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: renk.withValues(alpha: 0.16),
                            child: Text(
                              '${kayit.siddet}',
                              style: TextStyle(
                                color: renk,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          title: Text(
                            '${kayit.ilacAdi} • ${kayit.belirti}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${kayit.siddetEtiketi} • ${tarihBicim.format(kayit.tarih)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              if (kayit.aciklama.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(kayit.aciklama),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Düzenle',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () =>
                                    _yanEtkiFormuAc(duzenlenecek: kayit),
                              ),
                              IconButton(
                                tooltip: 'Sil',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: UygulamaTemasi.tehlikeKirmizi,
                                ),
                                onPressed: () => _yanEtkiSil(kayit),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
    );
  }
}

