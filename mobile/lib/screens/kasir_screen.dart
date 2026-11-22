import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Menu Kasir: Catat Jual / Beli Beras yang otomatis mengubah
/// stok master beras dan saldo kas gudang.
class KasirScreen extends StatefulWidget {
  const KasirScreen({super.key});
  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  List<TransaksiKasirItem> _items = [];
  List<JenisBeras> _jenis = [];
  bool _loading = true;
  String? _error;
  String _q = '';
  String _filter = 'semua'; // 'semua' | 'jual' | 'beli'

  num get _totalPenjualan => _items
      .where((e) => e.isJual)
      .fold<num>(0, (a, e) => a + e.total);

  num get _totalPembelian => _items
      .where((e) => !e.isJual)
      .fold<num>(0, (a, e) => a + e.total);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        Api.kasir(q: _q, tipe: _filter == 'semua' ? null : _filter),
        Api.jenisBeras(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = r[0] as List<TransaksiKasirItem>;
        _jenis = r[1] as List<JenisBeras>;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _form() async {
    String tipe = 'jual'; // default jual ke orang
    int? jenisId = _jenis.isNotEmpty ? _jenis.first.id : null;
    final initialJb = _jenis.isNotEmpty ? _jenis.first : null;
    final harga = TextEditingController(
        text: initialJb != null
            ? (initialJb.isKemasan
                ? '${initialJb.hargaKemasan.toInt()}'
                : '${initialJb.harga.toInt()}')
            : '');
    final nama = TextEditingController();
    final berat = TextEditingController();
    final catatan = TextEditingController();
    final form = GlobalKey<FormState>();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(builder: (c, setSheet) {
        JenisBeras? selectedJb;
        if (jenisId != null) {
          try {
            selectedJb = _jenis.firstWhere((e) => e.id == jenisId);
          } catch (_) {}
        }
        final isKemasan = selectedJb?.isKemasan ?? false;

        num subtotal = (num.tryParse(harga.text) ?? 0) *
            (num.tryParse(berat.text.replaceAll(',', '.')) ?? 0);

        final bottomInset = MediaQuery.of(c).viewInsets.bottom;
        final systemBottom = MediaQuery.of(c).padding.bottom;
        final effectiveBottom =
            bottomInset > 0 ? bottomInset + 16 : (systemBottom > 0 ? systemBottom + 24 : 32.0);

        return ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.9),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 14, 20, effectiveBottom),
            child: Form(
              key: form,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 18),
                const Text('Transaksi Kasir Beras',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: 'jual',
                      label: Text('Jual (Uang Masuk)'),
                      icon: Icon(Icons.arrow_downward_rounded,
                          color: AppColors.primary, size: 18),
                    ),
                    ButtonSegment(
                      value: 'beli',
                      label: Text('Beli (Uang Keluar)'),
                      icon: Icon(Icons.arrow_upward_rounded,
                          color: Color(0xFFE8912D), size: 18),
                    ),
                  ],
                  selected: {tipe},
                  onSelectionChanged: (s) => setSheet(() => tipe = s.first),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: jenisId,
                  borderRadius: BorderRadius.circular(16),
                  decoration: const InputDecoration(
                      labelText: 'Pilih Jenis Beras',
                      prefixIcon: Icon(Icons.grass_rounded)),
                  items: _jenis.map((j) {
                    final label = j.isKemasan
                        ? '${j.nama} (Kemasan ${angka(j.beratKemasan)} kg • Stok: ${angka(j.stokKemasan)} Pcs)'
                        : '${j.nama} (Stok: ${angka(j.stok)} kg)';
                    return DropdownMenuItem(
                      value: j.id,
                      child: Text(label),
                    );
                  }).toList(),
                  onChanged: (v) {
                    setSheet(() {
                      jenisId = v;
                      final j = _jenis.firstWhere((e) => e.id == v);
                      if (j.isKemasan) {
                        if (j.hargaKemasan > 0) {
                          harga.text = '${j.hargaKemasan.toInt()}';
                        }
                      } else {
                        if (j.harga > 0) {
                          harga.text = '${j.harga.toInt()}';
                        }
                      }
                    });
                  },
                  validator: (v) => v == null ? 'Pilih jenis beras' : null,
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: harga,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: isKemasan ? 'Harga per Pcs' : 'Harga per Kg',
                        prefixText: 'Rp ',
                      ),
                      onChanged: (_) => setSheet(() {}),
                      validator: (v) => (int.tryParse(v!) ?? 0) <= 0
                          ? 'Harga tidak valid'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: berat,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration: InputDecoration(
                        labelText: isKemasan ? 'Banyaknya (Pcs)' : 'Banyaknya (kg)',
                        suffixText: isKemasan ? 'Pcs' : 'kg',
                      ),
                      onChanged: (_) => setSheet(() {}),
                      validator: (v) {
                        final n = num.tryParse(v!.replaceAll(',', '.'));
                        if (n == null || n <= 0) return 'Wajib diisi';
                        // Validasi stok jika penjualan (uang masuk)
                        if (tipe == 'jual' && selectedJb != null) {
                          final maxStok = isKemasan ? selectedJb.stokKemasan : selectedJb.stok;
                          final unit = isKemasan ? 'Pcs' : 'kg';
                          if (n > maxStok) {
                            return 'Stok kurang! (Maks: ${angka(maxStok)} $unit)';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                ]),
                if (isKemasan && selectedJb != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '1 Pcs = ${angka(selectedJb.beratKemasan)} kg • Total ${angka((num.tryParse(berat.text.replaceAll(',', '.')) ?? 0) * selectedJb.beratKemasan)} kg',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0369A1),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: nama,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tipe == 'jual'
                        ? 'Nama Pembeli'
                        : 'Nama Penjual / Petani',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: catatan,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (tipe == 'jual'
                            ? AppColors.primary
                            : const Color(0xFFE8912D))
                        .withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tipe == 'jual'
                                ? 'Pemasukan Kas'
                                : 'Pengeluaran Kas',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.muted),
                          ),
                          const SizedBox(height: 2),
                          Text(rupiah(subtotal),
                              style: TextStyle(
                                  color: tipe == 'jual'
                                      ? AppColors.primary
                                      : const Color(0xFFE8912D),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18)),
                        ]),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        tipe == 'jual' ? 'Stok Berkurang' : 'Stok Bertambah',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: tipe == 'jual'
                        ? AppColors.primary
                        : const Color(0xFFE8912D),
                  ),
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    try {
                      final inputVal = num.parse(berat.text.replaceAll(',', '.'));
                      final inputHarga = int.parse(harga.text);

                      await Api.simpanKasir({
                        'tipe': tipe,
                        'jenis_beras_id': jenisId,
                        'nama_pihak': nama.text.trim(),
                        'is_kemasan': isKemasan,
                        'banyaknya_sak': isKemasan ? inputVal : 0,
                        'harga_per_sak': isKemasan ? inputHarga : 0,
                        'berat_kemasan': isKemasan && selectedJb != null ? selectedJb.beratKemasan : 0,
                        'harga_per_kg': isKemasan && selectedJb != null && selectedJb.beratKemasan > 0
                            ? (inputHarga / selectedJb.beratKemasan).round()
                            : inputHarga,
                        'berat': isKemasan && selectedJb != null
                            ? (inputVal * selectedJb.beratKemasan)
                            : inputVal,
                        'catatan': catatan.text.trim().isEmpty
                            ? null
                            : catatan.text.trim(),
                      });
                      if (c.mounted) Navigator.pop(c, true);
                    } catch (e) {
                      if (c.mounted) toast(c, '$e', error: true);
                    }
                  },
                  child: Text(tipe == 'jual'
                      ? 'Simpan Penjualan'
                      : 'Simpan Pembelian'),
                ),
              ]),
            ),
          ),
        );
      }),
    );

    if (ok == true) {
      _load();
      if (mounted) {
        toast(context, 'Transaksi kasir berhasil dicatat', title: 'Berhasil');
      }
    }
  }

  Future<void> _hapus(TransaksiKasirItem trx) async {
    final ok = await konfirmasi(
      context,
      'Hapus Transaksi?',
      'Transaksi ${trx.namaPihak} sebesar ${rupiah(trx.total)} akan dibatalkan. Stok beras & saldo kas akan dikembalikan seperti semula.',
    );
    if (!ok) return;

    try {
      await Api.hapusKasir(trx.id);
      _load();
      if (mounted) {
        toast(
          context,
          'Transaksi berhasil dibatalkan & stok/saldo dipulihkan',
          title: 'Berhasil',
        );
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar('Catat Jual Beli Beras'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _form,
        icon: const Icon(Icons.point_of_sale_rounded),
        label: const Text('Transaksi Baru',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF059669), Color(0xFF10B981)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33059669),
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Penjualan (Uang Masuk)',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 11)),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(rupiah(_totalPenjualan),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ]),
                ),
                Container(width: 1, height: 40, color: Colors.white24),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Pembelian (Uang Keluar)',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 11)),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(rupiah(_totalPembelian),
                              style: const TextStyle(
                                  color: Color(0xFFFDE68A),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(
              hint: 'Cari pembeli / penjual...',
              onChanged: (v) {
                _q = v;
                _load();
              },
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'semua', label: Text('Semua')),
                ButtonSegment(value: 'jual', label: Text('Penjualan')),
                ButtonSegment(value: 'beli', label: Text('Pembelian')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) {
                setState(() => _filter = s.first);
                _load();
              },
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              EmptyState(
                  icon: Icons.cloud_off_rounded,
                  text: 'Gagal memuat: $_error')
            else if (_items.isEmpty)
              const EmptyState(
                  icon: Icons.receipt_long_rounded,
                  text: 'Belum ada catatan transaksi kasir')
            else
              for (final trx in _items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: (trx.isJual
                                        ? AppColors.primary
                                        : const Color(0xFFE8912D))
                                    .withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                trx.isJual
                                    ? Icons.arrow_downward_rounded
                                    : Icons.arrow_upward_rounded,
                                color: trx.isJual
                                    ? AppColors.primary
                                    : const Color(0xFFE8912D),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(trx.namaPihak,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15)),
                                    const SizedBox(height: 2),
                                    Text(
                                      trx.isKemasan && trx.banyaknyaSak > 0
                                          ? '${trx.jenisBeras} (Kemasan) • ${angka(trx.banyaknyaSak)} Pcs @ ${rupiah(trx.hargaPerSak)}'
                                          : '${trx.jenisBeras} • ${angka(trx.berat)} kg @ ${rupiah(trx.hargaPerKg)}',
                                      style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12),
                                    ),
                                  ]),
                            ),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded,
                                  color: AppColors.muted, size: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              onSelected: (action) {
                                if (action == 'hapus') {
                                  _hapus(trx);
                                }
                              },
                              itemBuilder: (c) => const [
                                PopupMenuItem(
                                  value: 'hapus',
                                  child: Row(children: [
                                    Icon(Icons.delete_outline_rounded,
                                        color: AppColors.danger, size: 18),
                                    SizedBox(width: 10),
                                    Text('Hapus Transaksi'),
                                  ]),
                                ),
                              ],
                            ),
                          ]),
                          const Divider(height: 20, color: AppColors.border),
                          Row(children: [
                            StatusChip(
                              trx.isJual ? 'Jual (Uang Masuk)' : 'Beli (Uang Keluar)',
                              color: trx.isJual
                                  ? AppColors.primary
                                  : const Color(0xFFE8912D),
                            ),
                            const Spacer(),
                            Text(
                              '${trx.isJual ? "+" : "-"} ${rupiah(trx.total)}',
                              style: TextStyle(
                                  color: trx.isJual
                                      ? AppColors.primary
                                      : const Color(0xFFE8912D),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          Text(tanggal(trx.createdAt),
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 11)),
                        ]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

