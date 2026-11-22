import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PinjamanScreen extends StatefulWidget {
  const PinjamanScreen({super.key});
  @override
  State<PinjamanScreen> createState() => _PinjamanScreenState();
}

class _PinjamanScreenState extends State<PinjamanScreen> {
  List<Pinjaman> _items = [];
  bool _loading = true;
  String? _error;
  String _q = '';
  String _filter = 'aktif'; // 'aktif' | 'lunas' | 'semua'
  Timer? _debounce;

  // Multi-select Centang untuk Hapus Banyak Pinjaman
  final Set<int> _selectedPinjamanIds = {};

  num get _totalAktif =>
      _items.where((p) => p.belumLunas).fold<num>(0, (a, p) => a + p.jumlah);

  num get _totalLunas =>
      _items.where((p) => p.lunas).fold<num>(0, (a, p) => a + p.jumlah);

  num get _totalTampil {
    if (_filter == 'lunas') return _totalLunas;
    if (_filter == 'aktif') return _totalAktif;
    return _items.fold<num>(0, (a, p) => a + p.jumlah);
  }

  String get _bannerTitle {
    if (_filter == 'lunas') return 'Total Pinjaman Lunas';
    if (_filter == 'semua') return 'Total Semua Pinjaman';
    return 'Total Pinjaman Aktif';
  }

  List<Color> get _bannerGradient {
    if (_filter == 'lunas') {
      return const [Color(0xFF047857), Color(0xFF10B981)];
    }
    if (_filter == 'semua') {
      return const [Color(0xFF1E3A8A), Color(0xFF3B82F6)];
    }
    return const [Color(0xFF0891B2), Color(0xFF06B6D4)];
  }

  IconData get _bannerIcon {
    if (_filter == 'lunas') return Icons.check_circle_rounded;
    if (_filter == 'semua') return Icons.folder_shared_rounded;
    return Icons.account_balance_wallet_rounded;
  }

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
      final r = await Api.pinjaman(
          q: _q, status: _filter == 'semua' ? null : _filter);
      // Urutkan paling baru di atas, dan yang paling lama di bawah
      r.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _items = r;
        _selectedPinjamanIds.removeWhere((id) => !_items.any((x) => x.id == id));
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

  Future<void> _ubahStatus(Pinjaman p, String nextStatus, String actionName, String pesan) async {
    final confirm = await konfirmasi(
      context,
      '$actionName?',
      pesan,
      ok: actionName,
      color: nextStatus == 'lunas' ? AppColors.primary : const Color(0xFF0284C7),
    );
    if (!confirm) return;
    try {
      await Api.ubahStatusPinjaman(p.id, nextStatus);
      if (mounted) {
        toast(
          context,
          'Status ${p.nama} berhasil diubah jadi ${nextStatus.toUpperCase()}',
          title: 'Berhasil',
        );
      }
      _load();
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _hapus(Pinjaman p) async {
    if (!await konfirmasi(
        context, 'Hapus Pinjaman?', 'Pinjaman ${p.nama} akan dihapus permanen.')) {
      return;
    }
    try {
      await Api.hapusPinjaman(p.id);
      _selectedPinjamanIds.remove(p.id);
      _load();
      if (mounted) {
        toast(context, 'Pinjaman berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  void _toggleSelectPinjaman(int id, bool? val) {
    setState(() {
      if (val == true) {
        _selectedPinjamanIds.add(id);
      } else {
        _selectedPinjamanIds.remove(id);
      }
    });
  }

  void _toggleSelectAllPinjaman() {
    setState(() {
      if (_selectedPinjamanIds.length == _items.length && _items.isNotEmpty) {
        _selectedPinjamanIds.clear();
      } else {
        _selectedPinjamanIds.clear();
        _selectedPinjamanIds.addAll(_items.map((e) => e.id));
      }
    });
  }

  Future<void> _hapusBanyakPinjaman() async {
    if (_selectedPinjamanIds.isEmpty) return;
    final count = _selectedPinjamanIds.length;
    final ok = await konfirmasi(
      context,
      'Hapus $count Pinjaman?',
      '$count data pinjaman yang dicentang akan dihapus permanen.',
      ok: 'Hapus Semua',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await Api.hapusBanyakPinjaman(_selectedPinjamanIds.toList());
      setState(() {
        _selectedPinjamanIds.clear();
      });
      _load();
      if (mounted) {
        toast(context, '$count pinjaman berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  Future<void> _form([Pinjaman? item]) async {
    final nama = TextEditingController(text: item?.nama);
    final jumlah = TextEditingController(
        text: item == null ? '' : '${item.jumlah.toInt()}');
    final key = GlobalKey<FormState>();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) {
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
              key: key,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4))),
            const SizedBox(height: 18),
            Text(item == null ? 'Tambah Pinjaman' : 'Edit Pinjaman',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            TextFormField(
              controller: nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Nama Peminjam',
                  prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: jumlah,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Nominal', prefixText: 'Rp '),
              validator: (v) =>
                  (int.tryParse(v!) ?? 0) <= 0 ? 'Jumlah tidak valid' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (!key.currentState!.validate()) return;
                try {
                  await Api.tambahPinjaman(
                    nama.text.trim(),
                    int.parse(jumlah.text),
                    id: item?.id,
                    status: item?.status ?? 'aktif',
                  );
                  if (c.mounted) Navigator.pop(c, true);
                } catch (e) {
                  if (c.mounted) toast(c, '$e', error: true);
                }
              },
              child: const Text('Simpan'),
            ),
          ]),
        ),
      ),
    );
  },
);

    if (ok == true) {
      _load();
      if (mounted) {
        toast(
          context,
          item == null
              ? 'Pinjaman baru berhasil disimpan'
              : 'Pinjaman berhasil diperbarui',
          title: 'Berhasil',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar('Pinjaman'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Pinjaman Baru',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: _bannerGradient),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: _bannerGradient.first.withValues(alpha: .3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_bannerTitle,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(rupiah(_totalTampil),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                      ]),
                ),
                Icon(_bannerIcon, color: Colors.white54, size: 42),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(hint: 'Cari peminjam...', onChanged: _cari),
            const SizedBox(height: 12),
            // Tab Filter: Aktif, Lunas, Semua (Sesuai permintaan: tanpa tab pinjaman lama, cukup Aktif dan Lunas)
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'aktif', label: Text('Aktif')),
                ButtonSegment(value: 'lunas', label: Text('Lunas')),
                ButtonSegment(value: 'semua', label: Text('Semua')),
              ],
              selected: {_filter},
              onSelectionChanged: (s) {
                setState(() => _filter = s.first);
                _load();
              },
            ),
            const SizedBox(height: 12),
            if (_selectedPinjamanIds.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFECEF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFCDD2)),
                ),
                child: Row(
                  children: [
                    InkWell(
                      onTap: _toggleSelectAllPinjaman,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: Checkbox(
                              value: _selectedPinjamanIds.length == _items.length &&
                                  _items.isNotEmpty,
                              onChanged: (_) => _toggleSelectAllPinjaman(),
                              activeColor: const Color(0xFF6366F1),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _selectedPinjamanIds.length == _items.length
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
                      '${_selectedPinjamanIds.length} item dipilih',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(width: 14),
                    InkWell(
                      onTap: _hapusBanyakPinjaman,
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
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              EmptyState(
                  icon: Icons.cloud_off_rounded,
                  text: 'Gagal memuat: $_error')
            else if (_items.isEmpty)
              EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  text: _filter == 'lunas'
                      ? 'Belum ada pinjaman lunas'
                      : 'Belum ada pinjaman aktif')
            else
              ..._items.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      color: p.lunas ? const Color(0xFFF8FAFC) : Colors.white,
                      child: Row(children: [
                        // Checkbox Centang Ungu
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _selectedPinjamanIds.contains(p.id),
                            activeColor: const Color(0xFF6366F1),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(5),
                            ),
                            side: const BorderSide(
                              color: Color(0xFF94A3B8),
                              width: 1.5,
                            ),
                            onChanged: (v) => _toggleSelectPinjaman(p.id, v),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Avatar(p.nama),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.nama,
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        decoration: p.lunas
                                            ? TextDecoration.lineThrough
                                            : null,
                                        color: p.lunas
                                            ? AppColors.muted
                                            : AppColors.text)),
                                const SizedBox(height: 4),
                                Row(children: [
                                  Text(rupiah(p.jumlah),
                                      style: TextStyle(
                                          color: p.lunas
                                              ? AppColors.muted
                                              : AppColors.primary,
                                          fontWeight: FontWeight.w800)),
                                  if (p.lunas) ...[
                                    const SizedBox(width: 8),
                                    const StatusChip('LUNAS', color: Color(0xFF059669)),
                                  ],
                                ]),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_rounded,
                                        size: 11, color: AppColors.muted),
                                    const SizedBox(width: 4),
                                    Text(tanggal(p.createdAt),
                                        style: const TextStyle(
                                            color: AppColors.muted, fontSize: 11)),
                                  ],
                                ),
                              ]),
                        ),
                        // Menu Aksi Cepat
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert_rounded,
                              color: AppColors.muted, size: 20),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          onSelected: (action) {
                            if (action == 'lunas') {
                              _ubahStatus(p, 'lunas', 'Tandai Lunas',
                                  'Pinjaman ${p.nama} senilai ${rupiah(p.jumlah)} akan ditandai LUNAS.');
                            } else if (action == 'aktif') {
                              _ubahStatus(p, 'aktif', 'Aktifkan Kembali',
                                  'Pinjaman ${p.nama} akan dikembalikan ke status AKTIF.');
                            } else if (action == 'edit') {
                              _form(p);
                            } else if (action == 'hapus') {
                              _hapus(p);
                            }
                          },
                          itemBuilder: (c) => [
                            if (!p.lunas)
                              const PopupMenuItem(
                                value: 'lunas',
                                child: Row(children: [
                                  Icon(Icons.check_circle_outline_rounded,
                                      color: AppColors.primary, size: 18),
                                  SizedBox(width: 10),
                                  Text('Tandai Lunas'),
                                ]),
                              ),
                            if (p.lunas)
                              const PopupMenuItem(
                                value: 'aktif',
                                child: Row(children: [
                                  Icon(Icons.restore_rounded,
                                      color: Color(0xFF0284C7), size: 18),
                                  SizedBox(width: 10),
                                  Text('Aktifkan Kembali'),
                                ]),
                              ),
                            const PopupMenuDivider(),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(children: [
                                Icon(Icons.edit_rounded,
                                    color: Color(0xFFF5B82E), size: 18),
                                SizedBox(width: 10),
                                Text('Edit'),
                              ]),
                            ),
                            const PopupMenuItem(
                              value: 'hapus',
                              child: Row(children: [
                                Icon(Icons.delete_outline_rounded,
                                    color: AppColors.danger, size: 18),
                                SizedBox(width: 10),
                                Text('Hapus'),
                              ]),
                            ),
                          ],
                        ),
                      ]),
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}
