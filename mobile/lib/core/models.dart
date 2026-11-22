num _n(dynamic v) => v is num ? v : num.tryParse('$v') ?? 0;

int _toId(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('$v') ?? 0;
}

DateTime _toDate(dynamic v) {
  if (v is DateTime) return v;
  if (v is String && v.isNotEmpty) {
    return DateTime.tryParse(v) ?? DateTime.now();
  }
  return DateTime.now();
}

String _namaBeras(dynamic v) {
  if (v == null) return '-';
  if (v is Map) return v['nama']?.toString() ?? '-';
  if (v is String) return v;
  return '$v';
}

class Pinjaman {
  final int id;
  final String nama;
  final num jumlah;
  final String status; // aktif | lunas
  final DateTime createdAt;

  Pinjaman({
    required this.id,
    required this.nama,
    required this.jumlah,
    required this.status,
    required this.createdAt,
  });

  bool get aktif => status == 'aktif';
  bool get lama => status == 'lama';
  bool get lunas => status == 'lunas';
  bool get belumLunas => status != 'lunas';

  factory Pinjaman.fromJson(Map<String, dynamic> j) => Pinjaman(
        id: _toId(j['id']),
        nama: j['nama'] ?? '',
        jumlah: _n(j['jumlah']),
        status: j['status'] ?? 'aktif',
        createdAt: _toDate(j['created_at']),
      );
}

class JenisBeras {
  final int id;
  final String nama;
  final num stok;
  final num harga;
  final int dipakai;
  final bool isKemasan;
  final num beratKemasan;
  final num hargaKemasan;
  final num stokKemasan;

  JenisBeras(
    this.id,
    this.nama,
    this.stok,
    this.harga, [
    this.dipakai = 0,
    this.isKemasan = false,
    this.beratKemasan = 0,
    this.hargaKemasan = 0,
    this.stokKemasan = 0,
  ]);

  num get total {
    if (isKemasan && hargaKemasan > 0 && stokKemasan > 0) {
      return (stokKemasan * hargaKemasan).round();
    }
    return (stok * harga).round();
  }

  factory JenisBeras.fromJson(Map<String, dynamic> j) => JenisBeras(
        _toId(j['id']),
        j['nama'] ?? '',
        _n(j['stok']),
        _n(j['harga']),
        _toId(j['beras_count']),
        j['is_kemasan'] == true || j['is_kemasan'] == 1,
        _n(j['berat_kemasan']),
        _n(j['harga_kemasan']),
        _n(j['stok_kemasan']),
      );
}

class SaldoItem {
  final int id;
  final String nama;
  final num nominal;
  final DateTime createdAt;

  SaldoItem({
    required this.id,
    required this.nama,
    required this.nominal,
    required this.createdAt,
  });

  factory SaldoItem.fromJson(Map<String, dynamic> j) => SaldoItem(
        id: _toId(j['id']),
        nama: j['nama'] ?? '',
        nominal: _n(j['nominal']),
        createdAt: _toDate(j['created_at']),
      );
}

class SaldoTambahanItem {
  final int id;
  final String keterangan;
  final num nominal;
  final String status;
  final DateTime createdAt;

  SaldoTambahanItem({
    required this.id,
    required this.keterangan,
    required this.nominal,
    required this.status,
    required this.createdAt,
  });

  bool get aktif => status == 'aktif';

  factory SaldoTambahanItem.fromJson(Map<String, dynamic> j) =>
      SaldoTambahanItem(
        id: _toId(j['id']),
        keterangan: j['keterangan'] ?? '',
        nominal: _n(j['nominal']),
        status: j['status'] ?? 'aktif',
        createdAt: _toDate(j['created_at']),
      );
}

/// Saldo Beras di Gudang — TANPA Status sesuai permintaan user
class SaldoBerasItem {
  final int id;
  final int jenisBerasId;
  final String jenisBeras;
  final String pemilik;
  final num berat;
  final num hargaSatuan;
  final num total;
  final DateTime createdAt;

  SaldoBerasItem({
    required this.id,
    required this.jenisBerasId,
    required this.jenisBeras,
    required this.pemilik,
    required this.berat,
    required this.hargaSatuan,
    required this.total,
    required this.createdAt,
  });

  factory SaldoBerasItem.fromJson(Map<String, dynamic> j) => SaldoBerasItem(
        id: _toId(j['id']),
        jenisBerasId: _toId(j['jenis_beras_id']),
        jenisBeras: _namaBeras(j['jenis_beras']),
        pemilik: j['pemilik'] ?? '',
        berat: _n(j['berat']),
        hargaSatuan: _n(j['harga_satuan']),
        total: _n(j['total']),
        createdAt: _toDate(j['created_at']),
      );
}

class BerasBelumBayar {
  final int id;
  final int jenisBerasId;
  final String pemilik;
  final String jenisBeras;
  final num berat;
  final num hargaPerKg;
  final num total;
  final bool potongPinjaman;
  final List<Pinjaman> pinjaman;
  final DateTime createdAt;
  final DateTime? dibayarAt;

  BerasBelumBayar({
    required this.id,
    required this.jenisBerasId,
    required this.pemilik,
    required this.jenisBeras,
    required this.berat,
    required this.hargaPerKg,
    required this.total,
    required this.potongPinjaman,
    required this.pinjaman,
    required this.createdAt,
    this.dibayarAt,
  });

  num get totalPinjaman =>
      pinjaman.where((p) => p.aktif).fold<num>(0, (a, p) => a + p.jumlah);
  num get bersih => total;

  factory BerasBelumBayar.fromJson(Map<String, dynamic> j) => BerasBelumBayar(
        id: _toId(j['id']),
        jenisBerasId: _toId(j['jenis_beras_id']),
        pemilik: j['pemilik'] ?? '',
        jenisBeras: _namaBeras(j['jenis_beras']),
        berat: _n(j['berat']),
        hargaPerKg: _n(j['harga_per_kg']),
        total: _n(j['total']),
        potongPinjaman:
            j['potong_pinjaman'] == true || j['potong_pinjaman'] == 1,
        pinjaman: ((j['pinjaman'] ?? []) as List)
            .map((e) => Pinjaman.fromJson(e is Map<String, dynamic>
                ? e
                : Map<String, dynamic>.from(e as Map)))
            .toList(),
        createdAt: _toDate(j['created_at']),
        dibayarAt: j['dibayar_at'] != null
            ? DateTime.tryParse('${j['dibayar_at']}')
            : null,
      );
}

class TransaksiKasirItem {
  final int id;
  final String tipe; // 'beli' | 'jual'
  final int jenisBerasId;
  final String jenisBeras;
  final String namaPihak;
  final num berat;
  final num hargaPerKg;
  final num total;
  final String? catatan;
  final DateTime createdAt;
  final bool isKemasan;
  final num banyaknyaSak;
  final num hargaPerSak;

  TransaksiKasirItem({
    required this.id,
    required this.tipe,
    required this.jenisBerasId,
    required this.jenisBeras,
    required this.namaPihak,
    required this.berat,
    required this.hargaPerKg,
    required this.total,
    this.catatan,
    required this.createdAt,
    this.isKemasan = false,
    this.banyaknyaSak = 0,
    this.hargaPerSak = 0,
  });

  bool get isJual => tipe == 'jual';

  factory TransaksiKasirItem.fromJson(Map<String, dynamic> j) =>
      TransaksiKasirItem(
        id: _toId(j['id']),
        tipe: j['tipe'] ?? 'jual',
        jenisBerasId: _toId(j['jenis_beras_id']),
        jenisBeras: _namaBeras(j['jenis_beras']),
        namaPihak: j['nama_pihak'] ?? '',
        berat: _n(j['berat']),
        hargaPerKg: _n(j['harga_per_kg']),
        total: _n(j['total']),
        catatan: j['catatan'],
        createdAt: _toDate(j['created_at']),
        isKemasan: j['is_kemasan'] == true || j['is_kemasan'] == 1,
        banyaknyaSak: _n(j['banyaknya_sak']),
        hargaPerSak: _n(j['harga_per_sak']),
      );
}

class Ringkasan {
  final num saldoAsli;
  final num saldoKeseluruhan;
  final num totalBelumBayar;
  final num totalPinjaman;
  final num totalSaldo;
  final num totalSaldoTambahan;
  final num totalSaldoBerasStok;
  final num totalSaldoBerasNominal;
  final num totalNilaiStokBeras;

  Ringkasan({
    required this.saldoAsli,
    required this.saldoKeseluruhan,
    required this.totalBelumBayar,
    required this.totalPinjaman,
    required this.totalSaldo,
    required this.totalSaldoTambahan,
    required this.totalSaldoBerasStok,
    required this.totalSaldoBerasNominal,
    required this.totalNilaiStokBeras,
  });

  factory Ringkasan.fromJson(Map<String, dynamic> j) => Ringkasan(
        saldoAsli: _n(j['saldo_asli']),
        saldoKeseluruhan: _n(j['saldo_keseluruhan']),
        totalBelumBayar: _n(j['total_belum_bayar']),
        totalPinjaman: _n(j['total_pinjaman']),
        totalSaldo: _n(j['total_saldo']),
        totalSaldoTambahan: _n(j['total_saldo_tambahan']),
        totalSaldoBerasStok: _n(j['total_saldo_beras_stok']),
        totalSaldoBerasNominal: _n(j['total_saldo_beras_nominal']),
        totalNilaiStokBeras: _n(j['total_nilai_stok_beras']),
      );
}
