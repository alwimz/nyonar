import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Master data beras / produk: nama, stok, harga satuan.
class MasterBerasScreen extends StatefulWidget {
  const MasterBerasScreen({super.key});
  @override
  State<MasterBerasScreen> createState() => _MasterBerasScreenState();
}

class _MasterBerasScreenState extends State<MasterBerasScreen> {
  List<JenisBeras> _items = [];
  bool _loading = true;
  String? _error;
  String _q = '';

  String _tab = 'kiloan'; // 'kiloan' | 'kemasan'

  static const _palette = [
    Color(0xFFD63AF9),
    Color(0xFF14A38B),
    Color(0xFF0AA5E8),
    Color(0xFFF5B82E),
    Color(0xFF0A6E0A),
    Color(0xFFE8612D),
  ];

  // Pisah daftar beras kiloan dan beras kemasan
  List<JenisBeras> get _itemsKiloan => _items.where((e) => !e.isKemasan).toList();
  List<JenisBeras> get _itemsKemasan => _items.where((e) => e.isKemasan).toList();

  // Tab Kiloan: stok dihitung dalam kg
  num get _totalStokKiloan => _itemsKiloan.fold<num>(0, (a, e) => a + e.stok);
  num get _totalNominalKiloan => _itemsKiloan.fold<num>(0, (a, e) => a + e.total);

  // Tab Kemasan: stok dihitung langsung dalam jumlah Pcs (bukan kg lagi)
  num get _totalStokKemasan => _itemsKemasan.fold<num>(0, (a, e) => a + e.stokKemasan);
  num get _totalNominalKemasan => _itemsKemasan.fold<num>(0, (a, e) => a + e.total);

  num get _currentTotalStok => _tab == 'kemasan' ? _totalStokKemasan : _totalStokKiloan;
  String get _currentStokUnit => _tab == 'kemasan' ? 'Pcs' : 'kg';
  num get _currentTotalNominal => _tab == 'kemasan' ? _totalNominalKemasan : _totalNominalKiloan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.jenisBeras();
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

  String _plain(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  Future<void> _form([JenisBeras? item, bool? initialKemasan]) async {
    final nama = TextEditingController(text: item?.nama);
    bool isKemasan = item != null ? item.isKemasan : (initialKemasan ?? (_tab == 'kemasan'));
    final beratKemasan = TextEditingController(
        text: item != null && item.beratKemasan > 0 ? _plain(item.beratKemasan) : '');
    final hargaKemasan = TextEditingController(
        text: item != null && item.hargaKemasan > 0 ? '${item.hargaKemasan.toInt()}' : '');
    final stokKemasan = TextEditingController(
        text: item != null && item.stokKemasan > 0 ? _plain(item.stokKemasan) : '');

    final stok = TextEditingController(text: item == null ? '' : _plain(item.stok));
    final harga = TextEditingController(text: item == null ? '' : _plain(item.harga));
    final key = GlobalKey<FormState>();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(builder: (c, setModalState) {
        final bottomInset = MediaQuery.of(c).viewInsets.bottom;
        final systemBottom = MediaQuery.of(c).padding.bottom;
        final effectiveBottom =
            bottomInset > 0 ? bottomInset + 16 : (systemBottom > 0 ? systemBottom + 24 : 32.0);

        final bK = num.tryParse(beratKemasan.text.replaceAll(',', '.')) ?? 0;
        final hK = int.tryParse(hargaKemasan.text) ?? 0;
        final sK = num.tryParse(stokKemasan.text.replaceAll(',', '.')) ?? 0;
        final totalKgKemasan = sK * bK;
        final hPerKgKemasan = bK > 0 ? (hK / bK).round() : 0;
        final totalNilaiKemasan = (sK * hK).round();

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
                Text(item == null ? 'Tambah Beras' : 'Edit Beras',
                    style:
                        const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                TextFormField(
                  controller: nama,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                      labelText: 'Jenis Beras',
                      prefixIcon: Icon(Icons.grass_rounded)),
                  validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                // Toggle Fitur Kemasan
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isKemasan ? AppColors.primary.withValues(alpha: .08) : Colors.black.withValues(alpha: .03),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isKemasan ? AppColors.primary : AppColors.border,
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.inventory_2_rounded,
                        color: isKemasan ? AppColors.primary : AppColors.muted,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Beras Kemasan / Karungan',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                            ),
                            Text(
                              isKemasan
                                  ? 'Aktif: Harga & stok per sak/kemasan'
                                  : 'Centang jika beras per kemasan (misal 20kg / 25kg)',
                              style: const TextStyle(fontSize: 11, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: isKemasan,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.primary,
                        inactiveThumbColor: Colors.white,
                        inactiveTrackColor: const Color(0xFFCBD5E1),
                        trackOutlineColor:
                            WidgetStateProperty.all(Colors.transparent),
                        onChanged: (v) {
                          setModalState(() {
                            isKemasan = v;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (isKemasan) ...[
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: beratKemasan,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Isi per Kemasan',
                            hintText: 'Misal 20, 25',
                            suffixText: 'kg'),
                        onChanged: (_) => setModalState(() {}),
                        validator: (v) {
                          final n = num.tryParse(v!.replaceAll(',', '.'));
                          if (n == null || n <= 0) return 'Wajib > 0';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: hargaKemasan,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                            labelText: 'Harga per Pcs', prefixText: 'Rp '),
                        onChanged: (_) => setModalState(() {}),
                        validator: (v) {
                          final n = int.tryParse(v ?? '');
                          if (n == null || n <= 0) return 'Wajib > 0';
                          return null;
                        },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: stokKemasan,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Banyaknya Stok Kemasan (Pcs)', suffixText: 'Pcs'),
                    onChanged: (_) => setModalState(() {}),
                    validator: (v) {
                      final n = num.tryParse(v!.replaceAll(',', '.'));
                      if (n == null || n < 0) return 'Stok tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  // Live Info Box
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Berat Fisik:', style: TextStyle(fontSize: 12, color: Color(0xFF166534))),
                            Text('${angka(totalKgKemasan)} kg', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF166534))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Harga per Kg:', style: TextStyle(fontSize: 12, color: Color(0xFF166534))),
                            Text('${rupiah(hPerKgKemasan)} / kg', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF166534))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Total Nilai Stok:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF14532D))),
                            Text(rupiah(totalNilaiKemasan), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF14532D))),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: stok,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true, signed: false),
                        decoration: const InputDecoration(
                            labelText: 'Stok', suffixText: 'kg'),
                        validator: (v) {
                          final n = num.tryParse(v!.replaceAll(',', '.'));
                          if (n == null) return 'Angka tidak valid';
                          if (n < 0) return 'Stok tidak boleh minus';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: harga,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                            labelText: 'Harga Satuan', prefixText: 'Rp '),
                        validator: (v) => int.tryParse(v!) == null ? 'Angka' : null,
                      ),
                    ),
                  ]),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    if (!key.currentState!.validate()) return;
                    try {
                      if (isKemasan) {
                        final bK = num.parse(beratKemasan.text.replaceAll(',', '.'));
                        final hK = int.parse(hargaKemasan.text);
                        final sK = num.parse(stokKemasan.text.replaceAll(',', '.'));
                        final totalKg = sK * bK;
                        final hPerKg = bK > 0 ? (hK / bK).round() : 0;

                        await Api.simpanJenisBeras({
                          'nama': nama.text.trim(),
                          'is_kemasan': true,
                          'berat_kemasan': bK,
                          'harga_kemasan': hK,
                          'stok_kemasan': sK,
                          'stok': totalKg,
                          'harga': hPerKg,
                        }, id: item?.id);
                      } else {
                        await Api.simpanJenisBeras({
                          'nama': nama.text.trim(),
                          'is_kemasan': false,
                          'berat_kemasan': 0,
                          'harga_kemasan': 0,
                          'stok_kemasan': 0,
                          'stok': num.parse(stok.text.replaceAll(',', '.')),
                          'harga': int.parse(harga.text),
                        }, id: item?.id);
                      }
                      if (c.mounted) Navigator.pop(c, true);
                    } catch (e) {
                      if (c.mounted) toast(c, '$e', error: true);
                    }
                  },
                  child: Text(item == null ? 'Simpan' : 'Simpan Perubahan'),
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
              ? 'Data beras berhasil ditambahkan'
              : 'Data beras berhasil diperbarui',
          title: 'Berhasil',
        );
      }
    }
  }

  Future<void> _hapus(JenisBeras j) async {
    if (!await konfirmasi(context, 'Hapus Beras?', '"${j.nama}" akan dihapus.')) return;
    try {
      await Api.hapusJenisBeras(j.id);
      _load();
      if (mounted) {
        toast(context, 'Data beras berhasil dihapus', title: 'Berhasil');
      }
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeList = _tab == 'kemasan' ? _itemsKemasan : _itemsKiloan;
    final shown = activeList
        .where((e) => e.nama.toLowerCase().contains(_q.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: customAppBar('Data Beras'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(null, _tab == 'kemasan'),
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _tab == 'kemasan' ? 'Beras Kemasan Baru' : 'Beras Kiloan Baru',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
          children: [
            // Banner Total Stok & Nominal Dinamis sesuai Tab
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _tab == 'kemasan'
                      ? const [Color(0xFF0284C7), Color(0xFF0EA5E9)]
                      : const [AppColors.primaryDark, AppColors.primaryLight],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: (_tab == 'kemasan'
                            ? const Color(0xFF0284C7)
                            : AppColors.primaryDark)
                        .withValues(alpha: .25),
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
                        Text(
                          _tab == 'kemasan'
                              ? 'Total Stok (Pcs)'
                              : 'Total Stok (Kg)',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${angka(_currentTotalStok)} $_currentStokUnit',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800),
                        ),
                      ]),
                ),
                Container(width: 1, height: 40, color: Colors.white24),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Nominal',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(
                            rupiah(_currentTotalNominal),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800),
                          ),
                        ),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            SearchField(
                hint: _tab == 'kemasan'
                    ? 'Cari beras kemasan...'
                    : 'Cari beras kiloan...',
                onChanged: (v) => setState(() => _q = v)),
            const SizedBox(height: 12),
            // Tab Pemisah: Beras Kiloan vs Beras Kemasan
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 'kiloan',
                  label: Text('Beras Kiloan'),
                  icon: Icon(Icons.scale_rounded, size: 18),
                ),
                ButtonSegment(
                  value: 'kemasan',
                  label: Text('Beras Kemasan'),
                  icon: Icon(Icons.inventory_2_rounded, size: 18),
                ),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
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
            else if (shown.isEmpty)
              EmptyState(
                icon: _tab == 'kemasan'
                    ? Icons.inventory_2_outlined
                    : Icons.grass_rounded,
                text: _tab == 'kemasan'
                    ? 'Belum ada data beras kemasan'
                    : 'Belum ada data beras kiloan',
              )
            else
              for (var i = 0; i < shown.length; i++) _card(shown[i], i),
          ],
        ),
      ),
    );
  }

  Widget _card(JenisBeras b, int i) {
    final c = _palette[i % _palette.length];
    final minus = b.stok < 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () => _form(b),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: c.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(14)),
              child: Icon(
                b.isKemasan ? Icons.inventory_2_rounded : Icons.grass_rounded,
                color: c,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          b.nama,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                      if (b.isKemasan) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F2FE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Kemasan ${angka(b.beratKemasan)} kg',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (b.isKemasan)
                    Text(
                      '${angka(b.stokKemasan)} Pcs @ ${rupiah(b.hargaKemasan)}',
                      style:
                          const TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded,
                  color: AppColors.muted, size: 20),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              onSelected: (action) {
                if (action == 'edit') {
                  _form(b);
                } else if (action == 'hapus') {
                  _hapus(b);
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
          const SizedBox(height: 14),
          Row(children: [
            _stat(
              b.isKemasan ? 'Stok (Pcs)' : 'Stok',
              b.isKemasan ? '${angka(b.stokKemasan)} Pcs' : '${angka(b.stok)} kg',
              minus ? AppColors.danger : AppColors.text,
            ),
            _stat(
              b.isKemasan ? 'Harga / Pcs' : 'Harga',
              b.isKemasan ? rupiah(b.hargaKemasan) : rupiah(b.harga),
              AppColors.text,
            ),
            _stat('Total', rupiah(b.total),
                minus ? AppColors.danger : AppColors.primary),
          ]),
        ]),
      ),
    );
  }

  Widget _stat(String l, String v, Color color) => Expanded(
        child: Container(
          margin: const EdgeInsets.only(right: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
              color: AppColors.bg, borderRadius: BorderRadius.circular(12)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
            const SizedBox(height: 2),
            FittedBox(
              child: Text(v,
                  style: TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13, color: color)),
            ),
          ]),
        ),
      );
}
