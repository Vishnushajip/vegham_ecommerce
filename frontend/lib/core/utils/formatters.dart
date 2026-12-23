import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final DateFormat _dateTime = DateFormat('d MMM yyyy, h:mm a');
  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _time = DateFormat('h:mm a');
  static final DateFormat _longDate = DateFormat('EEEE, d MMMM');
  static final NumberFormat _compact = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static String price(num value) {
    if (value == value.roundToDouble()) {
      return '₹${_grouped(value.toInt())}';
    }
    return '₹${value.toStringAsFixed(2)}';
  }

  static String compactPrice(num value) {
    if (value.abs() < 1000) return price(value);
    return _compact.format(value);
  }

  static String count(num value) => _grouped(value.round());

  static String _grouped(int value) {
    return NumberFormat.decimalPattern('en_IN').format(value);
  }

  static String quantity(num value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    final formatted = value.toStringAsFixed(2);
    return formatted.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static String dateTime(DateTime? value) =>
      value == null ? '—' : _dateTime.format(value);

  static String date(DateTime? value) =>
      value == null ? '—' : _date.format(value);

  static String time(DateTime? value) =>
      value == null ? '—' : _time.format(value);

  static String longDate(DateTime value) => _longDate.format(value);

  static String countdown(Duration value) {
    final clamped = value.isNegative ? Duration.zero : value;
    final minutes = clamped.inMinutes.toString().padLeft(2, '0');
    final seconds = (clamped.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  static String relative(DateTime? value, {DateTime? now}) {
    if (value == null) return '—';
    final diff = (now ?? DateTime.now()).difference(value);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return date(value);
  }

  static String initials(String name, {String fallback = ''}) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      final source = fallback.trim();
      return source.isEmpty ? 'U' : source[0].toUpperCase();
    }
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String percentChange(double? value) {
    if (value == null) return 'New';
    final sign = value >= 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(1)}%';
  }
}
