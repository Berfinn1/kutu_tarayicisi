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

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/ilac_modeli.dart';

/// Yerel bildirimleri ve alarm sesli hatırlatıcıları yöneten Singleton servis.
class BildirimServisi {
  static final BildirimServisi ornek = BildirimServisi._dahili();
  BildirimServisi._dahili();

  final FlutterLocalNotificationsPlugin _bildirimEklentisi =
      FlutterLocalNotificationsPlugin();

  bool _baslatildi = false;

  // Android bildirim kanalı sabitleri (Alarm sesi aktif olması için v2 kanal kimliği)
  static const String _dozKanalId = 'kututarayici_alarm_kanali_v2';
  static const String _stokKanalId = 'kututarayici_stok_kanali';

  Future<void> baslat() async {
    if (_baslatildi) return;

    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidAyar = AndroidInitializationSettings('@mipmap/ic_launcher');
    const baslangicAyari = InitializationSettings(android: androidAyar);

    await _bildirimEklentisi.initialize(baslangicAyari);

    final androidUygulama =
        _bildirimEklentisi.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidUygulama?.requestNotificationsPermission();

    _baslatildi = true;
  }

  /// İlaç saatleri için hem telefonun yerleşik alarm sesini çalan hem de titreşim veren bildirim detayı.
  NotificationDetails _dozBildirimDetayi() {
    final titresimDeseni = Int64List.fromList([0, 600, 250, 600, 250, 600]);

    final androidDetay = AndroidNotificationDetails(
      _dozKanalId,
      'İlaç Alarm Hatırlatıcıları',
      channelDescription: 'İlaç saatleri için yüksek sesli alarm ve titreşim uyarıları',
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      playSound: true,
      enableVibration: true,
      vibrationPattern: titresimDeseni,
      fullScreenIntent: true,
      // Kullanıcı bildirimi kapatana veya dokunana kadar alarm sesi devam eder
      additionalFlags: Int32List.fromList(<int>[4]), // FLAG_INSISTENT (4)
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
      playSound: true,
    );
    return const NotificationDetails(android: androidDetay);
  }

  /// Bir ilacın seçili günleri ve saatleri için tekrarlayan alarm bildirimlerini kurar.
  Future<void> ilacBildirimleriniPlanla(IlacModeli ilac) async {
    if (ilac.id == null) return;
    await baslat();

    await ilacBildirimleriniIptalEt(ilac.id!);
    if (!ilac.aktifMi) return;

    for (var i = 0; i < ilac.kullanimSaatleri.length; i++) {
      final saatParca = ilac.kullanimSaatleri[i].split(':');
      if (saatParca.length != 2) continue;

      final saat = int.tryParse(saatParca[0]);
      final dakika = int.tryParse(saatParca[1]);
      if (saat == null || dakika == null) continue;

      if (ilac.herGunMu) {
        // Her gün kullanılıyorsa günlük tekrar
        final bildirimId = ilac.id! * 100 + i;
        final hedefZaman = _sonrakiSaatZamani(saat, dakika);

        await _guvenliZamanla(
          id: bildirimId,
          baslik: 'İlaç Alarmı: ${ilac.ilacAdi} (${ilac.dozMiktari})',
          icerik:
              '${ilac.kullanimKosulu} alınacak. Kalan stok: ${ilac.kalanTablet} tablet.',
          zaman: hedefZaman,
          detay: _dozBildirimDetayi(),
          eslesmeBileseni: DateTimeComponents.time,
        );
      } else {
        // Sadece seçili haftanın günlerinde haftalık tekrar
        for (final gun in ilac.kullanimGunleri) {
          final bildirimId = ilac.id! * 100 + i * 10 + gun;
          final hedefZaman = _sonrakiHaftaGunuZamani(gun, saat, dakika);

          await _guvenliZamanla(
            id: bildirimId,
            baslik: 'İlaç Alarmı: ${ilac.ilacAdi} (${ilac.dozMiktari})',
            icerik:
                '${ilac.kullanimKosulu} alınacak. Kalan stok: ${ilac.kalanTablet} tablet.',
            zaman: hedefZaman,
            detay: _dozBildirimDetayi(),
            eslesmeBileseni: DateTimeComponents.dayOfWeekAndTime,
          );
        }
      }
    }
  }

  /// GECİKME TOLERANSLI ALARM: Kullanıcı "Ertele" dediğinde belirlenen dakika sonra alarm çalar.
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
      baslik: 'Ertelenen İlaç Alarmı: ${ilac.ilacAdi}',
      icerik:
          '$gecikmeDakika dakika önce ertelediğiniz ${ilac.dozMiktari} (${ilac.kullanimKosulu}) dozunu almayı unutmayın!',
      zaman: hedefZaman,
      detay: _dozBildirimDetayi(),
      eslesmeBileseni: null,
    );
  }

  /// AKILLI STOK BİTİŞ UYARISI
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

  /// CANLI SUNUM TEST BUTONU
  Future<void> demoTestBildirimiGonder({int saniye = 5}) async {
    await baslat();
    final hedefZaman =
        tz.TZDateTime.now(tz.local).add(Duration(seconds: saniye));

    await _guvenliZamanla(
      id: 99999,
      baslik: 'KutuTarayıcı Pro - İlaç Alarmı Demosu',
      icerik:
          'Coraspin 100 mg (Tok Karnına) — Sesli alarm ve titreşimli hatırlatıcı aktif!',
      zaman: hedefZaman,
      detay: _dozBildirimDetayi(),
      eslesmeBileseni: null,
    );
  }

  /// Bir ilaç silindiğinde veya güncellendiğinde ona ait tüm planlı alarmları iptal eder.
  Future<void> ilacBildirimleriniIptalEt(int ilacId) async {
    for (var i = 0; i < 10; i++) {
      await _bildirimEklentisi.cancel(ilacId * 100 + i);
      for (var gun = 1; gun <= 7; gun++) {
        await _bildirimEklentisi.cancel(ilacId * 100 + i * 10 + gun);
      }
    }
  }

  Future<void> _guvenliZamanla({
    required int id,
    required String baslik,
    required String icerik,
    required tz.TZDateTime zaman,
    required NotificationDetails detay,
    required DateTimeComponents? eslesmeBileseni,
  }) async {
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

  tz.TZDateTime _sonrakiSaatZamani(int saat, int dakika) {
    final simdi = tz.TZDateTime.now(tz.local);
    var hedef =
        tz.TZDateTime(tz.local, simdi.year, simdi.month, simdi.day, saat, dakika);
    if (hedef.isBefore(simdi)) {
      hedef = hedef.add(const Duration(days: 1));
    }
    return hedef;
  }

  /// Seçilen haftanın günü (1=Pzt .. 7=Paz) ve saati için bir sonraki en yakın zamanı hesaplar.
  tz.TZDateTime _sonrakiHaftaGunuZamani(int hedefGun, int saat, int dakika) {
    final simdi = tz.TZDateTime.now(tz.local);
    var hedef =
        tz.TZDateTime(tz.local, simdi.year, simdi.month, simdi.day, saat, dakika);
    while (hedef.weekday != hedefGun || hedef.isBefore(simdi)) {
      hedef = hedef.add(const Duration(days: 1));
    }
    return hedef;
  }
}
