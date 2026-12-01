/// Formatting utilities for Indian Rupee (INR) prices and relative timestamps.
abstract final class AppFormatters {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// Formats [amount] using Indian numbering groups (`₹1,250`, `₹1,25,000`).
  static String inr(num amount, {bool showDecimals = false}) {
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final fixed = showDecimals
        ? absAmount.toStringAsFixed(2)
        : absAmount.round().toString();
    final parts = fixed.split('.');
    final intPart = parts[0];
    final grouped = _formatIndianDigits(intPart);
    final decimalPart = parts.length > 1 ? '.${parts[1]}' : '';
    final sign = isNegative ? '-' : '';
    return '$sign\u20B9$grouped$decimalPart';
  }

  /// Formats [amount] in INR, or returns `'Free'` when [amount] <= 0.
  static String inrOrFree(num amount) {
    if (amount <= 0) return 'Free';
    return inr(amount);
  }

  /// Formats [dateTime] relative to [now] (e.g. `'Just now'`, `'5m ago'`, `'2d ago'`).
  static String relativeTime(DateTime dateTime, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(dateTime);
    if (diff.isNegative || diff.inSeconds < 60) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return 'Yesterday';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    final month = _months[dateTime.month - 1];
    if (dateTime.year == reference.year) {
      return '${dateTime.day} $month';
    }
    return '${dateTime.day} $month ${dateTime.year}';
  }

  /// Formats [dateTime] as `'12 Nov 2026'`.
  static String shortDate(DateTime dateTime) {
    final month = _months[dateTime.month - 1];
    return '${dateTime.day} $month ${dateTime.year}';
  }

  /// Formats counts compactly (`1200` -> `'1.2k'`).
  static String compactCount(int count) {
    if (count >= 100000) {
      final lakhs = (count / 100000).toStringAsFixed(1);
      return '${lakhs.endsWith('.0') ? lakhs.substring(0, lakhs.length - 2) : lakhs}L';
    }
    if (count >= 1000) {
      final k = (count / 1000).toStringAsFixed(1);
      return '${k.endsWith('.0') ? k.substring(0, k.length - 2) : k}k';
    }
    return '$count';
  }

  static String _formatIndianDigits(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final remaining = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < remaining.length; i++) {
      if (i > 0 && (remaining.length - i).isEven) {
        buffer.write(',');
      }
      buffer.write(remaining[i]);
    }
    return '${buffer.toString()},$lastThree';
  }
}
