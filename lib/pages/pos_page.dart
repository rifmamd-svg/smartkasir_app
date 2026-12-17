import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/produk.dart';
import '../models/pelanggan.dart';
import '../models/karyawan.dart';
import '../models/cart_item.dart';
import '../models/transaksi.dart';

class PosPage extends StatefulWidget {
  const PosPage({super.key});

  @override
  State<PosPage> createState() => _PosPageState();
}

class _PosPageState extends State<PosPage> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final TextEditingController _bayarController = TextEditingController();

  final NumberFormat _rupiah = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  List<Produk> _produk = [];
  List<Pelanggan> _pelanggan = [];
  List<Karyawan> _karyawan = [];
  final List<CartItem> _keranjang = [];

  int? _kasirId;
  int? _pelangganId;
  String _metodePembayaran = 'Tunai';

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _bayarController.dispose();
    super.dispose();
  }

  double _hargaFinal(Produk produk) {
    return produk.hargaJual * (100 - produk.diskonPersen) / 100;
  }

  int get _totalItem {
    return _keranjang.fold(0, (total, item) => total + item.kuantiti);
  }

  double get _totalBelanja {
    return _keranjang.fold(0, (total, item) => total + item.subtotal);
  }

  double get _nominalBayar {
    final angka = _bayarController.text.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(angka) ?? 0;
  }

  double get _kembalian {
    final hasil = _nominalBayar - _totalBelanja;
    return hasil > 0 ? hasil : 0;
  }

  Future<void> _loadData() async {
    try {
      final hasilProduk = await _db.getAllProduk();
      final hasilPelanggan = await _db.getAllPelanggan();
      final hasilKaryawan = await _db.getAllKaryawan();

      if (!mounted) return;

      setState(() {
        _produk = hasilProduk;
        _pelanggan = hasilPelanggan;
        _karyawan = hasilKaryawan;

        if (_kasirId == null && _karyawan.isNotEmpty) {
          _kasirId = _karyawan.first.id;
        }

        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  void _tambahProduk(Produk produk) {
    if (produk.id == null || produk.stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok produk habis atau ID tidak tersedia.'),
        ),
      );
      return;
    }

    final index = _keranjang.indexWhere((item) => item.produk.id == produk.id);

    setState(() {
      if (index >= 0) {
        if (!_keranjang[index].tambahKuantiti()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Jumlah melebihi stok tersedia.')),
          );
        }
      } else {
        _keranjang.add(CartItem(produk: produk));
      }
    });
  }

  void _ubahJumlah(CartItem item, int perubahan) {
    setState(() {
      if (perubahan > 0) {
        if (!item.tambahKuantiti()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Jumlah melebihi stok tersedia.')),
          );
        }
      } else if (!item.kurangiKuantiti()) {
        _keranjang.remove(item);
      }
    });
  }

  void _hapusItem(CartItem item) {
    setState(() {
      _keranjang.remove(item);
    });
  }

  Future<void> _simpanTransaksi() async {
    if (_keranjang.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang belanja masih kosong.')),
      );
      return;
    }

    if (_kasirId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kasir terlebih dahulu.')),
      );
      return;
    }

    if (_nominalBayar < _totalBelanja) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pembayaran belum mencukupi.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final nomorFaktur = await _db.generateNomorFaktur();

      final nota = Transaksi(
        nomorFaktur: nomorFaktur,
        tanggalTransaksi: DateTime.now().toIso8601String(),
        idKaryawan: _kasirId!,
        idPelanggan: _pelangganId,
        totalItem: _totalItem,
        totalBelanja: _totalBelanja,
        nominalBayar: _nominalBayar,
        nominalKembali: _kembalian,
        metodePembayaran: _metodePembayaran,
        statusTransaksi: 'SELESAI',
      );

      final details = _keranjang.map((item) {
        return DetailTransaksi(
          idTransaksi: 0,
          idProduk: item.produk.id!,
          namaProduk: item.produk.nama,
          hargaSatuan: _hargaFinal(item.produk),
          jumlahQty: item.kuantiti,
          subtotal: item.subtotal,
        );
      }).toList();

      final idNota = await _db.simpanTransaksi(nota, details);

      if (!mounted) return;

      final totalSelesai = _totalBelanja;
      final bayarSelesai = _nominalBayar;
      final kembaliSelesai = _kembalian;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
            title: const Text('Transaksi Berhasil!'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No. Faktur: $nomorFaktur'),
                const Divider(),
                _barisNota('Total Belanja', totalSelesai),
                _barisNota('Uang Dibayar', bayarSelesai),
                _barisNota('Kembalian', kembaliSelesai),
                const SizedBox(height: 8),
                Text(
                  'ID Transaksi: $idNota',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Selesai'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      // Ambil transaksi yang baru tersimpan untuk membuat struk
      final daftarTransaksi = await _db.getAllTransaksi();
      final transaksiTersimpan = daftarTransaksi.firstWhere(
        (item) => item.id == idNota,
      );
      final detailTersimpan = await _db.getDetailTransaksi(idNota);

      if (!mounted) return;

      await ThermalReceiptHelper.showThermalPreviewDialog(
        context,
        transaksi: transaksiTersimpan,
        details: detailTersimpan,
      );

      if (!mounted) return;

      setState(() {
        _keranjang.clear();
        _bayarController.clear();
        _pelangganId = null;
        _saving = false;
      });

      await _loadData();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaksi tersimpan dan stok berhasil diperbarui.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transaksi gagal: $e'),
          backgroundColor: Colors.red,
        ),
      );

      await _loadData();
    }
  }

  Widget _barisNota(String label, double nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            _rupiah.format(nilai),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _bagianProduk() {
    final tersedia = _produk.where((p) => p.stok > 0).toList();

    if (tersedia.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text('Tidak ada produk dengan stok tersedia.'),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final kolom = constraints.maxWidth > 650 ? 3 : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: tersedia.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: kolom,
            childAspectRatio: 1.15,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final produk = tersedia[index];
            final jumlah = _keranjang
                .where((item) => item.produk.id == produk.id)
                .fold<int>(0, (total, item) => total + item.kuantiti);

            return Card(
              clipBehavior: Clip.antiAlias,
              elevation: 1,
              child: InkWell(
                onTap: () => _tambahProduk(produk),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Center(
                          child: produk.gambarUrl.startsWith('http')
                              ? Image.network(
                                  produk.gambarUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Icon(
                                    Icons.inventory_2,
                                    size: 38,
                                    color: Colors.teal,
                                  ),
                                )
                              : const Icon(
                                  Icons.inventory_2,
                                  size: 38,
                                  color: Colors.teal,
                                ),
                        ),
                      ),
                      Text(
                        produk.nama,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _rupiah.format(_hargaFinal(produk)),
                        style: const TextStyle(
                          color: Colors.teal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Stok ${produk.stok}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          if (jumlah > 0)
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.teal,
                              child: Text(
                                '$jumlah',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _bagianKeranjang() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shopping_cart, color: Colors.teal),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Keranjang Belanja',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Text('$_totalItem item'),
                IconButton(
                  tooltip: 'Kosongkan keranjang',
                  onPressed: _keranjang.isEmpty
                      ? null
                      : () => setState(() => _keranjang.clear()),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                ),
              ],
            ),
            const Divider(),
            if (_keranjang.isEmpty)
              const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: Text('Belum ada produk dipilih.')),
              )
            else
              ..._keranjang.map((item) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.produk.nama,
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    '${_rupiah.format(_hargaFinal(item.produk))} Ã— ${item.kuantiti} = ${_rupiah.format(item.subtotal)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _ubahJumlah(item, -1),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('${item.kuantiti}'),
                      IconButton(
                        onPressed: () => _ubahJumlah(item, 1),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                      IconButton(
                        onPressed: () => _hapusItem(item),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _bagianPembayaran() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Informasi Pembayaran',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<int>(
              value: _kasirId,
              decoration: const InputDecoration(
                labelText: 'Pilih Kasir',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              items: _karyawan
                  .where((k) => k.id != null)
                  .map(
                    (k) => DropdownMenuItem<int>(
                      value: k.id!,
                      child: Text(k.namaKaryawan),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => _kasirId = value);
              },
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<int?>(
              value: _pelangganId,
              decoration: const InputDecoration(
                labelText: 'Pelanggan (Opsional)',
                prefixIcon: Icon(Icons.people_outline),
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Pelanggan Umum'),
                ),
                ..._pelanggan
                    .where((p) => p.id != null)
                    .map(
                      (p) => DropdownMenuItem<int?>(
                        value: p.id,
                        child: Text(p.namaPelanggan),
                      ),
                    ),
              ],
              onChanged: (value) {
                setState(() => _pelangganId = value);
              },
            ),

            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _metodePembayaran,
              decoration: const InputDecoration(
                labelText: 'Metode Pembayaran',
                prefixIcon: Icon(Icons.payment),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                DropdownMenuItem(value: 'Transfer', child: Text('Transfer')),
                DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                DropdownMenuItem(value: 'Debit', child: Text('Kartu Debit')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _metodePembayaran = value);
                }
              },
            ),

            const SizedBox(height: 12),

            TextField(
              controller: _bayarController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Nominal Pembayaran',
                prefixText: 'Rp ',
                prefixIcon: Icon(Icons.payments_outlined),
                border: OutlineInputBorder(),
                hintText: 'Masukkan nominal pembayaran',
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 14),

            _barisNota('Total Belanja', _totalBelanja),
            _barisNota('Uang Dibayar', _nominalBayar),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Kembalian',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  _rupiah.format(_kembalian),
                  style: const TextStyle(
                    color: Colors.teal,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _saving || _keranjang.isEmpty
                    ? null
                    : _simpanTransaksi,
                icon: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(_saving ? 'Menyimpan...' : 'PROSES TRANSAKSI'),
                style: FilledButton.styleFrom(backgroundColor: Colors.teal),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaksi Kasir POS'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadData,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  const Text(
                    'Pilih Produk',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  _bagianProduk(),
                  const SizedBox(height: 18),
                  _bagianKeranjang(),
                  const SizedBox(height: 12),
                  _bagianPembayaran(),
                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }
}

