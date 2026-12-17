import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../models/karyawan.dart';

class FormKaryawanPage extends StatefulWidget {
  final Karyawan? karyawan;

  const FormKaryawanPage({super.key, this.karyawan});

  @override
  State<FormKaryawanPage> createState() => _FormKaryawanPageState();
}

class _FormKaryawanPageState extends State<FormKaryawanPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _pinController = TextEditingController();
  String _peran = 'Kasir';
  bool _menyimpan = false;

  bool get _isEdit => widget.karyawan != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _namaController.text = widget.karyawan!.namaKaryawan;
      _pinController.text = widget.karyawan!.pin;
      _peran = widget.karyawan!.peran;
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _menyimpan = true);

    try {
      final data = Karyawan(
        id: widget.karyawan?.id,
        namaKaryawan: _namaController.text.trim(),
        pin: _pinController.text.trim(),
        peran: _peran,
      );

      if (_isEdit) {
        await DatabaseHelper.instance.updateKaryawan(data);
      } else {
        await DatabaseHelper.instance.insertKaryawan(data);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Data karyawan berhasil diperbarui.'
                : 'Karyawan berhasil ditambahkan.',
          ),
          backgroundColor: Colors.teal,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Karyawan' : 'Tambah Karyawan'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.badge, size: 70, color: Colors.teal),
              const SizedBox(height: 20),
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Karyawan',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama karyawan wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'PIN (4 Digit)',
                  prefixIcon: Icon(Icons.lock),
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) {
                  if (value == null || !RegExp(r'^\d{4}$').hasMatch(value)) {
                    return 'PIN harus terdiri dari 4 angka.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: _peran,
                decoration: const InputDecoration(
                  labelText: 'Peran Karyawan',
                  prefixIcon: Icon(Icons.work),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'Kasir', child: Text('Kasir')),
                  DropdownMenuItem(value: 'Admin', child: Text('Admin')),
                  DropdownMenuItem(value: 'Manajer', child: Text('Manajer')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _peran = value);
                },
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _menyimpan ? null : _simpan,
                icon: const Icon(Icons.save),
                label: Text(_menyimpan ? 'Menyimpan...' : 'Simpan Karyawan'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
