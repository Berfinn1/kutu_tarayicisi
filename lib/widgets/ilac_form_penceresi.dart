// ============================================================================
// Dosya: lib/widgets/ilac_form_penceresi.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: Yeni ilaç ekleme veya mevcut ilacı güncelleme formunu sunar.
// Önemli özellikleri:
//   - OCR taramasından gelen verileri otomatik alanlara doldurur.
//   - Form doğrulama (boş ilaç adı, geçersiz tablet sayısı engelleme) yapar.
//   - Kullanıcı bilgileri doldururken ANLIK olarak EtkilesimMotoru'nu çalıştırır
//     ve etkileşim/aç-tok çakışması/SKT uyarılarını kaydetmeden önce gösterir.
// Neden böyle yaptık?: İlaç ekleme ve düzenleme ekranlarını tek formda birleştirmek
// hem kullanıcı tutarlılığı sağlar hem de kod bakımını kolaylaştırır.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/etkilesim_uyari_modeli.dart';
import '../models/ilac_modeli.dart';
import '../services/etkilesim_motoru.dart';
import '../services/ocr_ayristirma_servisi.dart';
import '../theme/uygulama_temasi.dart';
import 'etkilesim_uyari_karti.dart';

/// İlaç ekleme veya düzenleme için açılan tam ekran form sayfası.
/// Kaydedildiğinde oluşturulan/güncellenen IlacModeli nesnesini geri döndürür.
class IlacFormPenceresi extends StatefulWidget {
  /// Düzenleme modundaysa mevcut ilaç nesnesi verilir; yeni kayıtta null olur.
  final IlacModeli? duzenlenecekIlac;

  /// OCR taramasından geldiyse ayrıştırılan alanlar bu nesne ile önceden doldurulur.
  final OcrTaramaSonucu? ocrSonucu;

  /// Anlık etkileşim ve aç/tok çakışma kontrolü için mevcut kayıtlı ilaçlar.
  final List<IlacModeli> mevcutIlaclar;

  const IlacFormPenceresi({
    super.key,
    this.duzenlenecekIlac,
    this.ocrSonucu,
    required this.mevcutIlaclar,
  });

  @override
  State<IlacFormPenceresi> createState() => _IlacFormPenceresiState();
}

class _IlacFormPenceresiState extends State<IlacFormPenceresi> {
  final _formAnahtari = GlobalKey<FormState>();

  late final TextEditingController _adKontrol;
  late final TextEditingController _etkenMaddeKontrol;
  late final TextEditingController _dozKontrol;
  late final TextEditingController _toplamTabletKontrol;
  late final TextEditingController _kalanTabletKontrol;
  late final TextEditingController _notKontrol;

  String _kullanimKosulu = 'Tok Karnına';
  List<String> _saatler = ['09:00'];
  DateTime? _sktTarihi;
  bool _aktifMi = true;

  /// Form değiştikçe güncellenen anlık etkileşim/çakışma/SKT uyarı listesi.
  List<EtkilesimUyariModeli> _anlikUyarilar = [];

  bool get _duzenlemeModu => widget.duzenlenecekIlac != null;

  @override
  void initState() {
    super.initState();
    final ilac = widget.duzenlenecekIlac;
    final ocr = widget.ocrSonucu;

    // Düzenleme modunda mevcut veriyi, OCR modunda taranan veriyi alanlara doldur
    _adKontrol = TextEditingController(
      text: ilac?.ilacAdi ?? ocr?.ilacAdi ?? '',
    );
    _etkenMaddeKontrol = TextEditingController(
      text: ilac?.etkenMadde ?? ocr?.etkenMadde ?? '',
    );
    _dozKontrol = TextEditingController(
      text: ilac?.dozMiktari ?? ocr?.dozMiktari ?? '500 mg',
    );
    final baslangicTablet = ilac?.toplamTablet ?? ocr?.toplamTablet ?? 20;
    _toplamTabletKontrol =
        TextEditingController(text: baslangicTablet.toString());
    _kalanTabletKontrol = TextEditingController(
      text: (ilac?.kalanTablet ?? baslangicTablet).toString(),
    );
    _notKontrol = TextEditingController(text: ilac?.notlar ?? '');

    if (ilac != null) {
      _kullanimKosulu = ilac.kullanimKosulu;
      _saatler = List<String>.from(ilac.kullanimSaatleri);
      if (_saatler.isEmpty) _saatler = ['09:00'];
      _sktTarihi = ilac.sktTarihi;
      _aktifMi = ilac.aktifMi;
    } else if (ocr != null) {
      _sktTarihi = ocr.sktTarihi;
    }

    // İlaç adı veya etken madde değiştikçe etkileşim motorunu canlı çalıştır
    _adKontrol.addListener(_etkilesimleriYenidenHesapla);
    _etkenMaddeKontrol.addListener(_etkilesimleriYenidenHesapla);

    // İlk açılışta (özellikle OCR verisiyle geldiğinde) hemen analiz yap
    _etkilesimleriYenidenHesapla();
  }

  @override
  void dispose() {
    _adKontrol.dispose();
    _etkenMaddeKontrol.dispose();
    _dozKontrol.dispose();
    _toplamTabletKontrol.dispose();
    _kalanTabletKontrol.dispose();
    _notKontrol.dispose();
    super.dispose();
  }

  /// Formdaki güncel alanlardan geçici bir aday ilaç oluşturup EtkilesimMotoru'na sorar.
  void _etkilesimleriYenidenHesapla() {
    final aday = IlacModeli(
      id: widget.duzenlenecekIlac?.id,
      ilacAdi: _adKontrol.text.trim(),
      etkenMadde: _etkenMaddeKontrol.text.trim(),
      dozMiktari: _dozKontrol.text.trim(),
      kullanimKosulu: _kullanimKosulu,
      kullanimSaatleri: _saatler,
      toplamTablet: int.tryParse(_toplamTabletKontrol.text) ?? 20,
      kalanTablet: int.tryParse(_kalanTabletKontrol.text) ?? 20,
      sktTarihi: _sktTarihi,
      aktifMi: _aktifMi,
    );

    final bulunanlar = EtkilesimMotoru.analizEt(
      adayIlac: aday,
      mevcutIlaclar: widget.mevcutIlaclar,
    );

    setState(() {
      _anlikUyarilar = bulunanlar;
    });
  }

  /// Saat seçiciyi açarak ilacın günlük kullanım saatlerine yeni saat ekler.
  Future<void> _saatEkle() async {
    final secilen = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      helpText: 'İlaç Kullanım Saatini Seçin',
    );
    if (secilen == null) return;

    final bicimliSaat =
        '${secilen.hour.toString().padLeft(2, '0')}:${secilen.minute.toString().padLeft(2, '0')}';

    if (!_saatler.contains(bicimliSaat)) {
      setState(() {
        _saatler.add(bicimliSaat);
        _saatler.sort();
      });
      _etkilesimleriYenidenHesapla();
    }
  }

  /// Takvim penceresiyle Son Kullanma Tarihi (SKT) seçtirir.
  Future<void> _sktSec() async {
    final simdi = DateTime.now();
    final secilen = await showDatePicker(
      context: context,
      initialDate: _sktTarihi ?? DateTime(simdi.year + 1, simdi.month, 28),
      firstDate: DateTime(simdi.year - 2),
      lastDate: DateTime(simdi.year + 10),
      helpText: 'Son Kullanma Tarihini (SKT) Seçin',
    );
    if (secilen != null) {
      setState(() {
        _sktTarihi = secilen;
      });
      _etkilesimleriYenidenHesapla();
    }
  }

  /// Formu doğrular; yüksek riskli etkileşim/SKT uyarısı varsa kullanıcıdan onay ister.
  Future<void> _kaydet() async {
    if (!_formAnahtari.currentState!.validate()) return;
    if (_saatler.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('En az bir kullanım saati eklemelisiniz.')),
      );
      return;
    }

    // Yüksek riskli uyarı varsa yanlışlıkla kaydetmeyi önlemek için onay penceresi aç
    final yuksekRiskVar =
        _anlikUyarilar.any((u) => u.seviye == UyariSeviyesi.yuksek);
    if (yuksekRiskVar) {
      final onay = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_rounded, color: UygulamaTemasi.tehlikeKirmizi),
              SizedBox(width: 8),
              Expanded(child: Text('Kritik Güvenlik Uyarısı')),
            ],
          ),
          content: const Text(
            'Bu ilaç için yüksek öncelikli etkileşim veya SKT uyarısı tespit edildi. '
            'Doktor/eczacı bilginiz dahilinde yine de kaydetmek istiyor musunuz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Geri Dön'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: UygulamaTemasi.tehlikeKirmizi,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yine de Kaydet'),
            ),
          ],
        ),
      );
      if (onay != true) return;
    }

    final toplam = int.parse(_toplamTabletKontrol.text.trim());
    final kalan = int.parse(_kalanTabletKontrol.text.trim());

    final sonucIlac = IlacModeli(
      id: widget.duzenlenecekIlac?.id,
      ilacAdi: _adKontrol.text.trim(),
      etkenMadde: _etkenMaddeKontrol.text.trim(),
      dozMiktari: _dozKontrol.text.trim(),
      kullanimKosulu: _kullanimKosulu,
      kullanimSaatleri: List<String>.from(_saatler),
      toplamTablet: toplam,
      kalanTablet: kalan > toplam ? toplam : kalan,
      sktTarihi: _sktTarihi,
      notlar: _notKontrol.text.trim(),
      aktifMi: _aktifMi,
      olusturulmaTarihi: widget.duzenlenecekIlac?.olusturulmaTarihi,
    );

    if (!mounted) return;
    Navigator.pop(context, sonucIlac);
  }

  @override
  Widget build(BuildContext context) {
    final tarihBicim = DateFormat('dd.MM.yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(_duzenlemeModu ? 'İlacı Düzenle' : 'Yeni İlaç Ekle'),
      ),
      body: Form(
        key: _formAnahtari,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // OCR taramasıyla gelindiyse kullanıcıya bilgi bandı göster
            if (widget.ocrSonucu != null)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: UygulamaTemasi.vurguYesil.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: UygulamaTemasi.vurguYesil),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.document_scanner_rounded,
                        color: UygulamaTemasi.vurguYesil),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kutu tarama (OCR + Regex) bilgileri otomatik dolduruldu. Lütfen kontrol edip kaydedin.',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),

            // ANLIK ETKİLEŞİM, AÇ/TOK ÇAKIŞMA VE SKT UYARILARI
            if (_anlikUyarilar.isNotEmpty) ...[
              const Text(
                'Anlık Güvenlik & Etkileşim Analizi',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              const SizedBox(height: 8),
              ..._anlikUyarilar.map((u) => EtkilesimUyariKarti(uyari: u)),
              const SizedBox(height: 8),
            ],

            // 1. İlaç Adı (Zorunlu)
            TextFormField(
              controller: _adKontrol,
              decoration: const InputDecoration(
                labelText: 'İlaç Adı *',
                hintText: 'Örn: Parol, Coraspin, Arveles',
                prefixIcon: Icon(Icons.medication_rounded),
              ),
              validator: (deger) {
                if (deger == null || deger.trim().isEmpty) {
                  return 'Lütfen ilaç adını giriniz.';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // 2. Etken Madde (İsteğe bağlı ama etkileşim motorunu güçlendirir)
            TextFormField(
              controller: _etkenMaddeKontrol,
              decoration: const InputDecoration(
                labelText: 'Etken Madde (Etkileşim Kontrolü İçin)',
                hintText: 'Örn: Parasetamol, İbuprofen, Aspirin',
                prefixIcon: Icon(Icons.science_outlined),
              ),
            ),
            const SizedBox(height: 12),

            // 3. Doz Miktarı
            TextFormField(
              controller: _dozKontrol,
              decoration: const InputDecoration(
                labelText: 'Doz Miktarı *',
                hintText: 'Örn: 500 mg, 50 mcg, 1000 IU',
                prefixIcon: Icon(Icons.scale_outlined),
              ),
              validator: (deger) {
                if (deger == null || deger.trim().isEmpty) {
                  return 'Lütfen doz bilgisini giriniz.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // 4. Aç / Tok Kullanım Koşulu
            const Text(
              'Kullanım Koşulu (Aç / Tok)',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['Aç Karnına', 'Tok Karnına', 'Fark Etmez'].map((kosul) {
                final secili = _kullanimKosulu == kosul;
                return ChoiceChip(
                  label: Text(kosul),
                  selected: secili,
                  onSelected: (_) {
                    setState(() {
                      _kullanimKosulu = kosul;
                    });
                    _etkilesimleriYenidenHesapla();
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // 5. Günlük Kullanım Saatleri
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Günlük Kullanım Saatleri',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                TextButton.icon(
                  onPressed: _saatEkle,
                  icon: const Icon(Icons.add_alarm_rounded),
                  label: const Text('Saat Ekle'),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _saatler.map((saat) {
                return InputChip(
                  avatar: const Icon(Icons.access_time_rounded, size: 18),
                  label: Text(
                    saat,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onDeleted: _saatler.length > 1
                      ? () {
                          setState(() {
                            _saatler.remove(saat);
                          });
                          _etkilesimleriYenidenHesapla();
                        }
                      : null,
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // 6. Kutu İçi Toplam & Kalan Tablet Sayısı
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _toplamTabletKontrol,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kutu Adedi *',
                      hintText: '20',
                    ),
                    validator: (deger) {
                      final sayi = int.tryParse(deger ?? '');
                      if (sayi == null || sayi < 1) {
                        return 'Geçerli sayı girin';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _kalanTabletKontrol,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kalan Tablet *',
                      hintText: '20',
                    ),
                    validator: (deger) {
                      final sayi = int.tryParse(deger ?? '');
                      if (sayi == null || sayi < 0) {
                        return 'Geçerli sayı girin';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 7. Son Kullanma Tarihi (SKT) Seçici
            Card(
              child: ListTile(
                leading: const Icon(Icons.event_available_rounded),
                title: const Text('Son Kullanma Tarihi (SKT)'),
                subtitle: Text(
                  _sktTarihi != null
                      ? tarihBicim.format(_sktTarihi!)
                      : 'Belirtilmedi (Seçmek için dokunun)',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_sktTarihi != null)
                      IconButton(
                        tooltip: 'SKT Temizle',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _sktTarihi = null;
                          });
                          _etkilesimleriYenidenHesapla();
                        },
                      ),
                    const Icon(Icons.calendar_month_rounded),
                  ],
                ),
                onTap: _sktSec,
              ),
            ),
            const SizedBox(height: 12),

            // 8. Notlar
            TextFormField(
              controller: _notKontrol,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Kullanım Notu (İsteğe Bağlı)',
                hintText: 'Örn: Bol su ile yutulacak, süt ile içilmez.',
                prefixIcon: Icon(Icons.note_alt_outlined),
              ),
            ),
            const SizedBox(height: 12),

            // 9. Aktiflik Anahtarı
            SwitchListTile(
              title: const Text('Aktif Kullanımda'),
              subtitle: const Text(
                'Kapatılırsa günlük takvimde ve bildirimlerde görünmez.',
              ),
              value: _aktifMi,
              onChanged: (yeni) => setState(() => _aktifMi = yeni),
            ),
            const SizedBox(height: 20),

            // Kaydet Butonu
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: UygulamaTemasi.anaRenk,
                foregroundColor: Colors.white,
              ),
              onPressed: _kaydet,
              icon: const Icon(Icons.save_rounded),
              label: Text(
                _duzenlemeModu ? 'Değişiklikleri Kaydet' : 'İlacı Kaydet',
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
