import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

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

  final List<String> _kategoriList = [
    'Makanan',
    'Minuman',
    'Snack',
    'Lainnya',
    'Dessert',
  ];
  String _kategoriTerpilih = 'Makanan';
  bool _sedangMenyimpan = false;
  bool get _isEditMode => widget.produk != null;
  String? _gambarTerpilih;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final p = widget.produk!;
      _kodeController.text = p.kodeProduk;
      _namaController.text = p.nama;
      _kategoriTerpilih = _kategoriList.contains(p.kategori)
          ? p.kategori
          : 'Lainnya';
      _hargaBeliController.text = p.hargaBeli.toInt().toString();
      _hargaJualController.text = p.hargaJual.toInt().toString();
      _stokController.text = p.stok.toString();
      _diskonController.text = p.diskonPersen.toString();
    } else {
      _kodeController.text =
          'PRD-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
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


  Future<void> _ambilGambar(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1200,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      setState(() {
        _gambarTerpilih = 'base64:${base64Encode(bytes)}';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil foto: $e')),
      );
    }
  }

  Widget _pratinjauGambar() {
    final gambar = _gambarTerpilih ??
        ( _isEditMode ? widget.produk!.gambarUrl : '');

    Widget isi;
    if (gambar.startsWith('base64:')) {
      isi = Image.memory(
        base64Decode(gambar.substring(7)),
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Center(child: Icon(Icons.broken_image, size: 45)),
      );
    } else if (gambar.startsWith('http')) {
      isi = Image.network(
        gambar,
        width: double.infinity,
        height: 190,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Center(child: Icon(Icons.image_not_supported, size: 45)),
      );
    } else {
      isi = const SizedBox(
        height: 190,
        child: Center(child: Icon(Icons.add_a_photo, size: 48)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(color: Colors.grey.shade200, child: isi),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _ambilGambar(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _ambilGambar(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Kamera'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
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
          const SnackBar(
            content: Text('Harga jual harus lebih besar dari harga modal.'),
          ),
        );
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
        gambarUrl: _gambarTerpilih ?? (_isEditMode ? widget.produk!.gambarUrl : 'https://images.unsplash.com/photo-1541167760496-1628856ab772?w=500'),
        diskonPersen: diskon,
      );

      if (_isEditMode) {
        await DatabaseHelper.instance.updateProduk(data);
      } else {
        await DatabaseHelper.instance.insertProduk(data);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Produk berhasil diperbarui.'
                : 'Produk berhasil ditambahkan.',
          ),
          backgroundColor: Colors.teal,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan produk: $e')));
    } finally {
      if (mounted) setState(() => _sedangMenyimpan = false);
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F7),
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Data Produk' : 'Tambah Produk Baru'),
        backgroundColor: Colors.teal.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _kodeController,
                readOnly: _isEditMode,
                decoration: _decoration('Kode SKU Produk', Icons.qr_code),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Kode wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _namaController,
                decoration: _decoration(
                  'Nama Produk',
                  Icons.shopping_bag_outlined,
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Nama produk wajib diisi'
                    : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _kategoriTerpilih,
                decoration: _decoration(
                  'Kategori Produk',
                  Icons.category_outlined,
                ),
                items: _kategoriList
                    .map((k) => DropdownMenuItem(value: k, child: Text(k)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _kategoriTerpilih = v);
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _hargaBeliController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _decoration(
                  'Harga Modal (Rp)',
                  Icons.money_outlined,
                ),
                validator: (v) {
                  final error = _validasiAngka(v, 'Harga modal');
                  if (error != null) return error;
                  if (int.parse(v!) <= 0)
                    return 'Harga modal harus lebih dari 0';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _hargaJualController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _decoration('Harga Jual (Rp)', Icons.price_check),
                validator: (v) {
                  final error = _validasiAngka(v, 'Harga jual');
                  if (error != null) return error;
                  if (int.parse(v!) <=
                      (int.tryParse(_hargaBeliController.text) ?? 0)) {
                    return 'Harga jual harus lebih besar dari modal';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _stokController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _decoration(
                  'Stok Fisik',
                  Icons.inventory_2_outlined,
                ),
                validator: (v) => _validasiAngka(v, 'Stok'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _diskonController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _decoration(
                  'Diskon (%) - Maksimal 50%',
                  Icons.discount_outlined,
                ),
                validator: (v) {
                  final d = int.tryParse(v ?? '0') ?? 0;
                  if (d < 0 || d > 50) return 'Diskon maksimal 50%';
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _sedangMenyimpan ? null : _simpanKeDatabase,
                  icon: _sedangMenyimpan
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isEditMode ? Icons.check_circle_outline : Icons.save,
                        ),
                  label: Text(
                    _isEditMode ? 'PERBARUI DATA PRODUK' : 'SIMPAN PRODUK',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal.shade700,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

