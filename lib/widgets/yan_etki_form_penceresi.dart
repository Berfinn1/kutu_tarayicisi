// ============================================================================
// Dosya: lib/widgets/yan_etki_form_penceresi.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: Kullanıcının ilaç aldıktan sonra hissettiği yan etkileri (belirti,
// şiddet 1-5 ve açıklama) kolayca ekleyip güncelleyebileceği form penceresidir.
// Neden böyle yaptık?: Yaşlı kullanıcılar uzun metin yazmakta zorlanabileceği
// için sık görülen yan etkileri tek dokunuşla seçilebilir hazır etiketler
// (ChoiceChip) olarak sunduk.
// ============================================================================

import 'package:flutter/material.dart';

import '../models/ilac_modeli.dart';
import '../models/yan_etki_modeli.dart';
import '../theme/uygulama_temasi.dart';

/// Yan etki ekleme ve düzenleme formu (Modal BottomSheet olarak açılır).
class YanEtkiFormPenceresi extends StatefulWidget {
  final List<IlacModeli> ilaclar;
  final YanEtkiModeli? duzenlenecekKayit;

  const YanEtkiFormPenceresi({
    super.key,
    required this.ilaclar,
    this.duzenlenecekKayit,
  });

  @override
  State<YanEtkiFormPenceresi> createState() => _YanEtkiFormPenceresiState();
}

class _YanEtkiFormPenceresiState extends State<YanEtkiFormPenceresi> {
  final _formAnahtari = GlobalKey<FormState>();
  late final TextEditingController _belirtiKontrol;
  late final TextEditingController _aciklamaKontrol;

  late String _seciliIlacAdi;
  int? _seciliIlacId;
  int _siddet = 2;

  /// Tek tıkla seçilebilen yaygın yan etki örnekleri.
  static const List<String> _hizliBelirtiler = [
    'Mide yanması',
    'Mide bulantısı',
    'Baş dönmesi',
    'Baş ağrısı',
    'Uyku hali',
    'Ağız kuruluğu',
    'Halsizlik',
    'Kaşıntı / Döküntü',
  ];

  @override
  void initState() {
    super.initState();
    final kayit = widget.duzenlenecekKayit;
    _belirtiKontrol = TextEditingController(text: kayit?.belirti ?? '');
    _aciklamaKontrol = TextEditingController(text: kayit?.aciklama ?? '');
    _siddet = kayit?.siddet ?? 2;

    if (kayit != null) {
      _seciliIlacAdi = kayit.ilacAdi;
      _seciliIlacId = kayit.ilacId;
    } else if (widget.ilaclar.isNotEmpty) {
      _seciliIlacAdi = widget.ilaclar.first.ilacAdi;
      _seciliIlacId = widget.ilaclar.first.id;
    } else {
      _seciliIlacAdi = 'Genel / Diğer';
      _seciliIlacId = null;
    }
  }

  @override
  void dispose() {
    _belirtiKontrol.dispose();
    _aciklamaKontrol.dispose();
    super.dispose();
  }

  void _kaydet() {
    if (!_formAnahtari.currentState!.validate()) return;

    final sonuc = YanEtkiModeli(
      id: widget.duzenlenecekKayit?.id,
      ilacId: _seciliIlacId,
      ilacAdi: _seciliIlacAdi,
      belirti: _belirtiKontrol.text.trim(),
      siddet: _siddet,
      aciklama: _aciklamaKontrol.text.trim(),
      tarih: widget.duzenlenecekKayit?.tarih ?? DateTime.now(),
    );

    Navigator.pop(context, sonuc);
  }

  @override
  Widget build(BuildContext context) {
    final ilacSecenekleri = <String>[
      ...widget.ilaclar.map((i) => i.ilacAdi),
      if (!widget.ilaclar.any((i) => i.ilacAdi == _seciliIlacAdi) &&
          _seciliIlacAdi != 'Genel / Diğer')
        _seciliIlacAdi,
      'Genel / Diğer',
    ];

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formAnahtari,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.duzenlenecekKayit != null
                    ? 'Yan Etki Kaydını Düzenle'
                    : 'Yeni Yan Etki Kaydı',
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 14),

              // Hangi ilaçla ilişkili olduğu
              DropdownButtonFormField<String>(
                value: _seciliIlacAdi,
                decoration: const InputDecoration(
                  labelText: 'İlişkili İlaç',
                  prefixIcon: Icon(Icons.medication_outlined),
                ),
                items: ilacSecenekleri
                    .toSet()
                    .map(
                      (ad) => DropdownMenuItem<String>(
                        value: ad,
                        child: Text(ad),
                      ),
                    )
                    .toList(),
                onChanged: (yeniAd) {
                  if (yeniAd == null) return;
                  final eslesen = widget.ilaclar
                      .where((i) => i.ilacAdi == yeniAd)
                      .toList();
                  setState(() {
                    _seciliIlacAdi = yeniAd;
                    _seciliIlacId =
                        eslesen.isNotEmpty ? eslesen.first.id : null;
                  });
                },
              ),
              const SizedBox(height: 12),

              // Hızlı belirti seçme etiketleri
              const Text(
                'Hızlı Seçim (İsteğe Bağlı)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _hizliBelirtiler.map((b) {
                  return ActionChip(
                    label: Text(b),
                    onPressed: () {
                      setState(() {
                        _belirtiKontrol.text = b;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              // Belirti başlığı
              TextFormField(
                controller: _belirtiKontrol,
                decoration: const InputDecoration(
                  labelText: 'Yaşanan Belirti *',
                  hintText: 'Örn: Mide yanması, baş dönmesi',
                ),
                validator: (deger) {
                  if (deger == null || deger.trim().isEmpty) {
                    return 'Lütfen yaşanan belirtiyi yazınız.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 1 - 5 Şiddet derecesi kaydırıcısı
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Şiddet Derecesi',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$_siddet / 5',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _siddet >= 4
                          ? UygulamaTemasi.tehlikeKirmizi
                          : UygulamaTemasi.anaRenk,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _siddet.toDouble(),
                min: 1,
                max: 5,
                divisions: 4,
                label: '$_siddet',
                onChanged: (deger) => setState(() => _siddet = deger.round()),
              ),

              // Ek gözlem notu
              TextFormField(
                controller: _aciklamaKontrol,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Detaylı Not (İsteğe Bağlı)',
                  hintText: 'Örn: İlacı içtikten 30 dk sonra başladı.',
                ),
              ),
              const SizedBox(height: 16),

              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: UygulamaTemasi.anaRenk,
                  foregroundColor: Colors.white,
                ),
                onPressed: _kaydet,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  widget.duzenlenecekKayit != null ? 'Güncelle' : 'Kaydet',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
