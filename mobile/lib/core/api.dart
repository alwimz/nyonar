import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'firestore_api.dart';
import 'models.dart';

/// Menggunakan Google Cloud Firestore secara langsung (Serverless Firebase)
const bool kUseFirebase = true;

const String _envUrl = String.fromEnvironment('API_URL');
final String kBaseUrl = _envUrl.isNotEmpty
    ? _envUrl
    : (kIsWeb || defaultTargetPlatform == TargetPlatform.macOS)
        ? 'http://127.0.0.1:8000/api'
        : 'http://10.0.2.2:8000/api';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class Api {
  static final _h = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  static Uri _u(String p, [Map<String, String>? q]) =>
      Uri.parse('$kBaseUrl$p').replace(queryParameters: q);

  static dynamic _parse(http.Response r) {
    final body = r.body.isEmpty ? null : jsonDecode(r.body);
    if (r.statusCode >= 400) {
      throw ApiException(
          (body is Map ? body['message'] : null) ?? 'Terjadi kesalahan (${r.statusCode})');
    }
    return body;
  }

  static Future<http.Response> _safeReq(Future<http.Response> Function() fn) async {
    try {
      return await fn();
    } catch (e) {
      throw ApiException(
          'Gagal terhubung ke backend di $kBaseUrl. Pastikan internet Anda aktif.');
    }
  }

  static Future<T> _safeFirebase<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } catch (e) {
      throw ApiException('Gagal terhubung ke Cloud Firebase. Periksa koneksi internet Anda: $e');
    }
  }

  // Ringkasan & Keamanan
  static Future<Ringkasan> ringkasan() async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.ringkasan());
    }
    return Ringkasan.fromJson(
        _parse(await _safeReq(() => http.get(_u('/ringkasan'), headers: _h))));
  }

  static Future<num> saldoAsli(String kode) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.saldoAsli(kode));
    }
    final r = _parse(await _safeReq(() => http.post(_u('/saldo-asli'),
        headers: _h, body: jsonEncode({'kode_unik': kode}))));
    return r['saldo_asli'] as num;
  }

  static Future<String> ambilKodeUnik() async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.ambilKodeUnik());
    }
    final r = _parse(
        await _safeReq(() => http.get(_u('/kode-unik'), headers: _h)));
    return r['kode_saat_ini'] as String;
  }

  static Future<void> ubahKodeUnik(String lama, String baru) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.ubahKodeUnik(lama, baru));
    }
    return _parse(await _safeReq(() => http.post(_u('/ubah-kode-unik'),
        headers: _h,
        body: jsonEncode({'kode_lama': lama, 'kode_baru': baru}))));
  }

  // Saldo Kas Gudang
  static Future<List<SaldoItem>> saldo({String q = ''}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.saldo(q: q));
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/saldo', {'q': q}), headers: _h))) as List)
        .map((e) => SaldoItem.fromJson(e))
        .toList();
  }

  static Future<void> simpanSaldo(String nama, num nominal, {int? id}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.simpanSaldo(nama, nominal, id: id));
    }
    return _parse(id == null
        ? await _safeReq(() => http.post(_u('/saldo'),
            headers: _h, body: jsonEncode({'nama': nama, 'nominal': nominal})))
        : await _safeReq(() => http.put(_u('/saldo/$id'),
            headers: _h, body: jsonEncode({'nama': nama, 'nominal': nominal}))));
  }

  static Future<void> hapusSaldo(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusSaldo(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/saldo/$id'), headers: _h)));
  }

  // Saldo Tambahan
  static Future<List<SaldoTambahanItem>> saldoTambahan({String q = ''}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.saldoTambahan(q: q));
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/saldo-tambahan', {'q': q}), headers: _h))) as List)
        .map((e) => SaldoTambahanItem.fromJson(e))
        .toList();
  }

  static Future<void> simpanSaldoTambahan(String keterangan, num nominal,
      {int? id}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.simpanSaldoTambahan(keterangan, nominal, id: id));
    }
    return _parse(id == null
        ? await _safeReq(() => http.post(_u('/saldo-tambahan'),
            headers: _h,
            body: jsonEncode({'keterangan': keterangan, 'nominal': nominal})))
        : await _safeReq(() => http.put(_u('/saldo-tambahan/$id'),
            headers: _h,
            body: jsonEncode({'keterangan': keterangan, 'nominal': nominal}))));
  }

  static Future<void> hapusSaldoTambahan(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusSaldoTambahan(id));
    }
    return _parse(await _safeReq(
        () => http.delete(_u('/saldo-tambahan/$id'), headers: _h)));
  }

  // Kasir (Jual & Beli Beras Terhubung Otomatis)
  static Future<List<TransaksiKasirItem>> kasir(
      {String q = '', String? tipe}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.kasir(q: q, tipe: tipe));
    }
    return (_parse(await _safeReq(() => http.get(
            _u('/kasir', {
              'q': q,
              if (tipe != null) 'tipe': tipe,
            }),
            headers: _h))) as List)
        .map((e) => TransaksiKasirItem.fromJson(e))
        .toList();
  }

  static Future<void> simpanKasir(Map<String, dynamic> data) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.simpanKasir(data));
    }
    return _parse(await _safeReq(() =>
        http.post(_u('/kasir'), headers: _h, body: jsonEncode(data))));
  }

  static Future<void> hapusKasir(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusKasir(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/kasir/$id'), headers: _h)));
  }

  // Saldo Beras (Beras Gudang) - TANPA status
  static Future<List<SaldoBerasItem>> saldoBeras({String q = ''}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.saldoBeras(q: q));
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/saldo-beras', {'q': q}), headers: _h))) as List)
        .map((e) => SaldoBerasItem.fromJson(e))
        .toList();
  }

  static Future<void> simpanSaldoBeras(Map<String, dynamic> data,
      {int? id}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.simpanSaldoBeras(data, id: id));
    }
    return _parse(id == null
        ? await _safeReq(() => http.post(_u('/saldo-beras'),
            headers: _h, body: jsonEncode(data)))
        : await _safeReq(() => http.put(_u('/saldo-beras/$id'),
            headers: _h, body: jsonEncode(data))));
  }

  static Future<void> hapusSaldoBeras(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusSaldoBeras(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/saldo-beras/$id'), headers: _h)));
  }

  // Master Jenis Beras
  static Future<List<JenisBeras>> jenisBeras() async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.jenisBeras());
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/jenis-beras'), headers: _h))) as List)
        .map((e) => JenisBeras.fromJson(e))
        .toList();
  }

  static Future<void> simpanJenisBeras(Map<String, dynamic> data,
      {int? id}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.simpanJenisBeras(data, id: id));
    }
    return _parse(id == null
        ? await _safeReq(() => http.post(_u('/jenis-beras'),
            headers: _h, body: jsonEncode(data)))
        : await _safeReq(() => http.put(_u('/jenis-beras/$id'),
            headers: _h, body: jsonEncode(data))));
  }

  static Future<void> hapusJenisBeras(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusJenisBeras(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/jenis-beras/$id'), headers: _h)));
  }

  // Pinjaman
  static Future<List<Pinjaman>> pinjaman(
      {String q = '', String? status}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.pinjaman(q: q, status: status));
    }
    return (_parse(await _safeReq(() => http.get(
            _u('/pinjaman', {
              'q': q,
              if (status != null) 'status': status,
            }),
            headers: _h))) as List)
        .map((e) => Pinjaman.fromJson(e))
        .toList();
  }

  static Future<void> tambahPinjaman(String nama, num jumlah,
      {int? id, String? status}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.tambahPinjaman(nama, jumlah, id: id, status: status));
    }
    return _parse(id == null
        ? await _safeReq(() => http.post(_u('/pinjaman'),
            headers: _h,
            body: jsonEncode({
              'nama': nama,
              'jumlah': jumlah,
              if (status != null) 'status': status,
            })))
        : await _safeReq(() => http.put(_u('/pinjaman/$id'),
            headers: _h,
            body: jsonEncode({
              'nama': nama,
              'jumlah': jumlah,
              if (status != null) 'status': status,
            }))));
  }

  static Future<void> ubahStatusPinjaman(int id, String status) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.ubahStatusPinjaman(id, status));
    }
    return _parse(await _safeReq(() => http.put(_u('/pinjaman/$id'),
        headers: _h, body: jsonEncode({'status': status}))));
  }

  static Future<void> hapusPinjaman(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusPinjaman(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/pinjaman/$id'), headers: _h)));
  }

  static Future<void> hapusBanyakPinjaman(List<int> ids) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusBanyakPinjaman(ids));
    }
    for (final id in ids) {
      await hapusPinjaman(id);
    }
  }

  // Beras Belum Bayar
  static Future<List<BerasBelumBayar>> berasBelumBayar({String q = ''}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.berasBelumBayar(q: q));
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/beras', {'q': q}), headers: _h))) as List)
        .map((e) => BerasBelumBayar.fromJson(e))
        .toList();
  }

  static Future<List<BerasBelumBayar>> history({String q = ''}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.history(q: q));
    }
    return (_parse(await _safeReq(
            () => http.get(_u('/history', {'q': q}), headers: _h))) as List)
        .map((e) => BerasBelumBayar.fromJson(e))
        .toList();
  }

  static Future<void> tambahBeras(Map<String, dynamic> data) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.tambahBeras(data));
    }
    return _parse(await _safeReq(
        () => http.post(_u('/beras'), headers: _h, body: jsonEncode(data))));
  }

  static Future<void> editBerasDetail(int id, Map<String, dynamic> data) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.editBerasDetail(id, data));
    }
    return _parse(await _safeReq(
        () => http.put(_u('/beras/$id'), headers: _h, body: jsonEncode(data))));
  }

  static Future<void> togglePotong(int id, bool v,
      {List<int>? pinjamanIds}) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.togglePotong(id, v, pinjamanIds: pinjamanIds));
    }
    return _parse(await _safeReq(() => http.patch(_u('/beras/$id'),
        headers: _h,
        body: jsonEncode({
          'potong_pinjaman': v,
          if (pinjamanIds != null) 'pinjaman_ids': pinjamanIds,
        }))));
  }

  static Future<void> bayarBeras(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.bayarBeras(id));
    }
    return _parse(
        await _safeReq(() => http.post(_u('/beras/$id/bayar'), headers: _h)));
  }

  static Future<void> hapusBeras(int id) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusBeras(id));
    }
    return _parse(
        await _safeReq(() => http.delete(_u('/beras/$id'), headers: _h)));
  }

  static Future<void> hapusBanyakBeras(List<int> ids) async {
    if (kUseFirebase) {
      return _safeFirebase(() => FirestoreApi.hapusBanyakBeras(ids));
    }
    for (final id in ids) {
      await hapusBeras(id);
    }
  }
}
