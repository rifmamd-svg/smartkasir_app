import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/transaksi.dart';

class ThermalReceiptHelper {
  static String _rupiah(num value) {
    final angka = value.toInt().toString();
    return 'Rp ${angka.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}';
  }

  static String _center32(String value) {
    if (value.length >= 32) return value.substring(0, 32);
    final left = ((32 - value.length) / 2).floor();
    return '${' ' * left}$value';
  }

  static String _leftRight32(String left, String right) {
    final maxLeft = 32 - right.length - 1;
    final textLeft = left.length > maxLeft ? left.substring(0, maxLeft) : left;
    return textLeft.padRight(32 - right.length) + right;
  }

  static Future<String> generateThermalText58mm({
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final namaToko = prefs.getString('nama_toko') ?? 'SmartKasir';
    final alamat = prefs.getString('alamat_toko') ?? '';
    final footer =
        prefs.getString('footer_struk') ?? 'Terima kasih atas kunjungan Anda!';

    final out = StringBuffer();
    out.writeln(_center32(namaToko));
    if (alamat.trim().isNotEmpty) {
      out.writeln(_center32(alamat));
    }
    out.writeln('=' * 32);
    out.writeln('No: ${transaksi.nomorFaktur}');
    out.writeln('Tgl: ${transaksi.tanggalTransaksi}');
    out.writeln('Kasir: ${transaksi.namaKaryawan ?? '-'}');
    out.writeln('Pelanggan: ${transaksi.namaPelanggan ?? 'Umum'}');
    out.writeln('-' * 32);

    for (final item in details) {
      out.writeln(item.namaProduk);
      out.writeln(
        _leftRight32(
          '${item.jumlahQty} x ${_rupiah(item.hargaSatuan)}',
          _rupiah(item.subtotal),
        ),
      );
    }

    out.writeln('-' * 32);
    out.writeln(_leftRight32('Total item', '${transaksi.totalItem}'));
    out.writeln(_leftRight32('TOTAL', _rupiah(transaksi.totalBelanja)));
    out.writeln(_leftRight32('Bayar', _rupiah(transaksi.nominalBayar)));
    out.writeln(_leftRight32('Kembali', _rupiah(transaksi.nominalKembali)));
    out.writeln('Metode: ${transaksi.metodePembayaran}');
    out.writeln('=' * 32);
    for (final line in footer.split('\n')) {
      out.writeln(_center32(line));
    }
    out.writeln();
    out.writeln();
    return out.toString();
  }

  static String generateCsvReport(List<Transaksi> transaksi) {
    final out = StringBuffer();
    out.writeln(
      'Nomor Faktur,Tanggal,Kasir,Pelanggan,Total Item,Total Belanja,'
      'Nominal Bayar,Kembalian,Metode,Status',
    );

    String escape(String value) => '"${value.replaceAll('"', '""')}"';

    for (final item in transaksi) {
      out.writeln(
        [
          escape(item.nomorFaktur),
          escape(item.tanggalTransaksi),
          escape(item.namaKaryawan ?? ''),
          escape(item.namaPelanggan ?? 'Umum'),
          item.totalItem,
          item.totalBelanja.toStringAsFixed(0),
          item.nominalBayar.toStringAsFixed(0),
          item.nominalKembali.toStringAsFixed(0),
          escape(item.metodePembayaran),
          escape(item.statusTransaksi),
        ].join(','),
      );
    }
    return out.toString();
  }

  static Future<void> showThermalPreviewDialog(
    BuildContext context, {
    required Transaksi transaksi,
    required List<DetailTransaksi> details,
  }) async {
    final text = await generateThermalText58mm(
      transaksi: transaksi,
      details: details,
    );
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Pratinjau Struk 58mm'),
        content: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                text,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.black,
                  height: 1.35,
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: text));
              if (dialogContext.mounted) {
                ScaffoldMessenger.of(
                  dialogContext,
                ).showSnackBar(const SnackBar(content: Text('Struk disalin.')));
              }
            },
            icon: const Icon(Icons.copy),
            label: const Text('Salin'),
          ),
          TextButton.icon(
            onPressed: () async {
              final uri = Uri.parse(
                'https://wa.me/?text=${Uri.encodeComponent(text)}',
              );
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.share),
            label: const Text('WhatsApp'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Pratinjau siap. Hubungkan printer ESC/POS '
                    'untuk pencetakan fisik.',
                  ),
                ),
              );
            },
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }
}
