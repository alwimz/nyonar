String rupiah(num v) {
  final isNeg = v < 0;
  final intPart = v.toInt().abs().toString();
  final formatted = intPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
  return isNeg ? '- Rp $formatted' : 'Rp $formatted';
}

String angka(num v) {
  if (v == v.roundToDouble()) {
    return v.toInt().toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
  }
  final parts = v.toString().split('.');
  final left = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => '.');
  return '$left,${parts[1]}';
}

const _bulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String tanggal(DateTime d) {
  final local = d.toLocal();
  final b = _bulan[local.month - 1];
  final jam = local.hour.toString().padLeft(2, '0');
  final mnt = local.minute.toString().padLeft(2, '0');
  return '${local.day} $b ${local.year}, $jam:$mnt WIB';
}
