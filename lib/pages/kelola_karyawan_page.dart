import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/database_helper.dart';
import '../models/karyawan.dart';
import 'form_karyawan_page.dart';

class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});

  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  List<Karyawan> _karyawan = [];
  int? _activeId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  Future<void> _muatData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = await DatabaseHelper.instance.getAllKaryawan();
    if (!mounted) return;
    setState(() {
      _karyawan = data;
      _activeId = prefs.getInt('active_cashier_id');
      _loading = false;
    });
  }

  Future<void> _pilihKasir(Karyawan k) async {
    if (k.peran != 'Kasir') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hanya karyawan dengan peran Kasir yang dapat dipilih.',
          ),
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('active_cashier_id', k.id!);
    await prefs.setString('active_cashier_name', k.namaKaryawan);
    if (!mounted) return;
    setState(() => _activeId = k.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${k.namaKaryawan} ditetapkan sebagai kasir aktif.'),
      ),
    );
  }

  Future<void> _tambah() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FormKaryawanPage()),
    );
    if (result == true) _muatData();
  }

  Future<void> _edit(Karyawan k) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FormKaryawanPage(karyawan: k)),
    );
    if (result == true) _muatData();
  }

  Future<void> _hapus(Karyawan k) async {
    if (k.id == _activeId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kasir aktif tidak dapat dihapus. Pilih kasir lain terlebih dahulu.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Karyawan?'),
        content: Text('Yakin ingin menghapus ${k.namaKaryawan}?'),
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

    if (yakin == true) {
      await DatabaseHelper.instance.deleteKaryawan(k.id!);
      _muatData();
    }
  }

  Color _warnaPeran(String peran) {
    switch (peran) {
      case 'Admin':
        return Colors.orange;
      case 'Manajer':
        return Colors.purple;
      default:
        return Colors.teal;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Karyawan'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Karyawan'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _karyawan.isEmpty
          ? const Center(child: Text('Belum ada data karyawan.'))
          : RefreshIndicator(
              onRefresh: _muatData,
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                itemCount: _karyawan.length,
                itemBuilder: (context, index) {
                  final k = _karyawan[index];
                  final aktif = k.id == _activeId;

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: aktif ? Colors.teal : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: _warnaPeran(k.peran)
                                    .withOpacity(0.12),
                                child: Icon(
                                  Icons.person,
                                  color: _warnaPeran(k.peran),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      k.namaKaryawan,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _warnaPeran(k.peran)
                                            .withOpacity(0.12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        k.peran,
                                        style: TextStyle(
                                          color: _warnaPeran(k.peran),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (aktif)
                                const Chip(
                                  avatar: Icon(
                                    Icons.star,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  label: Text('Kasir Aktif'),
                                  backgroundColor: Colors.teal,
                                  labelStyle: TextStyle(color: Colors.white),
                                ),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            children: [
                              TextButton.icon(
                                onPressed: () => _edit(k),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Edit'),
                              ),
                              TextButton.icon(
                                onPressed: () => _hapus(k),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Hapus'),
                              ),
                              const Spacer(),
                              if (k.peran == 'Kasir' && !aktif)
                                FilledButton(
                                  onPressed: () => _pilihKasir(k),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: Colors.teal,
                                  ),
                                  child: const Text('Pilih Aktif'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
