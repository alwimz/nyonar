import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/api.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TambahBerasScreen extends StatefulWidget {
  const TambahBerasScreen({super.key});
  @override
  State<TambahBerasScreen> createState() => _TambahBerasScreenState();
}

class _TambahBerasScreenState extends State<TambahBerasScreen> {
  final _form = GlobalKey<FormState>();
  final _harga = TextEditingController();
  final _pemilik = TextEditingController();
  final _berat = TextEditingController();

  List<JenisBeras> _jenis = [];
  List<Pinjaman> _pinjaman = [];
  int? _jenisId;
  final Set<int> _dipilih = {};
  bool _loading = true;
  bool _saving = false;

  num get _total =>
      (num.tryParse(_harga.text) ?? 0) *
      (num.tryParse(_berat.text.replaceAll(',', '.')) ?? 0);

  num get _totalPinjamanTerpilih => _pinjaman
      .where((p) => _dipilih.contains(p.id))
      .fold<num>(0, (a, p) => a + p.jumlah);

  @override
  void initState() {
    super.initState();
    _harga.addListener(() => setState(() {}));
    _berat.addListener(() => setState(() {}));
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait(
          [Api.jenisBeras(), Api.pinjaman(status: 'aktif')]);
      if (!mounted) return;
      final allJenis = r[0] as List<JenisBeras>;
      final jenisList = allJenis.where((j) => !j.isKemasan).toList();
      final pinjamanList = r[1] as List<Pinjaman>;
      // Urutkan terbaru di atas, dan yang paling lama di bawah
      pinjamanList.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      setState(() {
        _jenis = jenisList;
        _pinjaman = pinjamanList;
        if (_jenisId == null && jenisList.isNotEmpty) {
          _jenisId = jenisList.first.id;
          if (jenisList.first.harga > 0) {
            _harga.text = '${jenisList.first.harga.toInt()}';
          }
        }
        _loading = false;
      });
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
      setState(() => _loading = false);
    }
  }

  Future<void> _pilihPinjamanModal() async {
    String q = '';
    final tempDipilih = Set<int>.from(_dipilih);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(builder: (c, setSheet) {
        final filtered = _pinjaman.where((p) {
          return p.nama.toLowerCase().contains(q.toLowerCase());
        }).toList();

        final totalTerpilih = _pinjaman
            .where((p) => tempDipilih.contains(p.id))
            .fold<num>(0, (a, p) => a + p.jumlah);

        final bottomInset = MediaQuery.of(c).viewInsets.bottom;
        final systemBottom = MediaQuery.of(c).padding.bottom;
        final effectiveBottom =
            bottomInset > 0 ? bottomInset + 16 : (systemBottom > 0 ? systemBottom + 24 : 32.0);

        return SizedBox(
          height: MediaQuery.of(c).size.height * 0.85,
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
              const Row(
                children: [
                  Icon(Icons.account_balance_wallet_outlined,
                      color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Pilih Pinjaman',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 14),
              SearchField(
                  hint: 'Cari nama peminjam...',
                  onChanged: (v) => setSheet(() => q = v)),
              const SizedBox(height: 12),
              Expanded(
                child: filtered.isEmpty
                    ? const EmptyState(
                        icon: Icons.search_off_rounded,
                        text: 'Tidak ada pinjaman ditemukan')
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (_, i) {
                          final p = filtered[i];
                          final isSelected = tempDipilih.contains(p.id);
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                            onTap: () {
                              setSheet(() {
                                if (isSelected) {
                                  tempDipilih.remove(p.id);
                                } else {
                                  tempDipilih.add(p.id);
                                }
                              });
                            },
                            leading: Avatar(p.nama),
                            title: Text(p.nama,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15)),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 2),
                                Text(rupiah(p.jumlah),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13)),
                                const SizedBox(height: 3),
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
                            trailing: Checkbox(
                              value: isSelected,
                              activeColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4)),
                              onChanged: (v) {
                                setSheet(() {
                                  if (v == true) {
                                    tempDipilih.add(p.id);
                                  } else {
                                    tempDipilih.remove(p.id);
                                  }
                                });
                              },
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary),
                onPressed: () {
                  setState(() {
                    _dipilih.clear();
                    _dipilih.addAll(tempDipilih);
                  });
                  Navigator.pop(c);
                },
                child: Text(tempDipilih.isEmpty
                    ? 'Tutup'
                    : 'Pilih (${tempDipilih.length} pinjaman • ${rupiah(totalTerpilih)})'),
              ),
            ]),
          ),
        );
      }),
    );
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Api.tambahBeras({
        'jenis_beras_id': _jenisId,
        'pemilik': _pemilik.text.trim(),
        'harga_per_kg': int.parse(_harga.text),
        'berat': num.parse(_berat.text.replaceAll(',', '.')),
        'pinjaman_ids': _dipilih.toList(),
        'potong_pinjaman': _dipilih.isNotEmpty,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: customAppBar('Tambah Beras Belum Bayar'),
      bottomNavigationBar: _summary(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: _jenisId,
                    borderRadius: BorderRadius.circular(16),
                    decoration: const InputDecoration(
                        labelText: 'Pilih Beras',
                        prefixIcon: Icon(Icons.grass_rounded)),
                    items: _jenis
                        .map((j) =>
                            DropdownMenuItem(value: j.id, child: Text(j.nama)))
                        .toList(),
                    onChanged: (v) => setState(() {
                      _jenisId = v;
                      final j = _jenis.firstWhere((e) => e.id == v);
                      if (j.harga > 0) _harga.text = '${j.harga.toInt()}';
                    }),
                    validator: (v) => v == null ? 'Pilih jenis beras' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _harga,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                        labelText: 'Harga per Kg', prefixText: 'Rp '),
                    validator: (v) =>
                        (int.tryParse(v!) ?? 0) <= 0 ? 'Harga wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _pemilik,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                        labelText: 'Pemilik',
                        prefixIcon: Icon(Icons.person_outline_rounded)),
                    validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _berat,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Banyaknya Beras',
                        suffixText: 'Kg',
                        prefixIcon: Icon(Icons.scale_rounded)),
                    validator: (v) =>
                        (num.tryParse(v!.replaceAll(',', '.')) ?? 0) <= 0
                            ? 'Banyaknya beras wajib diisi'
                            : null,
                  ),
                  const SizedBox(height: 20),

                  // PILIH PINJAMAN (Sesuai request user: 'Pilih Pinjaman', bukan 'Potongan Pinjaman (Opsional)', dan tanpa warna merah)
                  const Text('Pilih Pinjaman',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pilihPinjamanModal,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _dipilih.isNotEmpty
                              ? AppColors.primary
                              : AppColors.border,
                          width: _dipilih.isNotEmpty ? 1.6 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          color: _dipilih.isNotEmpty
                              ? AppColors.primary
                              : AppColors.muted,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _dipilih.isEmpty
                                    ? 'Klik untuk memilih pinjaman...'
                                    : '${_dipilih.length} Pinjaman Terpilih',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: _dipilih.isNotEmpty
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: _dipilih.isNotEmpty
                                      ? AppColors.primaryDark
                                      : AppColors.muted,
                                ),
                              ),
                              if (_dipilih.isNotEmpty)
                                Text(
                                  'Total Pinjaman: ${rupiah(_totalPinjamanTerpilih)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down_rounded,
                          color: _dipilih.isNotEmpty
                              ? AppColors.primary
                              : AppColors.muted,
                          size: 28,
                        ),
                      ]),
                    ),
                  ),

                  // DAFTAR PINJAMAN TERPILIH (List ke bawah yang sudah dicentang. Jika di-uncheck, langsung hilang dari list)
                  if (_dipilih.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Column(
                      children: [
                        for (final id in _dipilih)
                          Builder(builder: (c) {
                            final p = _pinjaman.firstWhere(
                              (item) => item.id == id,
                              orElse: () => Pinjaman(
                                id: id,
                                nama: '',
                                jumlah: 0,
                                status: '',
                                createdAt: DateTime.now(),
                              ),
                            );
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FDFB),
                                borderRadius: BorderRadius.circular(14),
                                border:
                                    Border.all(color: const Color(0xFFA5D6A7)),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: .02),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Avatar(p.nama, size: 36),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.nama,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: AppColors.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: [
                                            Text(
                                              rupiah(p.jumlah),
                                              style: const TextStyle(
                                                color: AppColors.primary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Row(
                                              children: [
                                                const Icon(
                                                    Icons
                                                        .calendar_today_rounded,
                                                    size: 11,
                                                    color: AppColors.muted),
                                                const SizedBox(width: 3),
                                                Text(
                                                  tanggal(p.createdAt),
                                                  style: const TextStyle(
                                                    color: AppColors.muted,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Checkbox yang sudah dicentang. Jika di-uncheck, otomatis hilang dari list
                                  Checkbox(
                                    value: true,
                                    activeColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (_) {
                                      setState(() {
                                        _dipilih.remove(p.id);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ],

                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _summary() => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .06),
                blurRadius: 20,
                offset: const Offset(0, -4)),
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            const Text('Total',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const Spacer(),
            Text(rupiah(_total),
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 20)),
          ]),
          if (_dipilih.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(children: [
              const Text('Total Pinjaman Tertaut',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const Spacer(),
              Text(rupiah(_totalPinjamanTerpilih),
                  style: const TextStyle(
                      color: Color(0xFF047857),
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
            ]),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _saving ? null : _simpan,
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : const Text('Simpan'),
          ),
        ]),
      );
}
