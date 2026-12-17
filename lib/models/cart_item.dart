import 'produk.dart';

class CartItem {
  final Produk produk;
  int kuantiti;

  CartItem({
    required this.produk,
    this.kuantiti = 1,
  });

  // Menghitung subtotal harga produk
  double get subtotal => produk.hargaJual * kuantiti;

  // Menambah jumlah barang selama stok masih tersedia
  bool tambahKuantiti() {
    if (kuantiti < produk.stok) {
      kuantiti++;
      return true;
    }
    return false;
  }

  // Mengurangi jumlah barang minimal satu
  bool kurangiKuantiti() {
    if (kuantiti > 1) {
      kuantiti--;
      return true;
    }
    return false;
  }
}
