import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pelanggan.dart';
import '../helpers/database_helper.dart';
import 'form_pelanggan_page.dart';

class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});

  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
  final _search = TextEditingController();
  List<Pelanggan> _data = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _muatData() async {
    setState(() => _loading = true);
    try {
      final rows = await DatabaseHelper.instance.getAllPelanggan();
      if (!mounted) return;
      setState(() {
        _data = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
    }
  }

  Future<void> _cari(String keyword) async {
    final rows = keyword.trim().isEmpty
        ? await DatabaseHelper.instance.getAllPelanggan()
        : await DatabaseHelper.instance.searchPelanggan(keyword.trim());

    if (!mounted) return;
    setState(() => _data = rows);
  }

  Future<void> _tambah() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const FormPelangganPage()),
    );
    if (result == true) _muatData();
  }

  Future<void> _edit(Pelanggan p) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormPelangganPage(pelanggan: p)),
    );
    if (result == true) _muatData();
  }

  Future<void> _hapus(Pelanggan p) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pelanggan?'),
        content: Text('Hapus ${p.namaPelanggan}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (yakin == true && p.id != null) {
      await DatabaseHelper.instance.deletePelanggan(p.id!);
      _muatData();
    }
  }

  Future<void> _bukaMaps(Pelanggan p) async {
    if (!p.hasLocation) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${p.latitude},${p.longitude}',
    );

    try {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google Maps gagal dibuka: $e')));
    }
  }

  Widget _kartu(Pelanggan p) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.teal.shade100,
                  child: Text(
                    p.namaPelanggan.isEmpty
                        ? 'P'
                        : p.namaPelanggan[0].toUpperCase(),
                    style: const TextStyle(color: Colors.teal),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.namaPelanggan,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        p.kodePelanggan,
                        style: const TextStyle(color: Colors.teal),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(),
            Row(
              children: [
                const Icon(Icons.phone, size: 18, color: Colors.teal),
                const SizedBox(width: 8),
                Text(p.nomorWa),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on, size: 18, color: Colors.teal),
                const SizedBox(width: 8),
                Expanded(child: Text(p.alamat)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              p.coordinateText,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const Divider(),
            Row(
              children: [
                if (p.hasLocation)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _bukaMaps(p),
                      icon: const Icon(Icons.directions),
                      label: const Text('Google Maps'),
                    ),
                  )
                else
                  const Expanded(
                    child: Text(
                      'Lokasi belum tersedia',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                IconButton(
                  onPressed: () => _edit(p),
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  tooltip: 'Edit',
                ),
                IconButton(
                  onPressed: () => _hapus(p),
                  icon: const Icon(Icons.delete, color: Colors.red),
                  tooltip: 'Hapus',
                ),
              ],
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
        title: const Text('Kelola Pelanggan & CRM'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              controller: _search,
              onChanged: _cari,
              decoration: InputDecoration(
                hintText: 'Cari nama, kode, atau nomor WA...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _search.clear();
                    _cari('');
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _data.isEmpty
                ? const Center(child: Text('Belum ada data pelanggan.'))
                : RefreshIndicator(
                    onRefresh: _muatData,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 90),
                      itemCount: _data.length,
                      itemBuilder: (context, index) => _kartu(_data[index]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Pelanggan'),
      ),
    );
  }
}
