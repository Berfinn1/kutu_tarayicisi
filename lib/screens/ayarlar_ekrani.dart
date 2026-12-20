// ============================================================================
// Dosya: lib/screens/ayarlar_ekrani.dart
// Sorumlu Rol: 2. Kişi (Arayüz, Ekranlar ve Kullanıcı Deneyimi)
// Amaç: 4. Ekran — Erişilebilirlik & Ayarlar.
// ============================================================================

import 'package:flutter/material.dart';

import '../services/ayarlar_servisi.dart';
import '../theme/uygulama_temasi.dart';

/// 4. Ekran: Erişilebilirlik, Bildirim Ayarları ve Acil Bakıcı Bilgileri.
class AyarlarEkrani extends StatefulWidget {
  final VoidCallback onVeriDegisti;

  const AyarlarEkrani({
    super.key,
    required this.onVeriDegisti,
  });

  @override
  State<AyarlarEkrani> createState() => _AyarlarEkraniState();
}

class _AyarlarEkraniState extends State<AyarlarEkrani> {
  late bool _buyukYazi;
  late int _ertelemeDakika;

  late final TextEditingController _hastaAdiKontrol;
  late final TextEditingController _bakiciAdiKontrol;
  late final TextEditingController _bakiciTelKontrol;

  @override
  void initState() {
    super.initState();
    final ayarlar = AyarlarServisi.ornek;
    _buyukYazi = ayarlar.buyukYaziModu;
    _ertelemeDakika = ayarlar.ertelemeDakika;
    _hastaAdiKontrol = TextEditingController(text: ayarlar.hastaAdi);
    _bakiciAdiKontrol = TextEditingController(text: ayarlar.acilBakiciAdi);
    _bakiciTelKontrol = TextEditingController(text: ayarlar.acilBakiciTelefon);
  }

  @override
  void dispose() {
    _hastaAdiKontrol.dispose();
    _bakiciAdiKontrol.dispose();
    _bakiciTelKontrol.dispose();
    super.dispose();
  }

  /// Hasta ve acil bakıcı bilgilerini SharedPreferences'a kaydeder.
  Future<void> _bakiciBilgileriniKaydet() async {
    await AyarlarServisi.ornek.hastaAdiKaydet(_hastaAdiKontrol.text);
    await AyarlarServisi.ornek.acilBakiciAdiKaydet(_bakiciAdiKontrol.text);
    await AyarlarServisi.ornek.acilBakiciTelefonKaydet(_bakiciTelKontrol.text);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hasta ve acil bakıcı bilgileri kaydedildi.'),
        backgroundColor: UygulamaTemasi.vurguYesil,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Erişilebilirlik & Ayarlar',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. YAŞLI DOSTU BÜYÜK YAZI MODU
          Card(
            child: SwitchListTile(
              secondary: const Icon(
                Icons.accessibility_new_rounded,
                color: UygulamaTemasi.anaRenk,
                size: 30,
              ),
              title: const Text(
                'Büyük Yazı / Yaşlı Dostu Mod',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Tüm ekranlarda yazıları, butonları ve renk kontrastını büyütür.',
              ),
              value: _buyukYazi,
              onChanged: (yeniDeger) async {
                setState(() => _buyukYazi = yeniDeger);
                await AyarlarServisi.ornek.buyukYaziModuKaydet(yeniDeger);
              },
            ),
          ),
          const SizedBox(height: 12),

          // 2. GECİKME TOLERANSLI BİLDİRİM ERTELEME SÜRESİ
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.snooze_rounded,
                            color: UygulamaTemasi.anaRenk),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Gecikme / Erteleme Bildirim Süresi',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'İlaç ertelendiğinde kaç dakika sonra telefonun tekrar uyaracağını seçin:',
                    style: TextStyle(fontSize: 13.5),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [5, 10, 15, 30].map((dk) {
                      return ChoiceChip(
                        label: Text('$dk dakika'),
                        selected: _ertelemeDakika == dk,
                        onSelected: (_) async {
                          setState(() => _ertelemeDakika = dk);
                          await AyarlarServisi.ornek.ertelemeDakikaKaydet(dk);
                          widget.onVeriDegisti();
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 3. HASTA VE ACİL BAKICI BİLGİLERİ
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.contact_phone_rounded,
                            color: UygulamaTemasi.anaRenk),
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hasta & Acil Bakıcı Bilgileri',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Bu bilgiler Doktor / Acil Bakıcı Özet Raporu paylaşılırken başlığa otomatik eklenir.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _hastaAdiKontrol,
                    decoration: const InputDecoration(
                      labelText: 'Hasta Adı Soyadı',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bakiciAdiKontrol,
                    decoration: const InputDecoration(
                      labelText: 'Acil Bakıcı / Yakın Adı',
                      prefixIcon: Icon(Icons.supervisor_account_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bakiciTelKontrol,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Acil Bakıcı Telefon Numarası',
                      hintText: '05XX XXX XX XX',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: UygulamaTemasi.anaRenk,
                        foregroundColor: Colors.white,
                        iconColor: Colors.white,
                      ),
                      onPressed: _bakiciBilgileriniKaydet,
                      icon: const Icon(Icons.save_rounded),
                      label: const Text(
                        'Bilgileri Kaydet',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 4. PROJE KÜNYESİ
          const Card(
            child: ListTile(
              leading: Icon(Icons.school_rounded, color: UygulamaTemasi.anaRenk),
              title: Text(
                'KutuTarayıcı Pro v1.0',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'Atatürk Üniversitesi Bilgisayar Mühendisliği\n'
                '2026-2027 Güz • Mobil Programlama Dönem Projesi',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

