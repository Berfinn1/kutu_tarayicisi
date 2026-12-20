// ============================================================================
// Dosya: lib/database/veritabani_yardimcisi.dart
// Sorumlu Rol: 1. Kişi (Veri, İş Mantığı ve Donanım Servisleri)
// Amaç: Uygulamanın yerel SQLite (sqflite) veritabanını yönetir. Tüm tabloları
// oluşturur ve Ekleme-Listeleme-Güncelleme-Silme (CRUD) işlemlerini yürütür.
// Neden böyle yaptık?: Singleton tasarım deseni kullanarak uygulama boyunca tek
// bir veritabanı bağlantısı açıyoruz; böylece dosya kilitlenmesi ve bellek
// sızıntısı önlenir. İnternet olmadan da tüm veriler telefonda güvenle saklanır.
// ============================================================================

import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/doz_kaydi_modeli.dart';
import '../models/ilac_modeli.dart';
import '../models/yan_etki_modeli.dart';

/// SQLite veritabanı işlemlerini merkezi olarak yürüten Singleton sınıfı.
class VeritabaniYardimcisi {
  static final VeritabaniYardimcisi ornek = VeritabaniYardimcisi._dahili();
  static Database? _veritabani;

  VeritabaniYardimcisi._dahili();

  static const String ilaclarTablosu = 'ilaclar';
  static const String dozKayitlariTablosu = 'doz_kayitlari';
  static const String yanEtkilerTablosu = 'yan_etkiler';

  Future<Database> get veritabani async {
    if (_veritabani != null) return _veritabani!;
    _veritabani = await _veritabaniniBaslat('kutu_tarayici_pro.db');
    return _veritabani!;
  }

  Future<Database> _veritabaniniBaslat(String dosyaAdi) async {
    final veritabaniYolu = await getDatabasesPath();
    final tamYol = join(veritabaniYolu, dosyaAdi);

    return openDatabase(
      tamYol,
      version: 2,
      onCreate: _tablolariOlustur,
      onUpgrade: _veritabaniGuncelle,
    );
  }

  /// Mevcut kurulu veritabanı v1'den v2'ye geçerken veri kaybetmeden sütunu ekler.
  Future<void> _veritabaniGuncelle(
      Database db, int eskiSurum, int yeniSurum) async {
    if (eskiSurum < 2) {
      await db.execute(
        "ALTER TABLE $ilaclarTablosu ADD COLUMN kullanim_gunleri TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7'",
      );
    }
  }

  Future<void> _tablolariOlustur(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $ilaclarTablosu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ilac_adi TEXT NOT NULL,
        etken_madde TEXT,
        doz_miktari TEXT NOT NULL,
        kullanim_kosulu TEXT NOT NULL,
        kullanim_saatleri TEXT NOT NULL,
        kullanim_gunleri TEXT NOT NULL DEFAULT '1,2,3,4,5,6,7',
        toplam_tablet INTEGER NOT NULL,
        kalan_tablet INTEGER NOT NULL,
        skt_tarihi TEXT,
        notlar TEXT,
        aktif_mi INTEGER NOT NULL DEFAULT 1,
        olusturulma_tarihi TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $dozKayitlariTablosu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ilac_id INTEGER NOT NULL,
        tarih TEXT NOT NULL,
        planlanan_saat TEXT NOT NULL,
        durum TEXT NOT NULL,
        islem_zamani TEXT NOT NULL,
        UNIQUE(ilac_id, tarih, planlanan_saat)
      )
    ''');

    await db.execute('''
      CREATE TABLE $yanEtkilerTablosu (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ilac_id INTEGER,
        ilac_adi TEXT NOT NULL,
        belirti TEXT NOT NULL,
        siddet INTEGER NOT NULL,
        aciklama TEXT,
        tarih TEXT NOT NULL
      )
    ''');
  }

  Future<int> ilacEkle(IlacModeli ilac) async {
    final db = await veritabani;
    return db.insert(
      ilaclarTablosu,
      ilac.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<IlacModeli>> tumIlaclariGetir() async {
    final db = await veritabani;
    final satirlar = await db.query(
      ilaclarTablosu,
      orderBy: 'aktif_mi DESC, olusturulma_tarihi DESC',
    );
    return satirlar.map((satir) => IlacModeli.fromMap(satir)).toList();
  }

  Future<List<IlacModeli>> aktifIlaclariGetir() async {
    final db = await veritabani;
    final satirlar = await db.query(
      ilaclarTablosu,
      where: 'aktif_mi = ?',
      whereArgs: [1],
      orderBy: 'ilac_adi ASC',
    );
    return satirlar.map((satir) => IlacModeli.fromMap(satir)).toList();
  }

  Future<int> ilacGuncelle(IlacModeli ilac) async {
    final db = await veritabani;
    return db.update(
      ilaclarTablosu,
      ilac.toMap(),
      where: 'id = ?',
      whereArgs: [ilac.id],
    );
  }

  Future<int> ilacSil(int ilacId) async {
    final db = await veritabani;
    await db.delete(
      dozKayitlariTablosu,
      where: 'ilac_id = ?',
      whereArgs: [ilacId],
    );
    return db.delete(
      ilaclarTablosu,
      where: 'id = ?',
      whereArgs: [ilacId],
    );
  }

  Future<int> stokBirAzalt(IlacModeli ilac) async {
    final yeniStok = ilac.kalanTablet > 0 ? ilac.kalanTablet - 1 : 0;
    final guncelIlac = ilac.copyWith(kalanTablet: yeniStok);
    await ilacGuncelle(guncelIlac);
    return yeniStok;
  }

  Future<int> stokYenile(IlacModeli ilac, int eklenenAdet) async {
    final yeniStok = ilac.kalanTablet + eklenenAdet;
    final yeniToplam =
        yeniStok > ilac.toplamTablet ? yeniStok : ilac.toplamTablet;
    final guncelIlac = ilac.copyWith(
      kalanTablet: yeniStok,
      toplamTablet: yeniToplam,
    );
    await ilacGuncelle(guncelIlac);
    return yeniStok;
  }

  Future<void> dozDurumuKaydet({
    required int ilacId,
    required String tarih,
    required String planlananSaat,
    required String durum,
  }) async {
    final db = await veritabani;
    final kayit = DozKaydiModeli(
      ilacId: ilacId,
      tarih: tarih,
      planlananSaat: planlananSaat,
      durum: durum,
      islemZamani: DateTime.now(),
    );

    await db.insert(
      dozKayitlariTablosu,
      kayit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<DozKaydiModeli>> gunlukDozKayitlariniGetir(String tarih) async {
    final db = await veritabani;
    final satirlar = await db.query(
      dozKayitlariTablosu,
      where: 'tarih = ?',
      whereArgs: [tarih],
    );
    return satirlar.map((satir) => DozKaydiModeli.fromMap(satir)).toList();
  }

  Future<List<DozKaydiModeli>> sonDozKayitlariniGetir({int limit = 30}) async {
    final db = await veritabani;
    final satirlar = await db.query(
      dozKayitlariTablosu,
      orderBy: 'islem_zamani DESC',
      limit: limit,
    );
    return satirlar.map((satir) => DozKaydiModeli.fromMap(satir)).toList();
  }

  Future<int> yanEtkiEkle(YanEtkiModeli kayit) async {
    final db = await veritabani;
    return db.insert(
      yanEtkilerTablosu,
      kayit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<YanEtkiModeli>> tumYanEtkileriGetir() async {
    final db = await veritabani;
    final satirlar = await db.query(
      yanEtkilerTablosu,
      orderBy: 'tarih DESC',
    );
    return satirlar.map((satir) => YanEtkiModeli.fromMap(satir)).toList();
  }

  Future<int> yanEtkiGuncelle(YanEtkiModeli kayit) async {
    final db = await veritabani;
    return db.update(
      yanEtkilerTablosu,
      kayit.toMap(),
      where: 'id = ?',
      whereArgs: [kayit.id],
    );
  }

  Future<int> yanEtkiSil(int id) async {
    final db = await veritabani;
    return db.delete(
      yanEtkilerTablosu,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> demoVerileriYukle() async {
    final simdi = DateTime.now();

    final ornekIlaclar = [
      IlacModeli(
        ilacAdi: 'Coraspin',
        etkenMadde: 'Asetilsalisilik Asit (Aspirin)',
        dozMiktari: '100 mg',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['09:00'],
        kullanimGunleri: [1, 2, 3, 4, 5, 6, 7],
        toplamTablet: 30,
        kalanTablet: 3,
        sktTarihi: DateTime(simdi.year + 1, 6, 30),
        notlar: 'Kahvaltıdan sonra bol su ile alınacak.',
      ),
      IlacModeli(
        ilacAdi: 'Levotiron',
        etkenMadde: 'Levotiroksin Sodyum',
        dozMiktari: '50 mcg',
        kullanimKosulu: 'Aç Karnına',
        kullanimSaatleri: ['07:30'],
        kullanimGunleri: [1, 2, 3, 4, 5, 6, 7],
        toplamTablet: 100,
        kalanTablet: 42,
        sktTarihi: DateTime(simdi.year + 1, 11, 30),
        notlar: 'Kahvaltıdan en az 30 dakika önce aç karnına.',
      ),
      IlacModeli(
        ilacAdi: 'Parol',
        etkenMadde: 'Parasetamol',
        dozMiktari: '500 mg',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['09:00', '21:00'],
        kullanimGunleri: [1, 2, 3, 4, 5, 6, 7],
        toplamTablet: 20,
        kalanTablet: 14,
        sktTarihi: DateTime(simdi.year + 2, 3, 31),
        notlar: 'Gerektiğinde tok karnına içilir.',
      ),
      IlacModeli(
        ilacAdi: 'Devit-3',
        etkenMadde: 'Kolekalsiferol (D3 Vitamini)',
        dozMiktari: '1000 IU',
        kullanimKosulu: 'Tok Karnına',
        kullanimSaatleri: ['13:00'],
        kullanimGunleri: [7],
        toplamTablet: 30,
        kalanTablet: 11,
        sktTarihi: simdi.add(const Duration(days: 18)),
        notlar: 'Haftada 1 kez Pazar günleri öğle yemeğinden sonra.',
      ),
    ];

    int? ilkIlacId;
    for (final ilac in ornekIlaclar) {
      final eklenenId = await ilacEkle(ilac);
      ilkIlacId ??= eklenenId;
    }

    await yanEtkiEkle(
      YanEtkiModeli(
        ilacId: ilkIlacId,
        ilacAdi: 'Coraspin',
        belirti: 'Hafif mide yanması',
        siddet: 2,
        aciklama: 'Açlığa yakın alındığında hafif yanma oldu, tok alınca geçti.',
        tarih: simdi.subtract(const Duration(days: 2)),
      ),
    );
    await yanEtkiEkle(
      YanEtkiModeli(
        ilacId: null,
        ilacAdi: 'Parol',
        belirti: 'Hafif uyku hali',
        siddet: 1,
        aciklama: 'Akşam dozundan sonra rahat uyku verdi.',
        tarih: simdi.subtract(const Duration(days: 1)),
      ),
    );
  }
}

