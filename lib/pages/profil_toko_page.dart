import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'kelola_karyawan_page.dart';
import 'kelola_pelanggan_page.dart';

class ProfilTokoPage extends StatefulWidget {
  const ProfilTokoPage({super.key});

  @override
  State<ProfilTokoPage> createState() => _ProfilTokoPageState();
}

class _ProfilTokoPageState extends State<ProfilTokoPage> {
  final _nama = TextEditingController();
  final _alamat = TextEditingController();
  final _wa = TextEditingController();
  final _footer = TextEditingController();

  String _kasirAktif = 'Belum Ditentukan';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _muatProfil();
  }

  Future<void> _muatProfil() async {
    final prefs = await SharedPreferences.getInstance();
    _nama.text = prefs.getString('nama_toko') ?? 'SmartKasir Poliban';
    _alamat.text =
        prefs.getString('alamat_toko') ??
        'Jl. Brigjend H. Hasan Basry, Banjarmasin';
    _wa.text = prefs.getString('no_wa') ?? '081234567890';
    _footer.text = prefs.getString('footer_struk') ?? 'Terima Kasih Atas Kunjungan Anda! Barang\nyang sudah dibeli tidak dapat ditukar.';
    if (!mounted) return;
    setState(() {
      _kasirAktif =
          prefs.getString('active_cashier_name') ?? 'Belum Ditentukan';
      _loading = false;
    });
  }

  Future<void> _simpanProfil() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('nama_toko', _nama.text.trim());
    await prefs.setString('alamat_toko', _alamat.text.trim());
    await prefs.setString('no_wa', _wa.text.trim());
    await prefs.setString('footer_struk', _footer.text.trim());

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Profil toko berhasil disimpan.'),
        backgroundColor: Colors.teal,
      ),
    );
  }

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    _wa.dispose();
    _footer.dispose();
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Toko & Pengaturan'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kasir Aktif',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_pin,
                        color: Colors.teal,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _kasirAktif,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const KelolaKaryawanPage(),
                        ),
                      );
                      _muatProfil();
                    },
                    icon: const Icon(Icons.people),
                    label: const Text('Kelola Karyawan'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.teal,
                child: Icon(Icons.location_on, color: Colors.white),
              ),
              title: const Text(
                'Data Pelanggan & Lokasi GPS',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Kelola pelanggan dan Google Maps'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const KelolaPelangganPage(),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          const Text(
            'Identitas Toko',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _field('Nama Toko', _nama, Icons.store),
          _field('Alamat Toko', _alamat, Icons.location_on, maxLines: 2),
          _field(
            'Nomor WhatsApp',
            _wa,
            Icons.phone,
            keyboardType: TextInputType.phone,
          ),
          _field('Footer Struk', _footer, Icons.receipt, maxLines: 3),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _simpanProfil,
            icon: const Icon(Icons.save),
            label: const Text('Simpan Profil Toko'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.teal,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}
