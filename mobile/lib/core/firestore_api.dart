import 'dart:convert';
import 'package:http/http.dart' as http;
import 'models.dart';

const String kFirestoreProjectId = 'list-tesnet';
const String kFirestoreApiKey = 'AIzaSyA6PyEJO87eBadirv_mXfTuqMS8Xrl3eLw';
const String kFirestoreBaseUrl =
    'https://firestore.googleapis.com/v1/projects/$kFirestoreProjectId/databases/(default)/documents';

dynamic fromFirestoreValue(Map<String, dynamic> val) {
  if (val.containsKey('stringValue')) return val['stringValue'];
  if (val.containsKey('integerValue')) return int.tryParse(val['integerValue'] ?? '0') ?? 0;
  if (val.containsKey('doubleValue')) return (val['doubleValue'] as num).toDouble();
  if (val.containsKey('booleanValue')) return val['booleanValue'] as bool;
  if (val.containsKey('nullValue')) return null;
  if (val.containsKey('arrayValue')) {
    final list = val['arrayValue']?['values'] as List? ?? [];
    return list.map((e) => fromFirestoreValue(e as Map<String, dynamic>)).toList();
  }
  if (val.containsKey('mapValue')) {
    final fields = val['mapValue']?['fields'] as Map<String, dynamic>? ?? {};
    return fields.map((k, v) => MapEntry(k, fromFirestoreValue(v as Map<String, dynamic>)));
  }
  return null;
}

Map<String, dynamic> toFirestoreValue(dynamic val) {
  if (val == null) return {'nullValue': null};
  if (val is bool) return {'booleanValue': val};
  if (val is int) return {'integerValue': '$val'};
  if (val is double) return {'doubleValue': val};
  if (val is num) return {'integerValue': '${val.toInt()}'};
  if (val is String) return {'stringValue': val};
  if (val is List) {
    return {'arrayValue': {'values': val.map(toFirestoreValue).toList()}};
  }
  if (val is Map) {
    return {'mapValue': {'fields': val.map((k, v) => MapEntry('$k', toFirestoreValue(v)))}};
  }
  return {'stringValue': '$val'};
}

Map<String, dynamic> docToJson(Map<String, dynamic> doc) {
  final name = doc['name'] as String? ?? '';
  final idStr = name.split('/').last;
  final fields = doc['fields'] as Map<String, dynamic>? ?? {};
  final res = <String, dynamic>{
    'id': int.tryParse(idStr) ?? idStr,
    'created_at': doc['createTime'] ?? DateTime.now().toIso8601String(),
    'updated_at': doc['updateTime'] ?? DateTime.now().toIso8601String(),
  };
  fields.forEach((k, v) {
    res[k] = fromFirestoreValue(v as Map<String, dynamic>);
  });
  return res;
}

class FirestoreApi {
  static final _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  static Uri _collUrl(String coll) =>
      Uri.parse('$kFirestoreBaseUrl/$coll?key=$kFirestoreApiKey&pageSize=1000');

  static Uri _docUrl(String coll, String docId) =>
      Uri.parse('$kFirestoreBaseUrl/$coll/$docId?key=$kFirestoreApiKey');

  static Future<List<Map<String, dynamic>>> getCollection(String coll) async {
    final resp = await http.get(_collUrl(coll), headers: _headers);
    if (resp.statusCode >= 400) {
      throw Exception('Gagal membaca Firestore ($coll): ${resp.body}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final docs = data['documents'] as List? ?? [];
    return docs.map((d) => docToJson(d as Map<String, dynamic>)).toList();
  }

  static Future<Map<String, dynamic>?> getDocument(String coll, String docId) async {
    final resp = await http.get(_docUrl(coll, docId), headers: _headers);
    if (resp.statusCode == 404) return null;
    if (resp.statusCode >= 400) {
      throw Exception('Gagal membaca Firestore ($coll/$docId): ${resp.body}');
    }
    return docToJson(jsonDecode(resp.body) as Map<String, dynamic>);
  }

  static Future<void> saveDocument(String coll, String docId, Map<String, dynamic> data) async {
    final fields = data.map((k, v) => MapEntry(k, toFirestoreValue(v)));
    final body = jsonEncode({'fields': fields});
    final resp = await http.patch(_docUrl(coll, docId), headers: _headers, body: body);
    if (resp.statusCode >= 400) {
      throw Exception('Gagal menyimpan ke Firestore ($coll/$docId): ${resp.body}');
    }
  }

  static Future<void> deleteDocument(String coll, String docId) async {
    final resp = await http.delete(_docUrl(coll, docId), headers: _headers);
    if (resp.statusCode >= 400 && resp.statusCode != 404) {
      throw Exception('Gagal menghapus dari Firestore ($coll/$docId): ${resp.body}');
    }
  }

  // --- RINGKASAN & KODE UNIK ---
  static Future<Ringkasan> ringkasan() async {
    final results = await Future.wait([
      getCollection('saldo'),
      getCollection('saldo_tambahan'),
      getCollection('saldo_beras'),
      getCollection('pinjaman'),
      getCollection('beras_belum_bayar'),
      getCollection('jenis_beras'),
    ]);

    final saldos = results[0];
    final saldoTambahans = results[1];
    final saldoBerasList = results[2];
    final pinjamans = results[3];
    final berasBelumBayars = results[4];
    final jenisBerasList = results[5];

    final totalSaldoKas = saldos.fold<int>(0, (a, b) => a + ((b['nominal'] as num?)?.toInt() ?? 0));
    final totalSaldoTambahan = saldoTambahans
        .where((e) => e['status'] == 'aktif' || e['status'] == null)
        .fold<int>(0, (a, b) => a + ((b['nominal'] as num?)?.toInt() ?? 0));

    final totalBelumBayar = berasBelumBayars
        .where((e) => e['dibayar_at'] == null)
        .fold<int>(0, (a, b) => a + ((b['total'] as num?)?.toInt() ?? 0));

    final totalPinjaman = pinjamans
        .where((e) => e['status'] == 'aktif' || e['status'] == 'lama' || e['status'] == null)
        .fold<int>(0, (a, b) => a + ((b['jumlah'] as num?)?.toInt() ?? 0));

    final nilaiStokBeras = jenisBerasList.fold<int>(0, (a, b) {
      final isKemasan = b['is_kemasan'] == true || b['is_kemasan'] == 1;
      final hKemasan = (b['harga_kemasan'] as num?)?.toInt() ?? 0;
      final sKemasan = (b['stok_kemasan'] as num?)?.toDouble() ?? 0.0;
      if (isKemasan && hKemasan > 0 && sKemasan > 0) {
        return a + (sKemasan * hKemasan).round();
      }
      final s = (b['stok'] as num?)?.toDouble() ?? 0.0;
      final h = (b['harga'] as num?)?.toInt() ?? 0;
      return a + (s * h).round();
    });

    final totalSaldoBerasStok = saldoBerasList.fold<double>(
        0.0, (a, b) => a + ((b['berat'] as num?)?.toDouble() ?? 0.0));
    final totalSaldoBerasNominal = saldoBerasList.fold<int>(
        0, (a, b) => a + ((b['total'] as num?)?.toInt() ?? 0));

    // Rumus Saldo Asli:
    // (Total Pinjaman + Total Saldo + Total Stok Beras) - (Total Beras Belum Terbayar + Total Saldo Beras + Total Saldo Tambahan)
    final saldoAsli = (totalPinjaman + totalSaldoKas + nilaiStokBeras) -
        (totalBelumBayar + totalSaldoBerasNominal + totalSaldoTambahan);

    // Rumus Saldo Keseluruhan:
    // (Total Pinjaman + Total Saldo Beras + Total Saldo Tambahan + Total Saldo) - (Total Beras Belum Terbayar)
    final saldoKeseluruhan = (totalPinjaman + totalSaldoBerasNominal + totalSaldoTambahan + totalSaldoKas) -
        totalBelumBayar;

    return Ringkasan(
      saldoAsli: saldoAsli,
      saldoKeseluruhan: saldoKeseluruhan,
      totalBelumBayar: totalBelumBayar,
      totalPinjaman: totalPinjaman,
      totalSaldo: totalSaldoKas,
      totalSaldoTambahan: totalSaldoTambahan,
      totalSaldoBerasStok: totalSaldoBerasStok,
      totalSaldoBerasNominal: totalSaldoBerasNominal,
      totalNilaiStokBeras: nilaiStokBeras,
    );
  }

  static Future<num> saldoAsli(String kode) async {
    final app = await getDocument('pengaturan', 'app');
    final pass = app?['kode_unik_plain'] ?? '1234';
    if (kode != pass) {
      throw Exception('Kode unik salah');
    }
    final r = await ringkasan();
    return r.saldoAsli;
  }

  static Future<String> ambilKodeUnik() async {
    final app = await getDocument('pengaturan', 'app');
    return app?['kode_unik_plain'] ?? '1234';
  }

  static Future<void> ubahKodeUnik(String lama, String baru) async {
    final cur = await ambilKodeUnik();
    if (lama != cur) throw Exception('Kode unik lama salah');
    await saveDocument('pengaturan', 'app', {
      'kode_unik_plain': baru,
      'kode_unik': baru,
    });
  }

  // --- MASTER BERAS ---
  static Future<List<JenisBeras>> jenisBeras() async {
    final list = await getCollection('jenis_beras');
    list.sort((a, b) => (a['nama'] ?? '').compareTo(b['nama'] ?? ''));
    return list.map((e) => JenisBeras.fromJson(e)).toList();
  }

  static Future<void> simpanJenisBeras(Map<String, dynamic> data, {int? id}) async {
    final docId = id != null ? '$id' : '${DateTime.now().millisecondsSinceEpoch}';
    await saveDocument('jenis_beras', docId, data);
  }

  static Future<void> hapusJenisBeras(int id) async {
    await deleteDocument('jenis_beras', '$id');
  }

  // --- BERAS BELUM BAYAR & HISTORY ---
  static Future<List<BerasBelumBayar>> berasBelumBayar({String q = ''}) async {
    final results = await Future.wait([
      getCollection('beras_belum_bayar'),
      getCollection('jenis_beras'),
      getCollection('pinjaman'),
    ]);
    final berasDocs = results[0];
    final jenisDocs = {for (var j in results[1]) '${j['id']}': j};
    final pinjamanDocs = {for (var p in results[2]) '${p['id']}': p};

    final filtered = berasDocs.where((e) {
      if (e['dibayar_at'] != null) return false;
      if (q.isNotEmpty && !(e['pemilik'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));

    return filtered.map((e) {
      final jId = '${e['jenis_beras_id']}';
      final jb = jenisDocs[jId];
      if (jb != null) e['jenis_beras'] = jb['nama'] ?? '-';

      final pIds = (e['pinjaman_ids'] as List? ?? []).map((x) => '$x').toList();
      final pList = pIds.map((pid) => pinjamanDocs[pid]).whereType<Map<String, dynamic>>().toList();
      e['pinjaman'] = pList;

      return BerasBelumBayar.fromJson(e);
    }).toList();
  }

  static Future<List<BerasBelumBayar>> history({String q = ''}) async {
    final results = await Future.wait([
      getCollection('beras_belum_bayar'),
      getCollection('jenis_beras'),
      getCollection('pinjaman'),
    ]);
    final berasDocs = results[0];
    final jenisDocs = {for (var j in results[1]) '${j['id']}': j};
    final pinjamanDocs = {for (var p in results[2]) '${p['id']}': p};

    final filtered = berasDocs.where((e) {
      if (e['dibayar_at'] == null) return false;
      if (q.isNotEmpty && !(e['pemilik'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['dibayar_at'] ?? '').compareTo(a['dibayar_at'] ?? ''));

    return filtered.map((e) {
      final jId = '${e['jenis_beras_id']}';
      final jb = jenisDocs[jId];
      if (jb != null) e['jenis_beras'] = jb['nama'] ?? '-';

      final pIds = (e['pinjaman_ids'] as List? ?? []).map((x) => '$x').toList();
      final pList = pIds.map((pid) => pinjamanDocs[pid]).whereType<Map<String, dynamic>>().toList();
      e['pinjaman'] = pList;

      return BerasBelumBayar.fromJson(e);
    }).toList();
  }

  static Future<void> tambahBeras(Map<String, dynamic> data) async {
    final id = DateTime.now().millisecondsSinceEpoch;
    final berat = (data['berat'] as num).toDouble();
    final harga = (data['harga_per_kg'] as num).toInt();
    final total = (berat * harga).round();

    final item = Map<String, dynamic>.from(data);
    item['total'] = total;
    item['created_at'] = DateTime.now().toIso8601String();
    await saveDocument('beras_belum_bayar', '$id', item);

    // Sync stok jenis beras
    final jb = await getDocument('jenis_beras', '${data['jenis_beras_id']}');
    if (jb != null) {
      final currentStok = (jb['stok'] as num?)?.toDouble() ?? 0.0;
      jb['stok'] = currentStok + berat;
      await saveDocument('jenis_beras', '${jb['id']}', jb);
    }
  }

  static Future<void> editBerasDetail(int id, Map<String, dynamic> data) async {
    final oldDoc = await getDocument('beras_belum_bayar', '$id');
    final oldBerat = (oldDoc?['berat'] as num?)?.toDouble() ?? 0.0;
    final oldJenisId = '${oldDoc?['jenis_beras_id']}';

    final newBerat = (data['berat'] as num).toDouble();
    final newHarga = (data['harga_per_kg'] as num).toInt();
    final newJenisId = '${data['jenis_beras_id']}';

    // Revert old stock & add new stock
    if (oldJenisId == newJenisId) {
      final jb = await getDocument('jenis_beras', newJenisId);
      if (jb != null) {
        final curStok = (jb['stok'] as num?)?.toDouble() ?? 0.0;
        jb['stok'] = curStok - oldBerat + newBerat;
        await saveDocument('jenis_beras', newJenisId, jb);
      }
    } else {
      final oldJb = await getDocument('jenis_beras', oldJenisId);
      if (oldJb != null) {
        final cur = (oldJb['stok'] as num?)?.toDouble() ?? 0.0;
        oldJb['stok'] = cur - oldBerat;
        await saveDocument('jenis_beras', oldJenisId, oldJb);
      }
      final newJb = await getDocument('jenis_beras', newJenisId);
      if (newJb != null) {
        final cur = (newJb['stok'] as num?)?.toDouble() ?? 0.0;
        newJb['stok'] = cur + newBerat;
        await saveDocument('jenis_beras', newJenisId, newJb);
      }
    }

    final updateData = Map<String, dynamic>.from(data);
    updateData['total'] = (newBerat * newHarga).round();
    await saveDocument('beras_belum_bayar', '$id', updateData);
  }

  static Future<void> togglePotong(int id, bool v, {List<int>? pinjamanIds}) async {
    final doc = await getDocument('beras_belum_bayar', '$id') ?? {};
    doc['potong_pinjaman'] = v;
    if (pinjamanIds != null) doc['pinjaman_ids'] = pinjamanIds;
    await saveDocument('beras_belum_bayar', '$id', doc);
  }

  static Future<void> bayarBeras(int id) async {
    final doc = await getDocument('beras_belum_bayar', '$id');
    if (doc == null) throw Exception('Data tidak ditemukan');
    doc['dibayar_at'] = DateTime.now().toIso8601String();

    if (doc['potong_pinjaman'] == true) {
      final pIds = (doc['pinjaman_ids'] as List? ?? []).map((x) => '$x');
      for (final pid in pIds) {
        final p = await getDocument('pinjaman', pid);
        if (p != null) {
          p['status'] = 'lunas';
          await saveDocument('pinjaman', pid, p);
        }
      }
    }
    await saveDocument('beras_belum_bayar', '$id', doc);
  }

  static Future<void> hapusBeras(int id) async {
    final doc = await getDocument('beras_belum_bayar', '$id');
    if (doc != null) {
      final berat = (doc['berat'] as num?)?.toDouble() ?? 0.0;
      final jbId = '${doc['jenis_beras_id']}';
      final jb = await getDocument('jenis_beras', jbId);
      if (jb != null) {
        final cur = (jb['stok'] as num?)?.toDouble() ?? 0.0;
        jb['stok'] = (cur - berat).clamp(0.0, double.infinity);
        await saveDocument('jenis_beras', jbId, jb);
      }
    }
    await deleteDocument('beras_belum_bayar', '$id');
  }

  static Future<void> hapusBanyakBeras(List<int> ids) async {
    await Future.wait(ids.map((id) => hapusBeras(id)));
  }

  // --- PINJAMAN ---
  static Future<List<Pinjaman>> pinjaman({String q = '', String? status}) async {
    final list = await getCollection('pinjaman');
    final filtered = list.where((e) {
      if (q.isNotEmpty && !(e['nama'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      if (status != null && status != 'semua') {
        if (status == 'belum_lunas') {
          return e['status'] == 'aktif' || e['status'] == 'lama';
        }
        return e['status'] == status;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
    return filtered.map((e) => Pinjaman.fromJson(e)).toList();
  }

  static Future<void> tambahPinjaman(String nama, num jumlah, {int? id, String? status}) async {
    final docId = id != null ? '$id' : '${DateTime.now().millisecondsSinceEpoch}';
    final data = <String, dynamic>{
      'nama': nama,
      'jumlah': jumlah.toInt(),
      'status': status ?? 'aktif',
      'created_at': DateTime.now().toIso8601String(),
    };
    await saveDocument('pinjaman', docId, data);
  }

  static Future<void> ubahStatusPinjaman(int id, String status) async {
    final p = await getDocument('pinjaman', '$id') ?? {};
    p['status'] = status;
    await saveDocument('pinjaman', '$id', p);
  }

  static Future<void> hapusPinjaman(int id) async {
    await deleteDocument('pinjaman', '$id');
  }

  static Future<void> hapusBanyakPinjaman(List<int> ids) async {
    await Future.wait(ids.map((id) => hapusPinjaman(id)));
  }

  // --- SALDO KAS GUDANG ---
  static Future<List<SaldoItem>> saldo({String q = ''}) async {
    final list = await getCollection('saldo');
    final filtered = list.where((e) {
      if (q.isNotEmpty && !(e['nama'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
    return filtered.map((e) => SaldoItem.fromJson(e)).toList();
  }

  static Future<void> simpanSaldo(String nama, num nominal, {int? id}) async {
    final docId = id != null ? '$id' : '${DateTime.now().millisecondsSinceEpoch}';
    await saveDocument('saldo', docId, {
      'nama': nama,
      'nominal': nominal.toInt(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> hapusSaldo(int id) async {
    await deleteDocument('saldo', '$id');
  }

  // --- SALDO TAMBAHAN ---
  static Future<List<SaldoTambahanItem>> saldoTambahan({String q = ''}) async {
    final list = await getCollection('saldo_tambahan');
    final filtered = list.where((e) {
      if (q.isNotEmpty && !(e['keterangan'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
    return filtered.map((e) => SaldoTambahanItem.fromJson(e)).toList();
  }

  static Future<void> simpanSaldoTambahan(String keterangan, num nominal, {int? id}) async {
    final docId = id != null ? '$id' : '${DateTime.now().millisecondsSinceEpoch}';
    await saveDocument('saldo_tambahan', docId, {
      'keterangan': keterangan,
      'nominal': nominal.toInt(),
      'status': 'aktif',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<void> hapusSaldoTambahan(int id) async {
    await deleteDocument('saldo_tambahan', '$id');
  }

  // --- SALDO BERAS ---
  static Future<List<SaldoBerasItem>> saldoBeras({String q = ''}) async {
    final results = await Future.wait([
      getCollection('saldo_beras'),
      getCollection('jenis_beras'),
    ]);
    final list = results[0];
    final jenisMap = {for (var j in results[1]) '${j['id']}': j};

    final filtered = list.where((e) {
      if (q.isNotEmpty && !(e['pemilik'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
    return filtered.map((e) {
      final jb = jenisMap['${e['jenis_beras_id']}'];
      if (jb != null) e['jenis_beras'] = jb['nama'] ?? '-';
      return SaldoBerasItem.fromJson(e);
    }).toList();
  }

  static Future<void> simpanSaldoBeras(Map<String, dynamic> data, {int? id}) async {
    final docId = id != null ? '$id' : '${DateTime.now().millisecondsSinceEpoch}';
    final berat = (data['berat'] as num).toDouble();
    final harga = (data['harga_satuan'] as num).toInt();
    final item = Map<String, dynamic>.from(data);
    item['total'] = (berat * harga).round();
    item['created_at'] = DateTime.now().toIso8601String();
    await saveDocument('saldo_beras', docId, item);
  }

  static Future<void> hapusSaldoBeras(int id) async {
    await deleteDocument('saldo_beras', '$id');
  }

  // --- KASIR ---
  static Future<List<TransaksiKasirItem>> kasir({String q = '', String? tipe}) async {
    final results = await Future.wait([
      getCollection('transaksi_kasir'),
      getCollection('jenis_beras'),
    ]);
    final list = results[0];
    final jenisMap = {for (var j in results[1]) '${j['id']}': j};

    final filtered = list.where((e) {
      if (tipe != null && e['tipe'] != tipe) return false;
      if (q.isNotEmpty && !(e['nama_pihak'] ?? '').toLowerCase().contains(q.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => (b['created_at'] ?? '').compareTo(a['created_at'] ?? ''));
    return filtered.map((e) {
      final jb = jenisMap['${e['jenis_beras_id']}'];
      if (jb != null) e['jenis_beras'] = jb['nama'] ?? '-';
      return TransaksiKasirItem.fromJson(e);
    }).toList();
  }

  static Future<void> simpanKasir(Map<String, dynamic> data) async {
    final id = DateTime.now().millisecondsSinceEpoch;
    final isKemasan = data['is_kemasan'] == true || data['is_kemasan'] == 1;
    final tipe = data['tipe'] as String;

    int total = 0;
    double berat = 0.0;
    double banyaknyaSak = 0.0;

    if (isKemasan) {
      banyaknyaSak = ((data['banyaknya_sak'] ?? data['berat']) as num).toDouble();
      final hSak = ((data['harga_per_sak'] ?? data['harga_per_kg']) as num).toInt();
      total = (banyaknyaSak * hSak).round();
      final bK = ((data['berat_kemasan'] ?? 0) as num).toDouble();
      berat = bK > 0 ? (banyaknyaSak * bK) : banyaknyaSak;
    } else {
      berat = (data['berat'] as num).toDouble();
      final harga = (data['harga_per_kg'] as num).toInt();
      total = (berat * harga).round();
    }

    final item = Map<String, dynamic>.from(data);
    item['total'] = total;
    item['berat'] = berat;
    if (isKemasan) {
      item['banyaknya_sak'] = banyaknyaSak;
    }
    item['created_at'] = DateTime.now().toIso8601String();
    await saveDocument('transaksi_kasir', '$id', item);

    // Sync stok beras (jika beras kemasan, potong/tambah stok_kemasan per sak)
    final jbId = '${data['jenis_beras_id']}';
    final jb = await getDocument('jenis_beras', jbId);
    if (jb != null) {
      if (isKemasan || jb['is_kemasan'] == true) {
        final curSak = (jb['stok_kemasan'] as num?)?.toDouble() ?? 0.0;
        final newSak = (tipe == 'beli' ? curSak + banyaknyaSak : curSak - banyaknyaSak).clamp(0.0, double.infinity);
        jb['stok_kemasan'] = newSak;
        final bKemasan = (jb['berat_kemasan'] as num?)?.toDouble() ?? 0.0;
        jb['stok'] = bKemasan > 0 ? (newSak * bKemasan) : newSak;
      } else {
        final curStok = (jb['stok'] as num?)?.toDouble() ?? 0.0;
        jb['stok'] = (tipe == 'beli' ? curStok + berat : curStok - berat).clamp(0.0, double.infinity);
      }
      await saveDocument('jenis_beras', jbId, jb);
    }

    // Sync saldo kas
    final saldos = await getCollection('saldo');
    if (saldos.isNotEmpty) {
      final utama = saldos[0];
      final curNominal = (utama['nominal'] as num?)?.toInt() ?? 0;
      utama['nominal'] = tipe == 'beli'
          ? (curNominal - total).clamp(0, 999999999999)
          : curNominal + total;
      await saveDocument('saldo', '${utama['id']}', utama);
    }
  }

  static Future<void> hapusKasir(int id) async {
    final trx = await getDocument('transaksi_kasir', '$id');
    if (trx != null) {
      final isKemasan = trx['is_kemasan'] == true || trx['is_kemasan'] == 1;
      final berat = (trx['berat'] as num?)?.toDouble() ?? 0.0;
      final banyaknyaSak = (trx['banyaknya_sak'] as num?)?.toDouble() ?? 0.0;
      final total = (trx['total'] as num?)?.toInt() ?? 0;
      final tipe = trx['tipe'] as String?;
      final jbId = '${trx['jenis_beras_id']}';

      // Revert stock (kemasan vs kiloan)
      final jb = await getDocument('jenis_beras', jbId);
      if (jb != null) {
        if (isKemasan || jb['is_kemasan'] == true) {
          final curSak = (jb['stok_kemasan'] as num?)?.toDouble() ?? 0.0;
          final newSak = (tipe == 'beli' ? curSak - banyaknyaSak : curSak + banyaknyaSak).clamp(0.0, double.infinity);
          jb['stok_kemasan'] = newSak;
          final bKemasan = (jb['berat_kemasan'] as num?)?.toDouble() ?? 0.0;
          jb['stok'] = bKemasan > 0 ? (newSak * bKemasan) : newSak;
        } else {
          final curStok = (jb['stok'] as num?)?.toDouble() ?? 0.0;
          jb['stok'] = (tipe == 'beli' ? curStok - berat : curStok + berat).clamp(0.0, double.infinity);
        }
        await saveDocument('jenis_beras', jbId, jb);
      }

      // Revert saldo
      final saldos = await getCollection('saldo');
      if (saldos.isNotEmpty) {
        final utama = saldos[0];
        final curNominal = (utama['nominal'] as num?)?.toInt() ?? 0;
        utama['nominal'] = tipe == 'beli' ? curNominal + total : curNominal - total;
        await saveDocument('saldo', '${utama['id']}', utama);
      }
    }
    await deleteDocument('transaksi_kasir', '$id');
  }
}
