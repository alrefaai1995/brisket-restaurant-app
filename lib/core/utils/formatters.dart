/// أدوات تنسيق العملة (الدينار الليبي) والأوقات باللغة العربية.
String formatLyd(double amount) {
  final isWhole = amount == amount.roundToDouble();
  final formatted = isWhole ? amount.toStringAsFixed(0) : amount.toStringAsFixed(2);
  return '$formatted د.ل';
}

String formatTimeHm(DateTime dt) {
  final hh = dt.hour.toString().padLeft(2, '0');
  final mm = dt.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

String formatDateYmd(DateTime dt) {
  final y = dt.year.toString();
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '$y/$m/$d';
}

String formatElapsedArabic(DateTime since) {
  final diff = DateTime.now().difference(since);
  final mins = diff.inMinutes;
  if (mins <= 0) return 'الآن';
  if (mins == 1) return 'منذ دقيقة';
  if (mins < 60) return 'منذ $mins د';
  final hrs = diff.inHours;
  final rem = mins % 60;
  return 'منذ $hrs س $rem د';
}

String formatDurationHours(Duration duration) {
  final hrs = duration.inHours;
  final mins = duration.inMinutes % 60;
  return '$hrs س $mins د';
}
