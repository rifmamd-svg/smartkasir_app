import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../helpers/thermal_receipt_helper.dart';

import '../helpers/database_helper.dart';
import '../models/transaksi.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  final TextEditingController _searchController = TextEditingController();
  late Future<List<Transaksi>> _futureTransaksi;
  late Future<Map<String, dynamic>> _futureRingkasan;

  @override
  void initState() {
    super.initState();
    _loadTransaksi();
    _loadRingkasan();
  }

  void _loadTransaksi() {
    _futureTransaksi = DatabaseHelper.instance.getAllTransaksi();
  }

  void _loadRingkasan() {
    _futureRingkasan = _ambilRingkasan();
  }

  Future<Map<String, dynamic>> _ambilRingkasan() async {
    final db = await DatabaseHelper.instance.database;
    final tanggal = DateTime.now().toIso8601String().substring(0, 10);

    final hasil = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_belanja), 0) AS total_omzet,
        COUNT(*) AS total_transaksi,
        COALESCE(SUM(total_item), 0) AS total_item
      FROM transaksi
      WHERE tanggal_transaksi LIKE ?
      AND status_transaksi = 'SELESAI'
    ''',
      ['$tanggal%'],
    );

    return hasil.first;
  }

  Future<void> _refresh() async {
    setState(() {
      _loadTransaksi();
      _loadRingkasan();
    });
    await _futureTransaksi;
    await _futureRingkasan;
  }

  String _rupiah(double value) {
    return 'Rp ${value.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')}';
  }

  String _formatTanggal(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  Future<void> _cetakUlang(Transaksi transaksi) async {
    if (transaksi.id == null) return;

    try {
      final details = await DatabaseHelper.instance.getDetailTransaksi(
        transaksi.id!,
      );

      if (!mounted) return;

      await ThermalReceiptHelper.showThermalPreviewDialog(
        context,
        transaksi: transaksi,
        details: details,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal membuka struk: $e')));
    }
  }

  Future<void> _eksporCsv() async {
    try {
      final daftar = await DatabaseHelper.instance.getAllTransaksi();
      if (!mounted) return;

      if (daftar.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada transaksi untuk diekspor.')),
        );
        return;
      }

      final csv = ThermalReceiptHelper.generateCsvReport(daftar);

      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Ekspor Laporan CSV'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: SelectableText(
                csv,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Ekspor laporan CSV',
              onPressed: _eksporCsv,
              icon: const Icon(Icons.file_download_outlined),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.copy),
              label: const Text('Salin CSV'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('CSV berhasil disalin. Tempelkan di Excel.'),
                  ),
                );
              },
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyiapkan CSV: $e')));
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Penjualan'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Ekspor laporan CSV',
            onPressed: _eksporCsv,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari nomor faktur atau pelanggan...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          FutureBuilder<Map<String, dynamic>>(
            future: _futureRingkasan,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: LinearProgressIndicator(),
                );
              }

              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Gagal memuat laporan: ${snapshot.error}'),
                );
              }

              final ringkasan = snapshot.data ?? {};
              final omzet = (ringkasan['total_omzet'] as num?)?.toDouble() ?? 0;
              final jumlahTransaksi =
                  (ringkasan['total_transaksi'] as num?)?.toInt() ?? 0;
              final jumlahItem =
                  (ringkasan['total_item'] as num?)?.toInt() ?? 0;

              return Card(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                color: Colors.teal.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.analytics, color: Colors.teal),
                          const SizedBox(width: 8),
                          const Text(
                            'Ringkasan Penjualan Hari Ini',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _rupiah(omzet),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      const Text(
                        'Total Omzet Hari Ini',
                        style: TextStyle(color: Colors.black54),
                      ),
                      const Divider(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.receipt_long,
                                  color: Colors.teal,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '$jumlahTransaksi',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const Text(
                                  'Transaksi',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.shopping_bag,
                                  color: Colors.teal,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '$jumlahItem',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                                const Text(
                                  'Item Terjual',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Expanded(
            child: FutureBuilder<List<Transaksi>>(
              future: _futureTransaksi,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal memuat data: ${snapshot.error}'),
                  );
                }

                final semua = snapshot.data ?? [];
                final keyword = _searchController.text.toLowerCase();

                final data = semua.where((item) {
                  return item.nomorFaktur.toLowerCase().contains(keyword) ||
                      (item.namaPelanggan ?? '').toLowerCase().contains(
                        keyword,
                      ) ||
                      (item.namaKaryawan ?? '').toLowerCase().contains(keyword);
                }).toList();

                if (data.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.receipt_long_outlined,
                          size: 65,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          semua.isEmpty
                              ? 'Belum ada transaksi penjualan.'
                              : 'Transaksi tidak ditemukan.',
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: data.length,
                    itemBuilder: (context, index) {
                      final item = data[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.teal.shade50,
                            child: const Icon(
                              Icons.receipt_long,
                              color: Colors.teal,
                            ),
                          ),
                          title: Text(
                            item.nomorFaktur,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${_formatTanggal(item.tanggalTransaksi)}\n'
                            'Pelanggan: ${item.namaPelanggan ?? 'Umum'}',
                          ),
                          children: [
                            const Divider(),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                children: [
                                  _info('Kasir', item.namaKaryawan ?? '-'),
                                  _info(
                                    'Metode pembayaran',
                                    item.metodePembayaran,
                                  ),
                                  _info('Jumlah item', '${item.totalItem}'),
                                  _info(
                                    'Total belanja',
                                    _rupiah(item.totalBelanja),
                                  ),
                                  _info(
                                    'Uang dibayar',
                                    _rupiah(item.nominalBayar),
                                  ),
                                  _info(
                                    'Kembalian',
                                    _rupiah(item.nominalKembali),
                                  ),
                                  _info('Status', item.statusTransaksi),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _cetakUlang(item),
                                      icon: const Icon(Icons.print),
                                      label: const Text(
                                        'Cetak Ulang Struk 58mm',
                                      ),
                                    ),
                                  ),
                                  const Divider(),
                                  const Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Detail Produk',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  FutureBuilder<List<DetailTransaksi>>(
                                    future: DatabaseHelper.instance
                                        .getDetailTransaksi(item.id!),
                                    builder: (context, detailSnapshot) {
                                      if (detailSnapshot.connectionState ==
                                          ConnectionState.waiting) {
                                        return const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(),
                                        );
                                      }

                                      if (detailSnapshot.hasError) {
                                        return const Text(
                                          'Gagal memuat detail produk.',
                                        );
                                      }

                                      final details = detailSnapshot.data ?? [];

                                      if (details.isEmpty) {
                                        return const Text(
                                          'Detail produk tidak tersedia.',
                                        );
                                      }

                                      return Column(
                                        children: details.map((detail) {
                                          return ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            title: Text(detail.namaProduk),
                                            subtitle: Text(
                                              '${_rupiah(detail.hargaSatuan)} x ${detail.jumlahQty}',
                                            ),
                                            trailing: Text(
                                              _rupiah(detail.subtotal),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
