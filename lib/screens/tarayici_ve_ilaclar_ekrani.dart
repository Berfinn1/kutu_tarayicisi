// ============================================================================
// Dosya: lib/screens/tarayici_ve_ilaclar_ekrani.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: 2. Ekran — Kutu Tarayıcı (OCR + Regex) & İlaçlarım CRUD Ekranı.
//   - Kamera veya Galeriden ilaç kutusu fotoğrafı çeker, Google ML Kit OCR ile
//     okur ve Regex ayrıştırıcı ile form alanlarını (Ad, mg, Tablet, SKT) doldurur.
//   - Sınıfta ışık yetersiz olursa "Örnek Kutu Simüle Et" butonu ile OCR + Regex
//     + Etkileşim Uyarısı akışını anında gösterebilir.
//   - Tüm kayıtlı ilaçlar üzerinde Ekleme, Listeleme, Arama, Güncelleme,
//     Aktif/Pasif yapma ve Silme (CRUD) işlemlerini sunar.
// Neden böyle yaptık?: Tarama ile ilaç yönetimini aynı ekranda buluşturmak,
// kullanıcının kutuyu okutur okutmaz listesine eklemesini hızlandırır.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../data/turkiye_ilac_bilgi_bankasi.dart';
import '../database/veritabani_yardimcisi.dart';
import '../models/etkilesim_uyari_modeli.dart';
import '../models/ilac_modeli.dart';
import '../services/bildirim_servisi.dart';
import '../services/etkilesim_motoru.dart';
import '../services/ocr_ayristirma_servisi.dart';
import '../theme/uygulama_temasi.dart';
import '../widgets/etkilesim_uyari_karti.dart';
import '../widgets/ilac_form_penceresi.dart';
import 'ilac_detay_ekrani.dart';

/// 2. Ekran: Akıllı Kutu Tarayıcı ve İlaçlarım CRUD Listesi.
class TarayiciVeIlaclarEkrani extends StatefulWidget {
  final int veriSurumu;
  final VoidCallback onVeriDegisti;

  const TarayiciVeIlaclarEkrani({
    super.key,
    required this.veriSurumu,
    required this.onVeriDegisti,
  });

  @override
  State<TarayiciVeIlaclarEkrani> createState() =>
      _TarayiciVeIlaclarEkraniState();
}

class _TarayiciVeIlaclarEkraniState extends State<TarayiciVeIlaclarEkrani> {
  List<IlacModeli> _ilaclar = [];
  List<EtkilesimUyariModeli> _genelUyarilar = [];
  bool _yukleniyor = true;
  bool _taramaYapiliyor = false;

  String _aramaMetni = '';
  String _filtre = 'Tümü'; // 'Tümü', 'Aktif', 'Kritik Stok'
  OcrTaramaSonucu? _sonTarama;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  @override
  void didUpdateWidget(covariant TarayiciVeIlaclarEkrani oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.veriSurumu != widget.veriSurumu) {
      _verileriYukle();
    }
  }

  /// Tüm ilaçları SQLite'tan okur ve mevcut ilaçlar arasındaki etkileşimleri denetler.
  Future<void> _verileriYukle() async {
    final liste = await VeritabaniYardimcisi.ornek.tumIlaclariGetir();

    // Mevcut aktif ilaçlar arasında etkileşim veya aç/tok çakışması varsa özet çıkar
    final bulunanUyarilar = <EtkilesimUyariModeli>[];
    final gorulenBasliklar = <String>{};
    for (final ilac in liste.where((i) => i.aktifMi)) {
      final sonuclar = EtkilesimMotoru.analizEt(
        adayIlac: ilac,
        mevcutIlaclar: liste,
      );
      for (final u in sonuclar) {
        if (gorulenBasliklar.add(u.baslik)) {
          bulunanUyarilar.add(u);
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _ilaclar = liste;
      _genelUyarilar = bulunanUyarilar;
      _yukleniyor = false;
    });
  }

  /// Kamera veya galeriden fotoğraf alıp ML Kit OCR + Regex ile ayrıştırır,
  /// ardından dolu olarak İlaç Ekleme Formu'nu açar.
  Future<void> _kutuTara(ImageSource kaynak) async {
    setState(() => _taramaYapiliyor = true);
    try {
      final sonuc = await OcrAyristirmaServisi.ornek
          .fotograftanTara(kaynak: kaynak);
      if (!mounted) return;
      setState(() => _taramaYapiliyor = false);

      if (sonuc == null) return; // Kullanıcı kamera/galeriyi iptal etti
      setState(() => _sonTarama = sonuc);
      await _taramaSonucunuIsle(sonuc);
    } catch (hata) {
      if (!mounted) return;
      setState(() => _taramaYapiliyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tarama sırasında hata oluştu: $hata'),
          backgroundColor: UygulamaTemasi.tehlikeKirmizi,
        ),
      );
    }
  }

  /// OCR taraması bittiğinde bilgi bankasında eşleşme varsa önce tüm prospektüs
  /// bilgilerini gösteren İlaç Bilgi Kartı'nı açar; kullanıcı "İlaçlarıma Ekle"
  /// derse dolu formu açar. Eşleşme yoksa doğrudan formu açar.
  Future<void> _taramaSonucunuIsle(OcrTaramaSonucu sonuc) async {
    if (sonuc.bilgiBankasindaBulunduMu) {
      final ekleOnayi = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => IlacDetayEkrani(
            ilacBilgisi: sonuc.ilacBilgisi,
            fotografYolu: sonuc.fotografYolu,
            eklemeModu: true,
            gosterilecekDoz: sonuc.dozMiktari,
            gosterilecekAdet: sonuc.toplamTablet,
          ),
        ),
      );
      if (ekleOnayi == true && mounted) {
        await _ilacFormuAc(ocrSonucu: sonuc);
      }
      return;
    }

    if (!sonuc.veriBulunduMu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Fotoğraftan net yazı okunamadı; formu elle düzenleyebilirsiniz.',
          ),
        ),
      );
    }
    await _ilacFormuAc(ocrSonucu: sonuc);
  }

  /// Kayıtlı bir ilacın Akıllı Prospektüs (Bilgi Kartı) ekranını açar.
  void _ilacDetayiniAc(IlacModeli ilac) {
    final bilgi = TurkiyeIlacBilgiBankasi.metindenIlacBul(
      '${ilac.ilacAdi} ${ilac.etkenMadde}',
    );
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => IlacDetayEkrani(
          ilacBilgisi: bilgi,
          kayitliIlac: ilac,
          onDuzenle: () {
            Navigator.pop(context);
            _ilacFormuAc(duzenlenecek: ilac);
          },
        ),
      ),
    );
  }

  /// İlaç Ekleme veya Düzenleme formunu açar; kaydedilirse SQLite ve bildirimleri günceller.
  Future<void> _ilacFormuAc({
    IlacModeli? duzenlenecek,
    OcrTaramaSonucu? ocrSonucu,
  }) async {
    final sonuc = await Navigator.push<IlacModeli>(
      context,
      MaterialPageRoute(
        builder: (_) => IlacFormPenceresi(
          duzenlenecekIlac: duzenlenecek,
          ocrSonucu: ocrSonucu,
          mevcutIlaclar: _ilaclar,
        ),
      ),
    );

    if (sonuc == null) return;

    if (duzenlenecek == null) {
      // CREATE: Yeni ilaç ekle ve günlük bildirimlerini kur
      final yeniId = await VeritabaniYardimcisi.ornek.ilacEkle(sonuc);
      await BildirimServisi.ornek
          .ilacBildirimleriniPlanla(sonuc.copyWith(id: yeniId));
    } else {
      // UPDATE: Mevcut ilacı güncelle ve bildirimlerini yenile
      await VeritabaniYardimcisi.ornek.ilacGuncelle(sonuc);
      await BildirimServisi.ornek.ilacBildirimleriniPlanla(sonuc);
    }

    widget.onVeriDegisti();
    await _verileriYukle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          duzenlenecek == null
              ? '${sonuc.ilacAdi} kaydedildi ve hatırlatıcıları kuruldu.'
              : '${sonuc.ilacAdi} güncellendi.',
        ),
        backgroundColor: UygulamaTemasi.vurguYesil,
      ),
    );
  }

  /// DELETE: Onay diyaloğu sonrası ilacı veritabanından ve bildirimlerden siler.
  Future<void> _ilacSil(IlacModeli ilac) async {
    if (ilac.id == null) return;

    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlacı Sil'),
        content: Text(
          '"${ilac.ilacAdi}" kaydını ve ilişkili doz hatırlatıcılarını silmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: UygulamaTemasi.tehlikeKirmizi,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (onay != true) return;

    await BildirimServisi.ornek.ilacBildirimleriniIptalEt(ilac.id!);
    await VeritabaniYardimcisi.ornek.ilacSil(ilac.id!);
    widget.onVeriDegisti();
    await _verileriYukle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${ilac.ilacAdi} silindi.')),
    );
  }

  /// Arama ve filtre seçimine göre gösterilecek ilaç listesini süzer.
  List<IlacModeli> get _filtrelenmisIlaclar {
    return _ilaclar.where((ilac) {
      if (_filtre == 'Aktif' && !ilac.aktifMi) return false;
      if (_filtre == 'Kritik Stok' && !ilac.kritikStokMu) return false;

      if (_aramaMetni.isNotEmpty) {
        final q = _aramaMetni.toLowerCase();
        final eslesti = ilac.ilacAdi.toLowerCase().contains(q) ||
            ilac.etkenMadde.toLowerCase().contains(q) ||
            ilac.dozMiktari.toLowerCase().contains(q);
        if (!eslesti) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final sktBicim = DateFormat('dd.MM.yyyy');
    final liste = _filtrelenmisIlaclar;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kutu Tarayıcı & İlaçlar'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: UygulamaTemasi.anaRenk,
        foregroundColor: Colors.white,
        onPressed: () => _ilacFormuAc(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Elle Ekle'),
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
              children: [
                // 1. AKILLI KUTU TARAYICI (OCR + REGEX) KARTI
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.document_scanner_rounded,
                              color: UygulamaTemasi.anaRenk,
                              size: 26,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Akıllı İlaç Kutusu Tarayıcı (OCR)',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'İlaç kutusunun ön yüzünü kameraya okutun; OCR + Türkiye İlaç Bilgi Bankası etken madde, kullanım amacı, aç/tok, saatler, uyarılar ve yan etkileri otomatik getirsin.',
                          style: TextStyle(fontSize: 13.5),
                        ),
                        const SizedBox(height: 12),
                        if (_taramaYapiliyor)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  CircularProgressIndicator(),
                                  SizedBox(height: 8),
                                  Text('Kutu üzerindeki yazılar okunuyor...'),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          Row(
                            children: [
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
                                      _kutuTara(ImageSource.camera),
                                  icon: const Icon(Icons.camera_alt_rounded,
                                      size: 18),
                                  label: const Text(
                                    'Kameradan Tara',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _kutuTara(ImageSource.gallery),
                                  icon: const Icon(Icons.photo_library_rounded,
                                      size: 18),
                                  label: const Text(
                                    'Galeriden Seç',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Son OCR taramasından okunan ham metin özeti
                        if (_sonTarama != null &&
                            _sonTarama!.hamMetin.isNotEmpty) ...[
                          const Divider(height: 20),
                          Text(
                            'Son Okunan Kutu Özeti: '
                            '${_sonTarama!.ilacAdi ?? "-"} | '
                            '${_sonTarama!.dozMiktari ?? "-"} | '
                            '${_sonTarama!.toplamTablet ?? "-"} tablet',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: UygulamaTemasi.anaRenk,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // 2. MEVCUT İLAÇLAR ARASI AKTİF ETKİLEŞİM / ÇAKIŞMA UYARILARI
                if (_genelUyarilar.isNotEmpty) ...[
                  const Text(
                    'Aktif Güvenlik & Etkileşim Uyarıları',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  ..._genelUyarilar
                      .take(3)
                      .map((u) => EtkilesimUyariKarti(uyari: u)),
                  const SizedBox(height: 6),
                ],

                // 3. ARAMA VE FİLTRE ÇUBUĞU
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'İlaç adı, etken madde veya doz ara...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                  onChanged: (deger) => setState(() => _aramaMetni = deger),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Tümü', 'Aktif', 'Kritik Stok'].map((secenek) {
                    return ChoiceChip(
                      label: Text(secenek),
                      selected: _filtre == secenek,
                      onSelected: (_) => setState(() => _filtre = secenek),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),

                // 4. KAYITLI İLAÇLARIM LİSTESİ (CRUD)
                Text(
                  'Kayıtlı İlaçlarım (${liste.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),

                if (liste.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'Bu filtreye uygun kayıtlı ilaç bulunamadı.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  ...liste.map(
                    (ilac) => Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _ilacDetayiniAc(ilac),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: ilac.aktifMi
                                      ? UygulamaTemasi.anaRenk
                                          .withValues(alpha: 0.14)
                                      : Colors.grey.shade200,
                                  child: Icon(
                                    Icons.medication_rounded,
                                    color: ilac.aktifMi
                                        ? UygulamaTemasi.anaRenk
                                        : Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${ilac.ilacAdi} (${ilac.dozMiktari})',
                                        style: const TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      if (ilac.etkenMadde.isNotEmpty)
                                        Text(
                                          ilac.etkenMadde,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Prospektüs Bilgisi',
                                  icon: const Icon(
                                    Icons.menu_book_rounded,
                                    color: UygulamaTemasi.anaRenk,
                                  ),
                                  onPressed: () => _ilacDetayiniAc(ilac),
                                ),
                                IconButton(
                                  tooltip: 'Düzenle',
                                  icon: const Icon(Icons.edit_rounded),
                                  onPressed: () =>
                                      _ilacFormuAc(duzenlenecek: ilac),
                                ),
                                IconButton(
                                  tooltip: 'Sil',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: UygulamaTemasi.tehlikeKirmizi,
                                  ),
                                  onPressed: () => _ilacSil(ilac),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                Chip(
                                  label: Text(ilac.kullanimKosulu),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Chip(
                                  label: Text(
                                    'Saatler: ${ilac.kullanimSaatleri.join(", ")}',
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Chip(
                                  label: Text(
                                    'Stok: ${ilac.kalanTablet}/${ilac.toplamTablet}',
                                    style: TextStyle(
                                      color: ilac.kritikStokMu
                                          ? Colors.white
                                          : null,
                                      fontWeight: ilac.kritikStokMu
                                          ? FontWeight.w700
                                          : null,
                                    ),
                                  ),
                                  backgroundColor: ilac.kritikStokMu
                                      ? UygulamaTemasi.tehlikeKirmizi
                                      : null,
                                  visualDensity: VisualDensity.compact,
                                ),
                                if (ilac.sktTarihi != null)
                                  Chip(
                                    label: Text(
                                      'SKT: ${sktBicim.format(ilac.sktTarihi!)}',
                                      style: TextStyle(
                                        color: ilac.sktGecmisMi
                                            ? Colors.white
                                            : null,
                                      ),
                                    ),
                                    backgroundColor: ilac.sktGecmisMi
                                        ? UygulamaTemasi.tehlikeKirmizi
                                        : ilac.sktYaklasiyorMu
                                            ? UygulamaTemasi.uyariTuruncu
                                                .withValues(alpha: 0.25)
                                            : null,
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                  ),
              ],
            ),
    );
  }
}
