class Pelanggan {
  final int? id;
  final String kodePelanggan;
  final String namaPelanggan;
  final String nomorWa;
  final String alamat;
  final double? latitude;
  final double? longitude;
  final String createdAt;

  const Pelanggan({
    this.id,
    required this.kodePelanggan,
    required this.namaPelanggan,
    required this.nomorWa,
    required this.alamat,
    this.latitude,
    this.longitude,
    required this.createdAt,
  });

  bool get hasLocation => latitude != null && longitude != null;

  String get coordinateText {
    if (!hasLocation) return 'GPS belum direkam';
    return '${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}';
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'kode_pelanggan': kodePelanggan,
    'nama_pelanggan': namaPelanggan,
    'nomor_wa': nomorWa,
    'alamat': alamat,
    'latitude': latitude,
    'longitude': longitude,
    'created_at': createdAt,
  };

  factory Pelanggan.fromMap(Map<String, dynamic> map) {
    return Pelanggan(
      id: map['id'] as int?,
      kodePelanggan: map['kode_pelanggan'] as String,
      namaPelanggan: map['nama_pelanggan'] as String,
      nomorWa: map['nomor_wa'] as String,
      alamat: map['alamat'] as String,
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      createdAt: map['created_at'] as String? ?? '',
    );
  }
}
