import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Tempat data stok beras yang disimpan di gudang.
/// Status dropdown ditiadakan sesuai instruksi user.
class SaldoBerasScreen extends StatefulWidget {
  const SaldoBerasScreen({super.key});
  @override
  State<SaldoBerasScreen> createState() => _SaldoBerasScreenState();
}

class _SaldoBerasScreenState extends State<SaldoBerasScreen> {
  List<SaldoBerasItem> _items = [];
  List<JenisBeras> _jenis = [];
  bool _loading = true;
  String? _error;
  String _q = '';

  num get _totalStok => _items.fold<num>(0, (a, e) => a + e.berat);
  num get _totalNominal => _items.fold<num>(0, (a, e) => a + e.total);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        Api.saldoBeras(q: _q),
        Api.jenisBeras(),
      ]);
      if (!mounted) return;
      setState(() {
        _items = r[0] as List<SaldoBerasItem>;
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

  String _plain(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  Future<void> _form([SaldoBerasItem? item]) async {
    int? jenisId = item?.jenisBerasId ?? (_jenis.isNotEmpty ? _jenis.first.id : null);
    final harga = TextEditingController(
        text: item == null
            ? (jenisId != null
                ? _plain(_jenis.firstWhere((e) => e.id == jenisId).harga)
                : '')
            : _plain(item.hargaSatuan));
    final pemilik = TextEditingController(text: item?.pemilik);
    final jumlah = TextEditingController(
        text: item == null ? '' : _plain(item.berat));
    final key = GlobalKey<FormState>();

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
              key: key,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(4))),
              const SizedBox(height: 18),
              Text(item == null ? 'Tambah Saldo Beras' : 'Edit Saldo Beras',
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              DropdownButtonFormField<int>(
                initialValue: jenisId,
                borderRadius: BorderRadius.circular(16),
                decoration: const InputDecoration(
                    labelText: 'Pilih Jenis Beras',
                    prefixIcon: Icon(Icons.grass_rounded)),
                items: _jenis
                    .map((j) =>
                        DropdownMenuItem(value: j.id, child: Text(j.nama)))
                    .toList(),
                onChanged: (v) {
                  setSheet(() {
                    jenisId = v;
                    final j = _jenis.firstWhere((e) => e.id == v);
                    if (j.harga > 0) harga.text = _plain(j.harga);
                  });
                },
                validator: (v) => v == null ? 'Pilih jenis beras' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: harga,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                    labelText: 'Harga Beras', prefixText: 'Rp '),
                validator: (v) =>
                    (int.tryParse(v!) ?? 0) < 0 ? 'Harga tidak valid' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: pemilik,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Pemilik',
                    prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: jumlah,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                    labelText: 'Jumlah (kg)', suffixText: 'kg'),
                validator: (v) =>
                    (num.tryParse(v!.replaceAll(',', '.')) ?? 0) <= 0
                        ? 'Jumlah tidak valid'
                        : null,
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  if (!key.currentState!.validate()) return;
                  try {
                    await Api.simpanSaldoBeras({
                      'jenis_beras_id': jenisId,
                      'pemilik': pemilik.text.trim(),
                      'harga_satuan': int.parse(harga.text),
                      'berat': num.parse(jumlah.text.replaceAll(',', '.')),
                    }, id: item?.id);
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
    }),
  );
    if (ok == true) {
      _load();
      if (mounted) {
        toast(
          context,
          item == null
              ? 'Saldo beras berhasil ditambahkan'
              : 'Saldo beras berhasil diperbarui',
          title: 'Berhasil',
        );
      }
    }
  }

  Future<void> _hapus(SaldoBerasItem item) async {
    if (!await konfirmasi(
        context, 'Hapus Saldo Beras?', 'Data "${item.pemilik}" akan dihapus.')) {
      return;
    }
    try {
      await Api.hapusSaldoBeras(item.id);
      _load();
      if (mounted) {
        toast(context, 'Saldo beras berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _items
        .where((e) =>
            e.pemilik.toLowerCase().contains(_q.toLowerCase()) ||
            e.jenisBeras.toLowerCase().contains(_q.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: customAppBar('Saldo Beras'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Saldo Beras Baru',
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
                  colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33D97706),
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
                        const Text('Total Stok',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        Text('${angka(_totalStok)} kg',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900)),
                      ]),
                ),
                Container(width: 1, height: 40, color: Colors.white24),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Nominal',
                            style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                        FittedBox(
                          child: Text(rupiah(_totalNominal),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900)),
                        ),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(
                hint: 'Cari saldo beras...',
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
                  icon: Icons.inventory_2_outlined,
                  text: 'Belum ada data saldo beras')
            else
              for (final s in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AppCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Avatar(s.pemilik, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(s.pemilik,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16)),
                                    const SizedBox(height: 2),
                                    Text(
                                        'Beras: ${s.jenisBeras} • ${angka(s.berat)} kg',
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 13)),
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
                          const Divider(height: 20, color: AppColors.border),
                          Row(children: [
                            Text('Harga Satuan: ${rupiah(s.hargaSatuan)}',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 13)),
                            const Spacer(),
                            Text(rupiah(s.total),
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16)),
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

