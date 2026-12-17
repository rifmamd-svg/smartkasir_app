import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../helpers/database_helper.dart';
import '../models/pelanggan.dart';

class FormPelangganPage extends StatefulWidget {
  final Pelanggan? pelanggan;

  const FormPelangganPage({super.key, this.pelanggan});

  @override
  State<FormPelangganPage> createState() => _FormPelangganPageState();
}

class _FormPelangganPageState extends State<FormPelangganPage> {
  final _formKey = GlobalKey<FormState>();
  final _kode = TextEditingController();
  final _nama = TextEditingController();
  final _wa = TextEditingController();
  final _alamat = TextEditingController();
  final _lat = TextEditingController();
  final _lon = TextEditingController();

  bool _gpsLoading = false;
  bool _saving = false;

  bool get _isEdit => widget.pelanggan != null;

  @override
  void initState() {
    super.initState();

    if (_isEdit) {
      final p = widget.pelanggan!;
      _kode.text = p.kodePelanggan;
      _nama.text = p.namaPelanggan;
      _wa.text = p.nomorWa;
      _alamat.text = p.alamat;
      _lat.text = p.latitude?.toString() ?? '';
      _lon.text = p.longitude?.toString() ?? '';
    } else {
      _buatKode();
    }
  }

  Future<void> _buatKode() async {
    final jumlah = await DatabaseHelper.instance.countPelanggan();
    if (!mounted) return;
    _kode.text = 'CUST-${(jumlah + 1).toString().padLeft(4, '0')}';
  }

  @override
  void dispose() {
    _kode.dispose();
    _nama.dispose();
    _wa.dispose();
    _alamat.dispose();
    _lat.dispose();
    _lon.dispose();
    super.dispose();
  }

  Future<void> _ambilGps() async {
    setState(() => _gpsLoading = true);

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        throw Exception('Aktifkan layanan lokasi perangkat.');
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi belum diberikan.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      _lat.text = position.latitude.toStringAsFixed(6);
      _lon.text = position.longitude.toStringAsFixed(6);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat GPS berhasil direkam.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('GPS gagal: $e')));
    } finally {
      if (mounted) setState(() => _gpsLoading = false);
    }
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    final latitude = _lat.text.trim().isEmpty
        ? null
        : double.tryParse(_lat.text.trim());
    final longitude = _lon.text.trim().isEmpty
        ? null
        : double.tryParse(_lon.text.trim());

    if ((_lat.text.trim().isNotEmpty && latitude == null) ||
        (_lon.text.trim().isNotEmpty && longitude == null) ||
        ((latitude == null) != (longitude == null))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat GPS tidak valid.')),
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final p = Pelanggan(
        id: widget.pelanggan?.id,
        kodePelanggan: _kode.text.trim(),
        namaPelanggan: _nama.text.trim(),
        nomorWa: _wa.text.trim(),
        alamat: _alamat.text.trim(),
        latitude: latitude,
        longitude: longitude,
        createdAt: widget.pelanggan?.createdAt.isNotEmpty == true
            ? widget.pelanggan!.createdAt
            : DateTime.now().toIso8601String(),
      );

      if (_isEdit) {
        await DatabaseHelper.instance.updatePelanggan(p);
      } else {
        await DatabaseHelper.instance.insertPelanggan(p);
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _input(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType? keyboard,
    String? Function(String?)? validator,
    bool readOnly = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        readOnly: readOnly,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        validator: validator,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Pelanggan' : 'Tambah Pelanggan'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.people_alt_outlined,
                size: 60,
                color: Colors.teal,
              ),
              const SizedBox(height: 20),
              _input(
                'Kode Pelanggan',
                _kode,
                Icons.badge_outlined,
                readOnly: true,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Kode wajib diisi' : null,
              ),
              _input(
                'Nama Pelanggan',
                _nama,
                Icons.person_outline,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nama wajib diisi' : null,
              ),
              _input(
                'Nomor WhatsApp',
                _wa,
                Icons.phone,
                keyboard: TextInputType.phone,
                validator: (v) => v == null || v.trim().length < 9
                    ? 'Nomor WA tidak valid'
                    : null,
              ),
              _input(
                'Alamat Pelanggan',
                _alamat,
                Icons.home_outlined,
                maxLines: 2,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Alamat wajib diisi' : null,
              ),
              Card(
                color: Colors.teal.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'LOKASI GPS PELANGGAN',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ambil koordinat saat berada di lokasi pelanggan.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _gpsLoading ? null : _ambilGps,
                        icon: _gpsLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                        label: Text(
                          _gpsLoading ? 'Mengambil GPS...' : 'Ambil Lokasi GPS',
                        ),
                      ),
                      const SizedBox(height: 12),
                      _input(
                        'Latitude',
                        _lat,
                        Icons.explore,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                      _input(
                        'Longitude',
                        _lon,
                        Icons.explore_outlined,
                        keyboard: const TextInputType.numberWithOptions(
                          decimal: true,
                          signed: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _saving ? null : _simpan,
                icon: const Icon(Icons.save),
                label: Text(_saving ? 'Menyimpan...' : 'Simpan Pelanggan'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
