import 'package:flutter/material.dart';
import '../core/api.dart';
import '../theme.dart';
import '../widgets/common.dart';

Future<void> showUbahKodeDialog(BuildContext context) async {
  final lama = TextEditingController();
  final baru = TextEditingController();
  final konf = TextEditingController();
  final form = GlobalKey<FormState>();

  String kodeSaatIni = '...';
  try {
    kodeSaatIni = await Api.ambilKodeUnik();
    lama.text = kodeSaatIni; // Terisi otomatis
  } catch (_) {}

  if (!context.mounted) return;

  await showDialog(
    context: context,
    builder: (c) => StatefulBuilder(builder: (c, setDialog) {
      return Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Icon(Icons.settings_suggest_rounded,
                        color: AppColors.primary, size: 24),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('Ubah Kode Unik',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 18)),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.pop(c),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close_rounded,
                            color: AppColors.muted, size: 20),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: .2)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.vpn_key_rounded,
                            color: AppColors.primary, size: 18),
                        const SizedBox(width: 8),
                        const Text('Kode saat ini: ',
                            style: TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                        Text(kodeSaatIni,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: lama,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      labelText: 'Kode Unik Saat Ini',
                      prefixIcon: Icon(Icons.lock_open_rounded, size: 20),
                    ),
                    validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: baru,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      labelText: 'Kode Unik Baru',
                      prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                    ),
                    validator: (v) =>
                        (v?.length ?? 0) < 4 ? 'Minimal 4 karakter' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: konf,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      labelText: 'Konfirmasi Kode Baru',
                      prefixIcon: Icon(Icons.check_rounded, size: 20),
                    ),
                    validator: (v) => v != baru.text ? 'Kode tidak cocok' : null,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          minimumSize: const Size(110, 42),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          if (!form.currentState!.validate()) return;
                          try {
                            await Api.ubahKodeUnik(lama.text, baru.text);
                            if (c.mounted) {
                              Navigator.pop(c);
                              toast(context, 'Kode unik berhasil diubah',
                                  title: 'Berhasil');
                            }
                          } catch (e) {
                            if (c.mounted) toast(c, '$e', error: true);
                          }
                        },
                        child: const Text('Simpan'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }),
  );
}
