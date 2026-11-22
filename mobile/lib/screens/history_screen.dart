import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Riwayat beras yang sudah lunas dibayar.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<BerasBelumBayar> _items = [];
  bool _loading = true;
  String? _error;
  String _q = '';

  num get _total => _items.fold<num>(0, (a, e) => a + e.total);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.history(q: _q);
      if (!mounted) return;
      setState(() {
        _items = r;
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

  Future<void> _hapus(BerasBelumBayar b) async {
    final ok = await konfirmasi(
      context,
      'Hapus Riwayat?',
      'Riwayat pembayaran beras milik ${b.pemilik} senilai ${rupiah(b.bersih)} akan dihapus permanen.',
      ok: 'Hapus',
      color: AppColors.danger,
    );
    if (!ok) return;
    try {
      await Api.hapusBeras(b.id);
      _load();
      if (mounted) {
        toast(context, 'Riwayat pembayaran berhasil dihapus',
            title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar('Riwayat Pembayaran'),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 32 + MediaQuery.of(context).padding.bottom),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.headerGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x330A6E3B),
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
                        const Text('Total Sudah Terbayar',
                            style: TextStyle(color: Colors.white70)),
                        const SizedBox(height: 4),
                        Text(rupiah(_total),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                      ]),
                ),
                const Icon(Icons.check_circle_outline_rounded,
                    color: Colors.white54, size: 42),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(
                hint: 'Cari riwayat pemilik...',
                onChanged: (v) {
                  _q = v;
                  _load();
                }),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              EmptyState(icon: Icons.cloud_off_rounded, text: 'Gagal memuat: $_error')
            else if (_items.isEmpty)
              const EmptyState(
                  icon: Icons.history_rounded, text: 'Belum ada riwayat lunas')
            else
              for (final b in _items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Avatar(b.pemilik),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(b.pemilik,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 2),
                                    Text(
                                        '${angka(b.berat)} Kg × ${rupiah(b.hargaPerKg)}',
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 13)),
                                  ]),
                            ),
                            const StatusChip('Lunas',
                                color: AppColors.primary),
                            const SizedBox(width: 4),
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert_rounded,
                                  color: AppColors.muted, size: 20),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                              onSelected: (action) {
                                if (action == 'hapus') {
                                  _hapus(b);
                                }
                              },
                              itemBuilder: (c) => const [
                                PopupMenuItem(
                                  value: 'hapus',
                                  child: Row(children: [
                                    Icon(Icons.delete_outline_rounded,
                                        color: AppColors.danger, size: 18),
                                    SizedBox(width: 10),
                                    Text('Hapus Riwayat'),
                                  ]),
                                ),
                              ],
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Wrap(spacing: 8, runSpacing: 6, children: [
                            StatusChip(b.jenisBeras),
                            if (b.dibayarAt != null)
                              StatusChip(
                                  'Dibayar: ${tanggal(b.dibayarAt!)}',
                                  color: AppColors.muted),
                          ]),
                          const Divider(height: 24, color: AppColors.border),
                          Row(children: [
                            const Text('Total Dibayarkan',
                                style: TextStyle(
                                    color: AppColors.muted, fontSize: 13)),
                            const Spacer(),
                            Text(rupiah(b.bersih),
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800)),
                          ]),
                        ]),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

