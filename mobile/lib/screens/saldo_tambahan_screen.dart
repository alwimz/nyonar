import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Tempat data saldo tambahan untuk pemisah pemilik saldo.
class SaldoTambahanScreen extends StatefulWidget {
  const SaldoTambahanScreen({super.key});
  @override
  State<SaldoTambahanScreen> createState() => _SaldoTambahanScreenState();
}

class _SaldoTambahanScreenState extends State<SaldoTambahanScreen> {
  List<SaldoTambahanItem> _items = [];
  bool _loading = true;
  String? _error;
  String _q = '';

  num get _total => _items.fold<num>(0, (a, e) => a + e.nominal);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.saldoTambahan(q: _q);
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

  Future<void> _form([SaldoTambahanItem? item]) async {
    final keterangan = TextEditingController(text: item?.keterangan);
    final nominal = TextEditingController(
        text: item == null ? '' : '${item.nominal.toInt()}');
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
            Text(item == null
                ? 'Tambah Saldo Tambahan'
                : 'Edit Saldo Tambahan',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            TextFormField(
              controller: keterangan,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Keterangan / Nama',
                  prefixIcon: Icon(Icons.description_outlined)),
              validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: nominal,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Nominal', prefixText: 'Rp '),
              validator: (v) =>
                  (int.tryParse(v!) ?? 0) <= 0 ? 'Nominal tidak valid' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (!key.currentState!.validate()) return;
                try {
                  await Api.simpanSaldoTambahan(
                      keterangan.text.trim(), int.parse(nominal.text),
                      id: item?.id);
                  if (c.mounted) Navigator.pop(c, true);
                } catch (e) {
                  if (c.mounted) toast(c, '$e', error: true);
                }
              },
              child: Text(item == null ? 'Tambah' : 'Simpan Perubahan'),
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
              ? 'Saldo tambahan berhasil ditambahkan'
              : 'Saldo tambahan berhasil diperbarui',
          title: 'Berhasil',
        );
      }
    }
  }

  Future<void> _hapus(SaldoTambahanItem item) async {
    if (!await konfirmasi(context, 'Hapus Saldo Tambahan?',
        '"${item.keterangan}" akan dihapus.')) {
      return;
    }
    try {
      await Api.hapusSaldoTambahan(item.id);
      _load();
      if (mounted) {
        toast(context, 'Saldo tambahan berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _items
        .where((e) => e.keterangan.toLowerCase().contains(_q.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: customAppBar('Saldo Tambahan'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Saldo Tambahan Baru',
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
                  colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x330F766E),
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
                        const Text('Total Nominal',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 4),
                        Text(rupiah(_total),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w800)),
                      ]),
                ),
                const Icon(Icons.account_balance_wallet_rounded,
                    color: Colors.white54, size: 40),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(
                hint: 'Cari saldo tambahan...',
                onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              EmptyState(icon: Icons.cloud_off_rounded, text: 'Gagal memuat: $_error')
            else if (shown.isEmpty)
              const EmptyState(
                  icon: Icons.account_balance_wallet_outlined,
                  text: 'Belum ada data saldo tambahan')
            else
              for (final s in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Row(children: [
                      Avatar(s.keterangan, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.keterangan,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                              const SizedBox(height: 2),
                              Row(children: [
                                Text(rupiah(s.nominal),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14)),
                                const SizedBox(width: 8),
                                const StatusChip('aktif'),
                              ]),
                              const SizedBox(height: 4),
                              Text(tanggal(s.createdAt),
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12)),
                            ]),
                      ),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert_rounded,
                            color: AppColors.muted, size: 20),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        onSelected: (action) {
                          if (action == 'edit') {
                            _form(s);
                          } else if (action == 'hapus') {
                            _hapus(s);
                          }
                        },
                        itemBuilder: (c) => const [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(children: [
                              Icon(Icons.edit_rounded,
                                  color: Color(0xFFF5B82E), size: 18),
                              SizedBox(width: 10),
                              Text('Edit'),
                            ]),
                          ),
                          PopupMenuDivider(),
                          PopupMenuItem(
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
                ),
          ],
        ),
      ),
    );
  }
}

