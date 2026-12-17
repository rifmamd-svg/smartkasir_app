# SMARTKASIR - PRAKTIKUM MOBILE PROGRAMMING MINGGU 11
# Jalankan script ini dari folder root proyek smartkasir_app.
$ErrorActionPreference = "Stop"

if (-not (Test-Path ".\pubspec.yaml")) {
    throw "pubspec.yaml tidak ditemukan. Buka terminal di folder root smartkasir_app, lalu jalankan script ini."
}

Write-Host "== Menambahkan dependensi SQLite ==" -ForegroundColor Cyan
flutter pub add sqflite path sqflite_common_ffi sqflite_common_ffi_web intl
if ($LASTEXITCODE -ne 0) { throw "Gagal memasang dependensi Flutter." }

Write-Host "== Menyiapkan SQLite untuk Flutter Web ==" -ForegroundColor Cyan
dart run sqflite_common_ffi_web:setup
if ($LASTEXITCODE -ne 0) { throw "Setup SQLite Web gagal. Periksa koneksi internet dan ulangi perintah setup." }

New-Item -ItemType Directory -Force -Path ".\lib\models", ".\lib\helpers", ".\lib\pages" | Out-Null

@'
class Produk {
  final int? id;
  final String kodeProduk;
  final String nama;
  final String kategori;
  final double hargaBeli;
  final double hargaJual;
  final int stok;
  final String gambarUrl;
  final int diskonPersen;

  const Produk({
    this.id,
    required this.kodeProduk,
    required this.nama,
    required this.kategori,
    required this.hargaBeli,
    required this.hargaJual,
    required this.stok,
    required this.gambarUrl,
    this.diskonPersen = 0,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'kode_produk': kodeProduk,
    'nama_produk': nama,
    'kategori': kategori,
    'harga_beli': hargaBeli,
    'harga_jual': hargaJual,
    'stok': stok,
    'gambar_path': gambarUrl,
    'diskon_persen': diskonPersen,
    'created_at': DateTime.now().toIso8601String(),
  };

  factory Produk.fromMap(Map<String, dynamic> map) {
    return Produk(
      id: map['id'] as int?,
      kodeProduk: map['kode_produk'] as String? ?? '',
      nama: map['nama_produk'] as String? ?? '',
      kategori: map['kategori'] as String? ?? 'Lainnya',
      hargaBeli: (map['harga_beli'] as num).toDouble(),
      hargaJual: (map['harga_jual'] as num).toDouble(),
      stok: (map['stok'] as num).toInt(),
      gambarUrl: map['gambar_path'] as String? ?? '',
      diskonPersen: (map['diskon_persen'] as num?)?.toInt() ?? 0,
    );
  }
}

final List<Produk> produkAwalSQLite = [
  const Produk(kodeProduk: 'PRD-001', nama: 'Kopi Susu Gula Aren 250ml',
    kategori: 'Minuman', hargaBeli: 10000, hargaJual: 18000, stok: 24,
    gambarUrl: 'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500',
    diskonPersen: 20),
  const Produk(kodeProduk: 'PRD-002', nama: 'Roti Bakar Cokelat Keju',
    kategori: 'Makanan', hargaBeli: 8000, hargaJual: 15000, stok: 5,
    gambarUrl: 'https://images.unsplash.com/photo-1584776296944-ab6fb57b0bdd?w=500'),
  const Produk(kodeProduk: 'PRD-003', nama: 'Matcha Latte Ice',
    kategori: 'Minuman', hargaBeli: 12000, hargaJual: 22000, stok: 0,
    gambarUrl: 'https://images.unsplash.com/photo-1536256263959-770b48d82b0a?w=500'),
  const Produk(kodeProduk: 'PRD-004', nama: 'Nasi Goreng Banjar Spesial',
    kategori: 'Makanan', hargaBeli: 15000, hargaJual: 25000, stok: 12,
    gambarUrl: 'https://images.unsplash.com/photo-1603133872878-684f208fb84b?w=500',
    diskonPersen: 10),
  const Produk(kodeProduk: 'PRD-005', nama: 'Keripik Singkong Pedas Manis',
    kategori: 'Snack', hargaBeli: 6000, hargaJual: 12000, stok: 30,
    gambarUrl: 'https://images.unsplash.com/photo-1566478989037-eec170784d0b?w=500'),
  const Produk(kodeProduk: 'PRD-006', nama: 'Pisang Goreng Pasir Crispy',
    kategori: 'Snack', hargaBeli: 7000, hargaJual: 14000, stok: 8,
    gambarUrl: 'https://images.unsplash.com/photo-1528735602780-2552fd46c7af?w=500'),
];
'@ | Set-Content -Encoding UTF8 ".\lib\models\produk.dart"

@'
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../models/produk.dart';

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
      return openDatabase(fileName, version: 1, onCreate: _createDB);
    }
    final dbPath = await getDatabasesPath();
    return openDatabase(join(dbPath, fileName), version: 1, onCreate: _createDB);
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
  }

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
    final rows = await db.query('produk',
      where: 'kategori = ?', whereArgs: [kategori], orderBy: 'harga_jual ASC');
    return rows.map(Produk.fromMap).toList();
  }

  Future<List<Produk>> searchProduk(String keyword) async {
    final db = await database;
    final rows = await db.query('produk',
      where: 'nama_produk LIKE ?', whereArgs: ['%$keyword%'],
      orderBy: 'harga_jual ASC');
    return rows.map(Produk.fromMap).toList();
  }

  Future<int> updateProduk(Produk produk) async {
    if (produk.id == null) throw ArgumentError('ID produk wajib tersedia untuk update.');
    final db = await database;
    final row = produk.toMap()..remove('id');
    return db.update('produk', row, where: 'id = ?', whereArgs: [produk.id]);
  }

  Future<int> deleteProduk(int id) async {
    final db = await database;
    return db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }
}
'@ | Set-Content -Encoding UTF8 ".\lib\helpers\database_helper.dart"

@'
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/produk.dart';
import '../helpers/database_helper.dart';

class FormProdukPage extends StatefulWidget {
  final Produk? produk;
  const FormProdukPage({super.key, this.produk});

  @override
  State<FormProdukPage> createState() => _FormProdukPageState();
}

class _FormProdukPageState extends State<FormProdukPage> {
  final _formKey = GlobalKey<FormState>();
  final _kodeController = TextEditingController();
  final _namaController = TextEditingController();
  final _hargaBeliController = TextEditingController();
  final _hargaJualController = TextEditingController();
  final _stokController = TextEditingController();
  final _diskonController = TextEditingController(text: '0');

  final List<String> _kategoriList = ['Makanan', 'Minuman', 'Snack', 'Lainnya', 'Dessert'];
  String _kategoriTerpilih = 'Makanan';
  bool _sedangMenyimpan = false;
  bool get _isEditMode => widget.produk != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final p = widget.produk!;
      _kodeController.text = p.kodeProduk;
      _namaController.text = p.nama;
      _kategoriTerpilih = _kategoriList.contains(p.kategori) ? p.kategori : 'Lainnya';
      _hargaBeliController.text = p.hargaBeli.toInt().toString();
      _hargaJualController.text = p.hargaJual.toInt().toString();
      _stokController.text = p.stok.toString();
      _diskonController.text = p.diskonPersen.toString();
    } else {
      _kodeController.text = 'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
  }

  @override
  void dispose() {
    _kodeController.dispose();
    _namaController.dispose();
    _hargaBeliController.dispose();
    _hargaJualController.dispose();
    _stokController.dispose();
    _diskonController.dispose();
    super.dispose();
  }

  String? _validasiAngka(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label wajib diisi';
    final n = int.tryParse(value.trim());
    if (n == null || n < 0) return '$label harus berupa angka positif';
    return null;
  }

  Future<void> _simpanKeDatabase() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sedangMenyimpan = true);
    try {
      final beli = double.parse(_hargaBeliController.text.trim());
      final jual = double.parse(_hargaJualController.text.trim());
      final stok = int.parse(_stokController.text.trim());
      final diskon = int.parse(_diskonController.text.trim());

      if (jual <= beli) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Harga jual harus lebih besar dari harga modal.')));
        return;
      }

      final data = Produk(
        id: _isEditMode ? widget.produk!.id : null,
        kodeProduk: _kodeController.text.trim(),
        nama: _namaController.text.trim(),
        kategori: _kategoriTerpilih,
        hargaBeli: beli,
        hargaJual: jual,
        stok: stok,
        gambarUrl: _isEditMode ? widget.produk!.gambarUrl :
          'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500',
        diskonPersen: diskon,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(data);
      } else {
        await DatabaseHelper.instance.insertProduk(data);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_isEditMode ? 'Produk berhasil diperbarui.' : 'Produk berhasil ditambahkan.'),
        backgroundColor: Colors.teal));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan produk: $e')));
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon), filled: true, fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F7),
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Data Produk' : 'Tambah Produk Baru'),
        backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(children: [
            TextFormField(controller: _kodeController, readOnly: _isEditMode,
              decoration: _decoration('Kode SKU Produk', Icons.qr_code),
              validator: (v) => v == null || v.trim().isEmpty ? 'Kode wajib diisi' : null),
            const SizedBox(height: 14),
            TextFormField(controller: _namaController,
              decoration: _decoration('Nama Produk', Icons.shopping_bag_outlined),
              validator: (v) => v == null || v.trim().isEmpty ? 'Nama produk wajib diisi' : null),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value: _kategoriTerpilih, decoration: _decoration('Kategori Produk', Icons.category_outlined),
              items: _kategoriList.map((k) => DropdownMenuItem(value: k, child: Text(k))).toList(),
              onChanged: (v) { if (v != null) setState(() => _kategoriTerpilih = v); }),
            const SizedBox(height: 14),
            TextFormField(controller: _hargaBeliController, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _decoration('Harga Modal (Rp)', Icons.money_outlined),
              validator: (v) {
                final error = _validasiAngka(v, 'Harga modal');
                if (error != null) return error;
                if (int.parse(v!) <= 0) return 'Harga modal harus lebih dari 0';
                return null;
              }),
            const SizedBox(height: 14),
            TextFormField(controller: _hargaJualController, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _decoration('Harga Jual (Rp)', Icons.price_check),
              validator: (v) {
                final error = _validasiAngka(v, 'Harga jual');
                if (error != null) return error;
                if (int.parse(v!) <= (int.tryParse(_hargaBeliController.text) ?? 0)) {
                  return 'Harga jual harus lebih besar dari modal';
                }
                return null;
              }),
            const SizedBox(height: 14),
            TextFormField(controller: _stokController, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _decoration('Stok Fisik', Icons.inventory_2_outlined),
              validator: (v) => _validasiAngka(v, 'Stok')),
            const SizedBox(height: 14),
            TextFormField(controller: _diskonController, keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: _decoration('Diskon (%) - Maksimal 50%', Icons.discount_outlined),
              validator: (v) {
                final d = int.tryParse(v ?? '0') ?? 0;
                if (d < 0 || d > 50) return 'Diskon maksimal 50%';
                return null;
              }),
            const SizedBox(height: 24),
            SizedBox(width: double.infinity, height: 52,
              child: ElevatedButton.icon(
                onPressed: _sedangMenyimpan ? null : _simpanKeDatabase,
                icon: _sedangMenyimpan
                  ? const SizedBox(width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Icon(_isEditMode ? Icons.check_circle_outline : Icons.save),
                label: Text(_isEditMode ? 'PERBARUI DATA PRODUK' : 'SIMPAN PRODUK'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white))),
          ]),
        ),
      ),
    );
  }
}
'@ | Set-Content -Encoding UTF8 ".\lib\pages\form_produk_page.dart"

@'
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/produk.dart';
import '../helpers/database_helper.dart';
import 'form_produk_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final List<String> _kategoriList = ['Semua', 'Makanan', 'Minuman', 'Snack', 'Dessert', 'Lainnya'];
  int _kategoriTerpilih = 0;
  final _searchController = TextEditingController();
  String _keywordPencarian = '';
  late Future<List<Produk>> _produkFuture;

  String _rupiah(double value) => NumberFormat.currency(
    locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(value);

  @override
  void initState() {
    super.initState();
    _produkFuture = DatabaseHelper.instance.getAllProduk();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _muatDataProduk() {
    final keyword = _keywordPencarian.trim();
    setState(() {
      _produkFuture = keyword.isNotEmpty
        ? DatabaseHelper.instance.searchProduk(keyword)
        : DatabaseHelper.instance.getProdukByKategori(_kategoriList[_kategoriTerpilih]);
    });
  }

  Future<void> _bukaForm({Produk? produk}) async {
    final refresh = await Navigator.push<bool>(context,
      MaterialPageRoute(builder: (_) => FormProdukPage(produk: produk)));
    if (refresh == true && mounted) _muatDataProduk();
  }

  Future<void> _konfirmasiHapus(Produk item) async {
    final yakin = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Hapus Produk?'),
      content: Text('Yakin ingin menghapus "${item.nama}"? Data tidak dapat dipulihkan.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus', style: TextStyle(color: Colors.white))),
      ],
    ));
    if (yakin == true && item.id != null) {
      await DatabaseHelper.instance.deleteProduk(item.id!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${item.nama} berhasil dihapus.')));
      _muatDataProduk();
    }
  }

  Widget _badgeStok(int stok) {
    final bg = stok == 0 ? Colors.red.shade100 :
      stok <= 5 ? Colors.orange.shade100 : Colors.green.shade100;
    final fg = stok == 0 ? Colors.red.shade900 :
      stok <= 5 ? Colors.orange.shade900 : Colors.green.shade900;
    final label = stok == 0 ? 'Habis' : stok <= 5 ? 'Sisa $stok' : 'Stok $stok';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.bold)));
  }

  Widget _kartuProduk(Produk item) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Colors.white, borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.grey.shade200),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06),
        blurRadius: 7, offset: const Offset(0, 2))]),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Stack(children: [
        Image.network(item.gambarUrl, height: 105, width: double.infinity, fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(height: 105, color: Colors.grey.shade200,
            child: const Center(child: Icon(Icons.fastfood, size: 36)))),
        if (item.diskonPersen > 0) Positioned(top: 7, left: 7,
          child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(5)),
            child: Text('PROMO ${item.diskonPersen}%',
              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)))),
      ]),
      Padding(padding: const EdgeInsets.fromLTRB(9, 7, 9, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.nama, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 5),
          _badgeStok(item.stok),
          const SizedBox(height: 4),
          Text(_rupiah(item.hargaJual),
            style: TextStyle(color: Colors.teal.shade800, fontWeight: FontWeight.bold)),
        ])),
      const Spacer(),
      Container(color: Colors.grey.shade50,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          IconButton(tooltip: 'Edit produk', visualDensity: VisualDensity.compact,
            onPressed: () => _bukaForm(produk: item),
            icon: Icon(Icons.edit_outlined, color: Colors.teal.shade800, size: 20)),
          IconButton(tooltip: 'Hapus produk', visualDensity: VisualDensity.compact,
            onPressed: () => _konfirmasiHapus(item),
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20)),
          IconButton(tooltip: 'Pilih untuk transaksi', visualDensity: VisualDensity.compact,
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('${item.nama} dipilih untuk transaksi.'))),
            icon: Icon(Icons.add_shopping_cart, color: Colors.teal.shade800, size: 20)),
        ])),
    ]));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F7),
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.point_of_sale, color: Color(0xFFFFD166)),
          SizedBox(width: 8),
          Text('SmartKasir', style: TextStyle(fontWeight: FontWeight.bold)),
        ]),
        backgroundColor: Colors.teal.shade700, foregroundColor: Colors.white,
        actions: [IconButton(tooltip: 'Tambah produk', onPressed: () => _bukaForm(),
          icon: const Icon(Icons.add_circle_outline))]),
      body: Column(children: [
        Container(width: double.infinity, margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Colors.teal.shade500, Colors.teal.shade800]),
            borderRadius: BorderRadius.circular(16)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Master Produk SmartKasir', style: TextStyle(color: Colors.white70)),
              SizedBox(height: 5),
              Text('Kelola katalog & stok toko', style: TextStyle(
                color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            Icon(Icons.inventory_2_outlined, color: Colors.white, size: 38),
          ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(controller: _searchController,
            onChanged: (value) { _keywordPencarian = value; _muatDataProduk(); },
            decoration: InputDecoration(
              hintText: 'Cari nama produk...', prefixIcon: const Icon(Icons.search),
              suffixIcon: _keywordPencarian.isEmpty ? null : IconButton(
                onPressed: () { _searchController.clear(); _keywordPencarian = ''; _muatDataProduk(); },
                icon: const Icon(Icons.clear)),
              filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
        const SizedBox(height: 12),
        SizedBox(height: 40, child: ListView.builder(
          scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: _kategoriList.length, itemBuilder: (_, index) {
            final selected = _kategoriTerpilih == index;
            return Padding(padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: Text(_kategoriList[index]), selected: selected,
                selectedColor: Colors.teal.shade700,
                labelStyle: TextStyle(color: selected ? Colors.white : Colors.black87),
                onSelected: (_) {
                  setState(() {
                    _kategoriTerpilih = index;
                    _searchController.clear();
                    _keywordPencarian = '';
                  });
                  _muatDataProduk();
                }));
          })),
        const SizedBox(height: 10),
        Expanded(child: FutureBuilder<List<Produk>>(
          future: _produkFuture, builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return Center(child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text('Gagal memuat database:\n${snapshot.error}', textAlign: TextAlign.center)));
            final items = snapshot.data ?? [];
            if (items.isEmpty) return const Center(child: Text('Produk tidak ditemukan.'));
            return GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisExtent: 235,
                crossAxisSpacing: 12, mainAxisSpacing: 12),
              itemCount: items.length,
              itemBuilder: (_, index) => _kartuProduk(items[index]));
          })),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _bukaForm(), backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white, icon: const Icon(Icons.add),
        label: const Text('Tambah Produk')),
    );
  }
}
'@ | Set-Content -Encoding UTF8 ".\lib\pages\dashboard_page.dart"

Write-Host "`n== Memformat dan memeriksa kode ==" -ForegroundColor Cyan
dart format .\lib\models\produk.dart .\lib\helpers\database_helper.dart .\lib\pages\form_produk_page.dart .\lib\pages\dashboard_page.dart
flutter analyze
if ($LASTEXITCODE -ne 0) {
    Write-Warning "flutter analyze menemukan masalah. Salin hasil analisis ke ChatGPT untuk diperbaiki."
} else {
    Write-Host "Analisis kode selesai tanpa error." -ForegroundColor Green
}

Write-Host "`nSELESAI. File Minggu 11 telah dibuat/diperbarui." -ForegroundColor Green
Write-Host "Jalankan aplikasi dengan: flutter run -d chrome" -ForegroundColor Yellow
