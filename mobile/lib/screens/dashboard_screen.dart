import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'history_screen.dart';
import 'kasir_screen.dart';
import 'master_beras_screen.dart';
import 'pinjaman_screen.dart';
import 'saldo_beras_screen.dart';
import 'saldo_screen.dart';
import 'saldo_tambahan_screen.dart';
import 'tambah_beras_screen.dart';
import 'ubah_kode_dialog.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Ringkasan? _ring;
  List<BerasBelumBayar> _items = [];
  bool _loading = true;
  String? _error;
  String _q = '';
  Timer? _debounce;

  // Keamanan Kode Unik
  bool _unlocked = false;
  num? _saldoAsli;

  // Multi-select Centang untuk Hapus Banyak
  final Set<int> _selectedBerasIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([Api.ringkasan(), Api.berasBelumBayar(q: _q)]);
      if (!mounted) return;
      final ringkasanData = r[0] as Ringkasan;
      setState(() {
        _ring = ringkasanData;
        _items = r[1] as List<BerasBelumBayar>;
        _selectedBerasIds.removeWhere((id) => !_items.any((x) => x.id == id));
        if (_unlocked) {
          _saldoAsli = ringkasanData.saldoAsli;
        }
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

  void _cari(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _q = v;
      _load();
    });
  }

  Future<void> _toggleKodeUnik() async {
    if (_unlocked) {
      setState(() {
        _unlocked = false;
        _saldoAsli = null;
      });
      return;
    }

    final ctrl = TextEditingController();
    final kode = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (c) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Konfirmasi',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'Masukkan Kode Unik untuk melihat saldo asli.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              obscureText: true,
              textAlign: TextAlign.center,
              style: const TextStyle(letterSpacing: 4, fontSize: 18),
              decoration: const InputDecoration(hintText: 'Kode Unik'),
              onSubmitted: (v) => Navigator.pop(c, v),
            ),
          ]),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 42)),
            onPressed: () => Navigator.pop(c, ctrl.text),
            child: const Text('Buka'),
          ),
        ],
      ),
    );

    if (kode == null || kode.trim().isEmpty) return;
    try {
      final s = await Api.saldoAsli(kode.trim());
      setState(() {
        _saldoAsli = s;
        _unlocked = true;
      });
      _load();
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  void _showInfoSaldo() {
    showDialog(
      context: context,
      builder: (c) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(
                  child: Text(
                    'Detail Saldo',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _detailSaldoRow('Total Pinjaman:', _ring?.totalPinjaman ?? 0),
                _detailSaldoRow('Total Stok Beras:', _ring?.totalNilaiStokBeras ?? 0),
                _detailSaldoRow('Total Saldo:', _ring?.totalSaldo ?? 0),
                _detailSaldoRow('Total Beras Belum Terbayar:', _ring?.totalBelumBayar ?? 0),
                _detailSaldoRow('Total Saldo Beras:', _ring?.totalSaldoBerasNominal ?? 0),
                _detailSaldoRow('Total Saldo Tambahan:', _ring?.totalSaldoTambahan ?? 0),
                const SizedBox(height: 10),
                const Divider(height: 20, color: Color(0xFFE2E8F0)),
                const SizedBox(height: 6),
                const Text(
                  'Saldo Asli :',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87),
                ),
                const SizedBox(height: 3),
                const Text(
                  '(Total Pinjaman + Total Saldo + Total Stok Beras) - (Total Beras Belum Terbayar + Total Saldo Beras + Total Saldo Tambahan)',
                  style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.35),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Saldo Keseluruhan :',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.black87),
                ),
                const SizedBox(height: 3),
                const Text(
                  '(Total Pinjaman + Total Saldo Beras + Total Saldo Tambahan + Total Saldo) - (Total Beras Belum Terbayar)',
                  style: TextStyle(fontSize: 12, color: Colors.black54, height: 1.35),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => Navigator.pop(c),
                  child: const Text('Tutup', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailSaldoRow(String label, num val) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.black87)),
          Text(
            rupiah(val),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.black),
          ),
        ],
      ),
    );
  }

  Future<void> _bayar(BerasBelumBayar b) async {
    final ok = await konfirmasi(context, 'Tandai Lunas?',
        '${b.pemilik} akan dibayar ${rupiah(b.bersih)}.',
        ok: 'Bayar', color: AppColors.primary);
    if (!ok) return;
    try {
      await Api.bayarBeras(b.id);
      if (mounted) {
        toast(context, 'Pembayaran ${b.pemilik} berhasil', title: 'Berhasil');
      }
      _load();
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _hapus(BerasBelumBayar b) async {
    if (!await konfirmasi(
        context, 'Hapus Data?', 'Data beras belum terbayar ini akan dihapus?')) {
      return;
    }
    try {
      await Api.hapusBeras(b.id);
      _selectedBerasIds.remove(b.id);
      _load();
      if (mounted) {
        toast(context, 'Data berhasil dihapus dan stok diperbarui',
            title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  void _toggleSelectBeras(int id, bool? val) {
    setState(() {
      if (val == true) {
        _selectedBerasIds.add(id);
      } else {
        _selectedBerasIds.remove(id);
      }
    });
  }

  void _toggleSelectAllBeras() {
    setState(() {
      if (_selectedBerasIds.length == _items.length && _items.isNotEmpty) {
        _selectedBerasIds.clear();
      } else {
        _selectedBerasIds.clear();
        _selectedBerasIds.addAll(_items.map((e) => e.id));
      }
    });
  }

  Future<void> _hapusBanyakBeras() async {
    if (_selectedBerasIds.isEmpty) return;
    final count = _selectedBerasIds.length;
    final ok = await konfirmasi(
      context,
      'Hapus $count Beras?',
      '$count data beras yang dicentang akan dihapus permanen dan stok akan dikembalikan.',
      ok: 'Hapus Semua',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await Api.hapusBanyakBeras(_selectedBerasIds.toList());
      setState(() {
        _selectedBerasIds.clear();
      });
      _load();
      if (mounted) {
        toast(context, '$count data beras berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _toggle(BerasBelumBayar b, bool v) async {
    try {
      if (v && b.pinjaman.isEmpty) {
        final sel = await _pilihPinjaman(b);
        if (sel == null) return;
        await Api.togglePotong(b.id, true, pinjamanIds: sel);
      } else {
        await Api.togglePotong(b.id, v);
      }
      _load();
      if (mounted) {
        toast(
          context,
          v ? 'Pinjaman ${b.pemilik} diaktifkan' : 'Pinjaman ${b.pemilik} dinonaktifkan',
          title: 'Berhasil',
        );
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<List<int>?> _pilihPinjaman(BerasBelumBayar b) async {
    List<Pinjaman> list;
    try {
      list = await Api.pinjaman(status: 'aktif');
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
      return null;
    }
    if (!mounted) return null;
    final key = b.pemilik.toLowerCase().split(' ').first;
    list.sort((a, c) => (c.nama.toLowerCase().contains(key) ? 1 : 0)
        .compareTo(a.nama.toLowerCase().contains(key) ? 1 : 0));
    final sel = b.pinjaman.map((p) => p.id).toSet();
    String q = '';

    return showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(builder: (c, set) {
        final shown = list
            .where((p) => p.nama.toLowerCase().contains(q.toLowerCase()))
            .toList();
        final total = list
            .where((p) => sel.contains(p.id))
            .fold<num>(0, (a, p) => a + p.jumlah);
        final bottomInset = MediaQuery.of(c).viewInsets.bottom;
        final systemBottom = MediaQuery.of(c).padding.bottom;
        final effectiveBottom =
            bottomInset > 0 ? bottomInset + 16 : (systemBottom > 0 ? systemBottom + 24 : 32.0);

        return SizedBox(
          height: MediaQuery.of(c).size.height * .85,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, effectiveBottom),
            child: Column(children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 16),
              Text('Tandai Pinjaman • ${b.pemilik}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text(
                  'Pilih pinjaman milik orang ini (boleh dikosongkan).',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 14),
              SearchField(
                  hint: 'Cari peminjam...', onChanged: (v) => set(() => q = v)),
              const SizedBox(height: 8),
              Expanded(
                child: shown.isEmpty
                    ? const EmptyState(
                        icon: Icons.account_balance_wallet_outlined,
                        text: 'Tidak ada pinjaman aktif')
                    : ListView(children: [
                        for (final p in shown)
                          CheckboxListTile(
                            value: sel.contains(p.id),
                            activeColor: AppColors.primary,
                            onChanged: (v) => set(
                                () => v! ? sel.add(p.id) : sel.remove(p.id)),
                            secondary: Avatar(p.nama, size: 38),
                            title: Text(p.nama,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(rupiah(p.jumlah),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Row(children: [
                                  const Icon(Icons.calendar_today_rounded,
                                      size: 11, color: AppColors.muted),
                                  const SizedBox(width: 4),
                                  Text(tanggal(p.createdAt),
                                      style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 11)),
                                ]),
                              ],
                            ),
                          ),
                      ]),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary),
                onPressed: () => Navigator.pop(c, sel.toList()),
                child: Text(sel.isEmpty
                    ? 'Tandai Punya Pinjaman'
                    : 'Tandai • ${rupiah(total)}'),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _editBeras(BerasBelumBayar b) async {
    List<JenisBeras> jenis = [];
    try {
      final all = await Api.jenisBeras();
      jenis = all.where((j) => !j.isKemasan).toList();
    } catch (_) {}
    if (!mounted) return;

    int? jenisId = b.jenisBerasId;
    final harga = TextEditingController(text: '${b.hargaPerKg.toInt()}');
    final pemilik = TextEditingController(text: b.pemilik);
    final berat = TextEditingController(text: '${b.berat}');
    final form = GlobalKey<FormState>();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(builder: (c, setSheet) {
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
              const Text('Edit Beras Belum Bayar',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              DropdownButtonFormField<int>(
                initialValue: jenisId,
                decoration: const InputDecoration(
                    labelText: 'Pilih Beras',
                    prefixIcon: Icon(Icons.grass_rounded)),
                items: jenis
                    .map((j) =>
                        DropdownMenuItem(value: j.id, child: Text(j.nama)))
                    .toList(),
                onChanged: (v) => setSheet(() {
                  jenisId = v;
                  final j = jenis.firstWhere((e) => e.id == v);
                  if (j.harga > 0) harga.text = '${j.harga.toInt()}';
                }),
                validator: (v) => v == null ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: TextFormField(
                    controller: harga,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                        labelText: 'Harga Satuan', prefixText: 'Rp '),
                    validator: (v) =>
                        (int.tryParse(v!) ?? 0) <= 0 ? 'Wajib' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: berat,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Berat', suffixText: 'Kg'),
                    validator: (v) =>
                        (num.tryParse(v!.replaceAll(',', '.')) ?? 0) <= 0
                            ? 'Wajib'
                            : null,
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                controller: pemilik,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Pemilik',
                    prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  try {
                    await Api.editBerasDetail(b.id, {
                      'jenis_beras_id': jenisId,
                      'pemilik': pemilik.text.trim(),
                      'harga_per_kg': int.parse(harga.text),
                      'berat': num.parse(berat.text.replaceAll(',', '.')),
                    });
                    if (c.mounted) Navigator.pop(c, true);
                  } catch (e) {
                    if (c.mounted) toast(c, '$e', error: true);
                  }
                },
                child: const Text('Simpan Perubahan'),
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
        toast(context, 'Data beras berhasil diperbarui dan stok disesuaikan',
            title: 'Berhasil');
      }
    }
  }

  Future<void> _tambah() async {
    final ok = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => const TambahBerasScreen()));
    if (ok == true) {
      _load();
      if (mounted) {
        toast(context, 'Data beras berhasil disimpan dan stok diperbarui',
            title: 'Berhasil');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Header hijau tetap diam di atas (tidak ikut ter-scroll)
          _header(),
          // Konten di bawahnya yang bisa di-scroll
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: CustomScrollView(slivers: [
                SliverToBoxAdapter(child: _menuGrid()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  sliver: SliverToBoxAdapter(child: _sectionHeader()),
                ),
                if (_loading)
                  const SliverToBoxAdapter(
                      child: Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator())))
                else if (_error != null)
                  SliverToBoxAdapter(
                      child: EmptyState(
                          icon: Icons.cloud_off_rounded,
                          text: 'Gagal memuat: $_error'))
                else if (_items.isEmpty)
                  const SliverToBoxAdapter(
                      child: EmptyState(
                          icon: Icons.inventory_2_outlined,
                          text: 'Tidak ada beras belum terbayar'))
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                    sliver: SliverList.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (_, i) => _BerasCard(
                        item: _items[i],
                        canEdit: _unlocked,
                        isSelected: _selectedBerasIds.contains(_items[i].id),
                        onSelect: (v) => _toggleSelectBeras(_items[i].id, v),
                        onToggle: (v) => _toggle(_items[i], v),
                        onEdit: () => _editBeras(_items[i]),
                        onBayar: () => _bayar(_items[i]),
                        onHapus: () => _hapus(_items[i]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    final top = MediaQuery.of(context).padding.top;
    String hidden(num? v) => _unlocked && v != null ? rupiah(v) : '••••';

    return Container(
      padding: EdgeInsets.fromLTRB(20, top + 16, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF044E29),
            Color(0xFF0A6E3B),
            Color(0xFF1B8E52),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
              color: Color(0x330A6E3B),
              blurRadius: 20,
              offset: Offset(0, 8)),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 12),
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Dashboard',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900)),
            Text('NYONAR • Manajemen Beras',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
          const Spacer(),
          if (_unlocked)
            IconButton(
              tooltip: 'Info Saldo',
              onPressed: _showInfoSaldo,
              icon: const Icon(Icons.info_outline_rounded,
                  color: Colors.white, size: 22),
            ),
          Material(
            color: Colors.white.withValues(alpha: .18),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: _unlocked ? 'Kunci Saldo' : 'Buka Saldo (Kode Unik)',
              onPressed: _toggleKodeUnik,
              icon: Icon(
                  _unlocked
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: Colors.white),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        // Kartu Saldo (Hanya icon kunci & icon mata di header yang bisa diklik)
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: .2)),
          ),
          child: Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('Saldo Asli: ',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      Text(hidden(_saldoAsli),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ]),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Text('Saldo Keseluruhan: ',
                          style: TextStyle(
                              color: Colors.white70, fontSize: 13)),
                      Text(hidden(_ring?.saldoKeseluruhan),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ]),
            ),
            IconButton(
              tooltip: _unlocked ? 'Kunci Saldo' : 'Buka Saldo (Kode Unik)',
              onPressed: _toggleKodeUnik,
              icon: Icon(
                _unlocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                color: Colors.white.withValues(alpha: .85),
                size: 24,
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Grid Menu: Kasir dan Pinjaman selalu tampil di depan (2 menu), saat unlocked tampil menu rahasia lainnya
  Widget _menuGrid() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
      child: Column(children: [
        // Baris 1: Kasir & Pinjaman (Selalu tampil di halaman depan)
        Row(children: [
          Expanded(
            child: _ActionItem(
              icon: Icons.point_of_sale_rounded,
              label: 'Kasir',
              subtitle: 'Catat Jual Beli',
              gradient: const [Color(0xFF059669), Color(0xFF10B981)],
              iconColor: const Color(0xFF10B981),
              onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const KasirScreen()));
                _load();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _ActionItem(
              icon: Icons.account_balance_wallet_rounded,
              label: 'Pinjaman',
              subtitle: 'Peminjam Uang',
              gradient: const [Color(0xFF0891B2), Color(0xFF06B6D4)],
              iconColor: const Color(0xFF06B6D4),
              onTap: () async {
                await Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PinjamanScreen()));
                _load();
              },
            ),
          ),
        ]),
        if (_unlocked) ...[
          const SizedBox(height: 12),
          // Baris 2: Beras & Saldo Kas
          Row(children: [
            Expanded(
              child: _ActionItem(
                icon: Icons.inventory_2_rounded,
                label: 'Beras',
                subtitle: 'Master Stok & Harga',
                gradient: const [Color(0xFF9333EA), Color(0xFFA855F7)],
                iconColor: const Color(0xFFA855F7),
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const MasterBerasScreen()));
                  _load();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionItem(
                icon: Icons.account_balance_rounded,
                label: 'Saldo',
                subtitle: 'Uang di Gudang',
                gradient: const [Color(0xFF0284C7), Color(0xFF38BDF8)],
                iconColor: const Color(0xFF38BDF8),
                onTap: () async {
                  await Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SaldoScreen()));
                  _load();
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // Baris 3: Saldo Beras & Saldo Tambahan
          Row(children: [
            Expanded(
              child: _ActionItem(
                icon: Icons.warehouse_rounded,
                label: 'Saldo Beras',
                subtitle: 'Cadangan Gudang',
                gradient: const [Color(0xFFD97706), Color(0xFFF59E0B)],
                iconColor: const Color(0xFFF59E0B),
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SaldoBerasScreen()));
                  _load();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionItem(
                icon: Icons.savings_rounded,
                label: 'Saldo Tambahan',
                subtitle: 'Pemisah Pemilik',
                gradient: const [Color(0xFF0D9488), Color(0xFF14B8A6)],
                iconColor: const Color(0xFF14B8A6),
                onTap: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SaldoTambahanScreen()));
                  _load();
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          // Baris 4: Ubah Kode Unik (Lebar Penuh)
          _ActionItem(
            icon: Icons.vpn_key_rounded,
            label: 'Ubah Kode Unik',
            subtitle: 'Atur PIN Rahasia Saldo',
            gradient: const [Color(0xFF475569), Color(0xFF64748B)],
            iconColor: const Color(0xFF64748B),
            isWide: true,
            onTap: () => showUbahKodeDialog(context),
          ),
        ],
      ]),
    );
  }

  /// Bagian Header Beras Belum Terbayar: Judul, History (hanya jika unlocked) & Tombol Tambah (+) Hijau
  Widget _sectionHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Beras Belum Terbayar',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text.rich(TextSpan(
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 13),
                        children: [
                          const TextSpan(text: 'Total: '),
                          TextSpan(
                              text: rupiah(_ring?.totalBelumBayar ?? 0),
                              style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800)),
                        ])),
                  ]),
            ),
            // Tombol History hanya muncul setelah memasukkan kode unik
            if (_unlocked) ...[
              TextButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const HistoryScreen())),
                icon: const Icon(Icons.history_rounded,
                    size: 16, color: AppColors.primary),
                label: const Text('History',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        fontSize: 13)),
              ),
              const SizedBox(width: 6),
            ],
            // Tombol Kotak Hijau (+) Tambah Beras
            Material(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _tambah,
                child: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: .3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: Colors.white, size: 22),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          SearchField(hint: 'Cari berdasarkan pemilik...', onChanged: _cari),
          const SizedBox(height: 10),
          if (_selectedBerasIds.isNotEmpty) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFECEF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFCDD2)),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: _toggleSelectAllBeras,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: Checkbox(
                            value: _selectedBerasIds.length == _items.length &&
                                _items.isNotEmpty,
                            onChanged: (_) => _toggleSelectAllBeras(),
                            activeColor: const Color(0xFF6366F1),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _selectedBerasIds.length == _items.length
                              ? 'Batal Semua'
                              : 'Pilih Semua',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${_selectedBerasIds.length} item dipilih',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(width: 14),
                  InkWell(
                    onTap: _hapusBanyakBeras,
                    child: const Text(
                      'Hapus Semua',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      );
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final List<Color> gradient;
  final Color iconColor;
  final VoidCallback onTap;
  final bool isWide;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.gradient,
    required this.iconColor,
    required this.onTap,
    this.isWide = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
              vertical: 12, horizontal: isWide ? 16 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                  color: iconColor.withValues(alpha: .06),
                  blurRadius: 12,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: isWide
              ? Row(children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: gradient),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label,
                            style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text)),
                        Text(subtitle,
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.muted)),
                      ]),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_ios_rounded,
                      size: 14, color: AppColors.muted),
                ])
              : Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: gradient),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: gradient.first.withValues(alpha: .3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(icon, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text)),
                          const SizedBox(height: 1),
                          Text(subtitle,
                              maxLines: 2,
                              softWrap: true,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 10,
                                  height: 1.15,
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w500)),
                        ]),
                  ),
                ]),
        ),
      ),
    );
  }
}

class _BerasCard extends StatelessWidget {
  final BerasBelumBayar item;
  final bool canEdit;
  final bool isSelected;
  final ValueChanged<bool?> onSelect;
  final ValueChanged<bool> onToggle;
  final VoidCallback onEdit;
  final VoidCallback onBayar;
  final VoidCallback onHapus;

  const _BerasCard({
    required this.item,
    this.canEdit = false,
    required this.isSelected,
    required this.onSelect,
    required this.onToggle,
    required this.onEdit,
    required this.onBayar,
    required this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    final b = item;
    final isPunyaPinjaman = b.potongPinjaman;

    return Material(
      color: isPunyaPinjaman ? const Color(0xFFFFF5F5) : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onBayar,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isPunyaPinjaman
                  ? const Color(0xFFFECDD3)
                  : const Color(0xFFF1F5F9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Baris 1: Pemilik - Berat Kg (Harga) & Switch Pinjaman
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${b.pemilik} - ${angka(b.berat)} Kg (${rupiah(b.hargaPerKg)})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Pinjaman',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: isPunyaPinjaman
                              ? const Color(0xFFEF4444)
                              : AppColors.muted,
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        height: 28,
                        child: Switch(
                          value: b.potongPinjaman,
                          onChanged: onToggle,
                          activeColor: Colors.white,
                          activeTrackColor: const Color(0xFFEF4444),
                          inactiveThumbColor: Colors.white,
                          inactiveTrackColor: const Color(0xFFCBD5E1),
                          trackOutlineColor:
                              WidgetStateProperty.all(Colors.transparent),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Baris 2: Checkbox Ungu, Info Beras, and Tombol (X) / Edit
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Checkbox Ungu (Sesuai mockup pengguna)
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: isSelected,
                      activeColor: const Color(0xFF6366F1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                      side: const BorderSide(
                        color: Color(0xFF94A3B8),
                        width: 1.5,
                      ),
                      onChanged: onSelect,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Info Beras, Total (Hijau), & Tanggal
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Beras: ${b.jenisBeras}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            children: [
                              const TextSpan(
                                text: 'Total: ',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.text,
                                ),
                              ),
                              TextSpan(
                                text: rupiah(b.total),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF16A34A),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tanggal(b.createdAt),
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (canEdit)
                    IconButton(
                      icon: const Icon(Icons.edit_rounded,
                          color: Color(0xFFF5B82E), size: 20),
                      onPressed: onEdit,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  if (canEdit) const SizedBox(width: 8),
                  // Tombol Hapus Bulat Merah (X)
                  GestureDetector(
                    onTap: onHapus,
                    child: const Icon(
                      Icons.cancel_rounded,
                      color: Color(0xFFEF4444),
                      size: 26,
                    ),
                  ),
                ],
              ),
              // Baris 3: Info Total Pinjaman jika switch aktif
              if (isPunyaPinjaman) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.info_rounded,
                      color: Color(0xFFDC2626),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        b.pinjaman.isEmpty
                            ? 'Punya pinjaman (belum dihubungkan)'
                            : 'Total Pinjaman = ${rupiah(b.totalPinjaman)}',
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
