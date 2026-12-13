// ============================================================================
// Dosya: lib/services/bildirim_servisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Cihazın yerel bildirim ve titreşim donanımını yönetir.
//   1. Günlük ilaç saati hatırlatıcıları
//   2. Gecikme toleranslı erteleme bildirimi (varsayılan 15 dk sonra titreşimli)
//   3. Akıllı stok bitiş uyarısı (son 3 tablet kaldığında "Eczaneye gitme zamanı")
//   4. Canlı sunumda hemen gösterilebilecek 5 saniyelik test bildirimi
// Neden böyle yaptık?: Android 13+ bildirim izinlerini ve Android 14+ kesin alarm
// kısıtlamalarını güvenli try/catch + fallback (inexactAllowWhileIdle) ile
// yönettiğimiz için uygulama hiçbir Android sürümünde çökmez.
// ============================================================================

import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/ilac_modeli.dart';

/// Yerel bildirimleri ve titreşimli hatırlatıcıları yöneten Singleton servis.
class BildirimServisi {
  static final BildirimServisi ornek = BildirimServisi._dahili();
  BildirimServisi._dahili();

  final FlutterLocalNotificationsPlugin _bildirimEklentisi =
      FlutterLocalNotificationsPlugin();

  bool _baslatildi = false;

  // Android bildirim kanalı sabitleri
  static const String _dozKanalId = 'kututarayici_doz_kanali';
  static const String _stokKanalId = 'kututarayici_stok_kanali';

  /// Uygulama başlarken saat dilimi verilerini yükler ve Android bildirim kanalını kurar.
  Future<void> baslat() async {
    if (_baslatildi) return;

    // Türkiye saat dilimi (Europe/Istanbul) zamanlanmış bildirimler için ayarlanır
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidAyar = AndroidInitializationSettings('@mipmap/ic_launcher');
    const baslangicAyari = InitializationSettings(android: androidAyar);

    await _bildirimEklentisi.initialize(baslangicAyari);

    // Android 13 (API 33) ve sonrası için çalışma zamanı bildirim izni istenir
    final androidUygulama =
        _bildirimEklentisi.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidUygulama?.requestNotificationsPermission();

    _baslatildi = true;
  }

  /// İlaç saatleri için özel titreşim desenli Android bildirim detayını üretir.
  NotificationDetails _dozBildirimDetayi() {
    // 0 ms bekle, 400 ms titre, 200 ms bekle, 400 ms titre (yaşlı kullanıcılar fark etsin diye)
    final titresimDeseni = Int64List.fromList([0, 400, 200, 400]);

    final androidDetay = AndroidNotificationDetails(
      _dozKanalId,
      'İlaç Doz Hatırlatıcıları',
      channelDescription: 'Günlük ilaç saatleri ve gecikme erteleme bildirimleri',
      importance: Importance.max,
      priority: Priority.high,
      enableVibration: true,
      vibrationPattern: titresimDeseni,
      playSound: true,
    );

    return NotificationDetails(android: androidDetay);
  }

  /// Kritik stok (son 3 hap) ve SKT uyarıları için ayrı kanal detayı.
  NotificationDetails _stokBildirimDetayi() {
    const androidDetay = AndroidNotificationDetails(
      _stokKanalId,
      'Stok ve SKT Uyarıları',
      channelDescription: 'Son 3 tablet eczane uyarısı ve SKT hatırlatmaları',
      importance: Importance.high,
      priority: Priority.high,
      enableVibration: true,
    );
    return const NotificationDetails(android: androidDetay);
  }

  /// Bir ilacın tüm kullanım saatleri için günlük tekrarlayan bildirimleri kurar.
  Future<void> ilacBildirimleriniPlanla(IlacModeli ilac) async {
    if (ilac.id == null) return;
    await baslat();

    // Önce bu ilaca ait eski bildirimleri temizle
    await ilacBildirimleriniIptalEt(ilac.id!);
    if (!ilac.aktifMi) return;

    for (var i = 0; i < ilac.kullanimSaatleri.length; i++) {
      final saatParca = ilac.kullanimSaatleri[i].split(':');
      if (saatParca.length != 2) continue;

      final saat = int.tryParse(saatParca[0]);
      final dakika = int.tryParse(saatParca[1]);
      if (saat == null || dakika == null) continue;

      final bildirimId = ilac.id! * 100 + i;
      final hedefZaman = _sonrakiSaatZamani(saat, dakika);

      await _guvenliZamanla(
        id: bildirimId,
        baslik: 'İlaç Vakti: ${ilac.ilacAdi} (${ilac.dozMiktari})',
        icerik:
            '${ilac.kullanimKosulu} alınacak. Kalan stok: ${ilac.kalanTablet} tablet.',
        zaman: hedefZaman,
        detay: _dozBildirimDetayi(),
        gunlukTekrar: true,
      );
    }
  }

  /// GECİKME TOLERANSLI BİLDİRİM: Kullanıcı "15 dk Ertele" dediğinde veya ilacı
  /// saatinde içmediğinde belirlenen dakika sonra titreşimli tekrar uyarı kurar.
  Future<void> ertelemeBildirimiKur({
    required IlacModeli ilac,
    required int gecikmeDakika,
  }) async {
    await baslat();
    final hedefZaman =
        tz.TZDateTime.now(tz.local).add(Duration(minutes: gecikmeDakika));
    final bildirimId = (ilac.id ?? 1) * 1000 + 77;

    await _guvenliZamanla(
      id: bildirimId,
      baslik: 'Hatırlatma (Ertelenen Doz): ${ilac.ilacAdi}',
      icerik:
          '$gecikmeDakika dakika önce ertelediğiniz ${ilac.dozMiktari} (${ilac.kullanimKosulu}) dozunu almayı unutmayın!',
      zaman: hedefZaman,
      detay: _dozBildirimDetayi(),
      gunlukTekrar: false,
    );
  }

  /// AKILLI STOK BİTİŞ UYARISI: Son 3 tablet (veya daha az) kaldığında anında bildirim gönderir.
  Future<void> kritikStokBildirimiGoster(IlacModeli ilac) async {
    await baslat();
    final mesaj = ilac.kalanTablet <= 0
        ? '${ilac.ilacAdi} stoğu tamamen tükendi! En kısa sürede eczaneden yenileyiniz.'
        : '${ilac.ilacAdi} için son ${ilac.kalanTablet} tablet kaldı. Eczaneye gitme zamanı!';

    await _bildirimEklentisi.show(
      (ilac.id ?? 1) * 1000 + 88,
      'Eczaneye Gitme Zamanı: ${ilac.ilacAdi}',
      mesaj,
      _stokBildirimDetayi(),
    );
  }

  /// CANLI SUNUM TEST BUTONU: Ayarlar ekranından basıldığında 5 saniye sonra
  /// gerçek bir titreşimli Android bildirimi gönderir (sınıfta demo yapmak için).
  Future<void> demoTestBildirimiGonder({int saniye = 5}) async {
    await baslat();
    final hedefZaman =
        tz.TZDateTime.now(tz.local).add(Duration(seconds: saniye));

    await _guvenliZamanla(
      id: 99999,
      baslik: 'KutuTarayıcı Pro - İlaç Vakti Demosu',
      icerik:
          'Coraspin 100 mg (Tok Karnına) — Gecikme toleranslı titreşimli bildirim aktif!',
      zaman: hedefZaman,
      detay: _dozBildirimDetayi(),
      gunlukTekrar: false,
    );
  }

  /// Bir ilaç silindiğinde veya pasife alındığında ona ait tüm planlı bildirimleri iptal eder.
  Future<void> ilacBildirimleriniIptalEt(int ilacId) async {
    for (var i = 0; i < 10; i++) {
      await _bildirimEklentisi.cancel(ilacId * 100 + i);
    }
  }

  /// Android 14+ cihazlarda "Exact Alarm" izni kullanıcı tarafından kapatılmışsa
  /// uygulamanın çökmesini önlemek için otomatik olarak inexact moda geçer.
  Future<void> _guvenliZamanla({
    required int id,
    required String baslik,
    required String icerik,
    required tz.TZDateTime zaman,
    required NotificationDetails detay,
    required bool gunlukTekrar,
  }) async {
    final eslesmeBileseni = gunlukTekrar ? DateTimeComponents.time : null;
    try {
      await _bildirimEklentisi.zonedSchedule(
        id,
        baslik,
        icerik,
        zaman,
        detay,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: eslesmeBileseni,
      );
    } catch (hata) {
      debugPrint('Exact alarm izni yok, inexact moda geçiliyor: $hata');
      await _bildirimEklentisi.zonedSchedule(
        id,
        baslik,
        icerik,
        zaman,
        detay,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: eslesmeBileseni,
      );
    }
  }

  /// Verilen saat:dakika bugün geçtiyse yarının aynı saatini hesaplar.
  tz.TZDateTime _sonrakiSaatZamani(int saat, int dakika) {
    final simdi = tz.TZDateTime.now(tz.local);
    var hedef =
        tz.TZDateTime(tz.local, simdi.year, simdi.month, simdi.day, saat, dakika);
    if (hedef.isBefore(simdi)) {
      hedef = hedef.add(const Duration(days: 1));
    }
    return hedef;
  }
}
