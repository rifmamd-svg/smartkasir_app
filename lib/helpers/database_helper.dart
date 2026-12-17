import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/produk.dart';
import '../models/karyawan.dart';
import '../models/pelanggan.dart';
import '../models/transaksi.dart';

class DatabaseHelper {
  DatabaseHelper._init();

  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('smartkasir.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return openDatabase(
        fileName,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        version: 4,
        onCreate: _createDB,
        onUpgrade: _onUpgrade,
      );
    }

    final dbPath = await getDatabasesPath();
    return openDatabase(
      join(dbPath, fileName),
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      version: 4,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createKaryawanTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS karyawan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama_karyawan TEXT NOT NULL,
        pin TEXT NOT NULL,
        peran TEXT NOT NULL
      )
    ''');

    final rows = await db.query('karyawan', limit: 1);
    if (rows.isEmpty) {
      await db.insert('karyawan', {
        'nama_karyawan': 'Ahmad',
        'pin': '1234',
        'peran': 'Kasir',
      });
      await db.insert('karyawan', {
        'nama_karyawan': 'Siti',
        'pin': '8888',
        'peran': 'Manajer',
      });
    }
  }

  Future<void> _createPelangganTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pelanggan (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_pelanggan TEXT NOT NULL UNIQUE,
        nama_pelanggan TEXT NOT NULL,
        nomor_wa TEXT NOT NULL,
        alamat TEXT NOT NULL,
        latitude REAL,
        longitude REAL,
        created_at TEXT
      )
    ''');

    final rows = await db.query('pelanggan', limit: 1);
    if (rows.isEmpty) {
      await db.insert('pelanggan', {
        'kode_pelanggan': 'CUST-0001',
        'nama_pelanggan': 'Warung Bu Siti',
        'nomor_wa': '081234567890',
        'alamat': 'Banjarmasin',
        'latitude': -3.298280,
        'longitude': 114.588820,
        'created_at': DateTime.now().toIso8601String(),
      });

      await db.insert('pelanggan', {
        'kode_pelanggan': 'CUST-0002',
        'nama_pelanggan': 'Budi Santoso',
        'nomor_wa': '081298765432',
        'alamat': 'Banjarmasin',
        'latitude': -3.295410,
        'longitude': 114.582150,
        'created_at': DateTime.now().toIso8601String(),
      });
    }
  }

  // TABEL TRANSAKSI - MINGGU 14
  Future<void> _createTransaksiTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nomor_faktur TEXT NOT NULL UNIQUE,
        tanggal_transaksi TEXT NOT NULL,
        id_karyawan INTEGER NOT NULL,
        id_pelanggan INTEGER,
        total_item INTEGER NOT NULL,
        total_belanja REAL NOT NULL,
        nominal_bayar REAL NOT NULL,
        nominal_kembali REAL NOT NULL,
        metode_pembayaran TEXT NOT NULL,
        status_transaksi TEXT NOT NULL DEFAULT 'SELESAI',
        FOREIGN KEY (id_karyawan) REFERENCES karyawan(id),
        FOREIGN KEY (id_pelanggan) REFERENCES pelanggan(id)
          ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        id_transaksi INTEGER NOT NULL,
        id_produk INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga_satuan REAL NOT NULL,
        jumlah_qty INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (id_transaksi)
          REFERENCES transaksi(id) ON DELETE CASCADE,
        FOREIGN KEY (id_produk) REFERENCES produk(id)
      )
    ''');
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_produk TEXT NOT NULL UNIQUE,
        nama_produk TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga_beli REAL NOT NULL,
        harga_jual REAL NOT NULL,
        stok INTEGER NOT NULL,
        gambar_path TEXT,
        diskon_persen INTEGER NOT NULL DEFAULT 0,
        created_at TEXT
      )
    ''');

    final batch = db.batch();
    for (final produk in produkAwalSQLite) {
      final row = produk.toMap()..remove('id');
      batch.insert('produk', row, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);

    await _createKaryawanTable(db);
    await _createPelangganTable(db);
    await _createTransaksiTables(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createKaryawanTable(db);
    }
    if (oldVersion < 3) {
      await _createPelangganTable(db);
    }
    if (oldVersion < 4) {
      await _createTransaksiTables(db);
    }
  }

  // PRODUK - MINGGU 11
  Future<int> insertProduk(Produk produk) async {
    final db = await database;
    final row = produk.toMap()..remove('id');
    return db.insert('produk', row, conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<List<Produk>> getAllProduk() async {
    final db = await database;
    final rows = await db.query('produk', orderBy: 'harga_jual ASC');
    return rows.map(Produk.fromMap).toList();
  }

  Future<List<Produk>> getProdukByKategori(String kategori) async {
    if (kategori == 'Semua') return getAllProduk();
    final db = await database;
    final rows = await db.query(
      'produk',
      where: 'kategori = ?',
      whereArgs: [kategori],
      orderBy: 'harga_jual ASC',
    );
    return rows.map(Produk.fromMap).toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await database;
    final rows = await db.query(
      'produk',
      where: 'nama_produk LIKE ?',
      whereArgs: ['%$keyword%'],
      orderBy: 'harga_jual ASC',
    );
    return rows.map(Produk.fromMap).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    if (produk.id == null) {
      throw ArgumentError('ID produk wajib tersedia.');
    }
    final db = await database;
    final row = produk.toMap()..remove('id');
    return db.update('produk', row, where: 'id = ?', whereArgs: [produk.id]);
  }

  Future<int> deleteProduk(int id) async {
    final db = await database;
    return db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // KARYAWAN - MINGGU 12
  Future<int> insertKaryawan(Karyawan karyawan) async {
    final db = await database;
    final row = karyawan.toMap()..remove('id');
    return db.insert('karyawan', row);
  }

  Future<List<Karyawan>> getAllKaryawan() async {
    final db = await database;
    final rows = await db.query('karyawan', orderBy: 'nama_karyawan ASC');
    return rows.map(Karyawan.fromMap).toList();
  }

  Future<int> updateKaryawan(Karyawan karyawan) async {
    if (karyawan.id == null) {
      throw ArgumentError('ID karyawan wajib tersedia.');
    }
    final db = await database;
    final row = karyawan.toMap()..remove('id');
    return db.update(
      'karyawan',
      row,
      where: 'id = ?',
      whereArgs: [karyawan.id],
    );
  }

  Future<int> deleteKaryawan(int id) async {
    final db = await database;
    return db.delete('karyawan', where: 'id = ?', whereArgs: [id]);
  }

  // PELANGGAN - MINGGU 13
  Future<int> insertPelanggan(Pelanggan pelanggan) async {
    final db = await database;
    final row = pelanggan.toMap()..remove('id');
    return db.insert(
      'pelanggan',
      row,
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<List<Pelanggan>> getAllPelanggan() async {
    final db = await database;
    final rows = await db.query('pelanggan', orderBy: 'nama_pelanggan ASC');
    return rows.map(Pelanggan.fromMap).toList();
  }

  Future<List<Pelanggan>> searchPelanggan(String keyword) async {
    final db = await database;
    final rows = await db.query(
      'pelanggan',
      where:
          'nama_pelanggan LIKE ? OR kode_pelanggan LIKE ? OR nomor_wa LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%', '%$keyword%'],
      orderBy: 'nama_pelanggan ASC',
    );
    return rows.map(Pelanggan.fromMap).toList();
  }

  Future<int> updatePelanggan(Pelanggan pelanggan) async {
    if (pelanggan.id == null) {
      throw ArgumentError('ID pelanggan wajib tersedia.');
    }
    final db = await database;
    final row = pelanggan.toMap()..remove('id');
    return db.update(
      'pelanggan',
      row,
      where: 'id = ?',
      whereArgs: [pelanggan.id],
    );
  }

  Future<int> deletePelanggan(int id) async {
    final db = await database;
    return db.delete('pelanggan', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> countPelanggan() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS total FROM pelanggan');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // SIMPAN TRANSAKSI DAN POTONG STOK SECARA ATOMIK
  Future<int> simpanTransaksi(
    Transaksi transaksi,
    List<DetailTransaksi> details,
  ) async {
    final db = await database;

    if (details.isEmpty) {
      throw Exception('Keranjang masih kosong.');
    }
    if (transaksi.nominalBayar < transaksi.totalBelanja) {
      throw Exception('Pembayaran tidak mencukupi.');
    }

    return db.transaction<int>((txn) async {
      // Validasi seluruh stok sebelum menyimpan nota
      for (final item in details) {
        if (item.jumlahQty <= 0) {
          throw Exception('Jumlah produk tidak valid.');
        }

        final rows = await txn.query(
          'produk',
          columns: ['stok'],
          where: 'id = ?',
          whereArgs: [item.idProduk],
          limit: 1,
        );

        if (rows.isEmpty) {
          throw Exception('Produk ${item.namaProduk} tidak ditemukan.');
        }

        final stok = rows.first['stok'] as int;
        if (stok < item.jumlahQty) {
          throw Exception('Stok ${item.namaProduk} tidak mencukupi.');
        }
      }

      final nota = transaksi.toMap()..remove('id');
      final idNota = await txn.insert('transaksi', nota);

      for (final item in details) {
        await txn.insert('detail_transaksi', {
          'id_transaksi': idNota,
          'id_produk': item.idProduk,
          'nama_produk': item.namaProduk,
          'harga_satuan': item.hargaSatuan,
          'jumlah_qty': item.jumlahQty,
          'subtotal': item.subtotal,
        });

        final updated = await txn.rawUpdate(
          'UPDATE produk SET stok = stok - ? WHERE id = ? AND stok >= ?',
          [item.jumlahQty, item.idProduk, item.jumlahQty],
        );

        if (updated != 1) {
          throw Exception('Gagal mengurangi stok ${item.namaProduk}.');
        }
      }

      return idNota;
    });
  }

  // RIWAYAT TRANSAKSI
  Future<List<Transaksi>> getAllTransaksi() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*,
        k.nama_karyawan AS nama_karyawan,
        p.nama_pelanggan AS nama_pelanggan
      FROM transaksi t
      LEFT JOIN karyawan k ON t.id_karyawan = k.id
      LEFT JOIN pelanggan p ON t.id_pelanggan = p.id
      ORDER BY t.id DESC
    ''');
    return rows.map(Transaksi.fromMap).toList();
  }

  // DETAIL TRANSAKSI
  Future<List<DetailTransaksi>> getDetailTransaksi(int idTransaksi) async {
    final db = await database;
    final rows = await db.query(
      'detail_transaksi',
      where: 'id_transaksi = ?',
      whereArgs: [idTransaksi],
      orderBy: 'id ASC',
    );
    return rows.map(DetailTransaksi.fromMap).toList();
  }

  // RINGKASAN OMZET HARI INI
  Future<Map<String, dynamic>> getRingkasanOmzetHariIni() async {
    final db = await database;
    final now = DateTime.now();
    final tanggal =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item_terjual
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
        AND status_transaksi = 'SELESAI'
    ''',
      ['$tanggal%'],
    );

    return {
      'total_omzet': (rows.first['total_omzet'] as num).toDouble(),
      'total_transaksi': rows.first['total_transaksi'] as int,
      'total_item_terjual': rows.first['total_item_terjual'] as int,
    };
  }

  // ANALITIK: 5 PRODUK TERLARIS
  Future<List<Map<String, dynamic>>> getTopProdukTerlaris({
    int limit = 5,
  }) async {
    final db = await database;
    return db.rawQuery(
      '''
      SELECT
        d.id_produk,
        d.nama_produk,
        SUM(d.jumlah_qty) AS total_terjual,
        SUM(d.subtotal) AS total_pendapatan
      FROM detail_transaksi d
      INNER JOIN transaksi t ON t.id = d.id_transaksi
      WHERE t.status_transaksi = 'SELESAI'
      GROUP BY d.id_produk, d.nama_produk
      ORDER BY total_terjual DESC, total_pendapatan DESC
      LIMIT ?
    ''',
      [limit],
    );
  }

  // NOMOR FAKTUR OTOMATIS
  Future<String> generateNomorFaktur() async {
    final db = await database;
    final now = DateTime.now();
    final tanggal =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS jumlah FROM transaksi WHERE nomor_faktur LIKE ?',
      ['INV-$tanggal-%'],
    );

    final jumlah = (rows.first['jumlah'] as int) + 1;
    return 'INV-$tanggal-${jumlah.toString().padLeft(3, '0')}';
  }
}
