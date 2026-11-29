class Money {
  static const currencies = {
    'HUF': 2,
    'EUR': 2,
    'USD': 2,
    'GBP': 2,
    'CHF': 2,
    'JPY': 0,
    'KWD': 3,
  };
  static int parse(String input, String currency) {
    final digits = currencies[currency]!;
    final match = RegExp(r'^(-?)([0-9]+)(?:[.,]([0-9]+))?$')
        .firstMatch(input.trim());
    if (match == null) throw const FormatException('Érvénytelen összeg.');
    final fraction = match.group(3) ?? '';
    if (fraction.length > digits) {
      throw const FormatException('Túl sok tizedesjegy.');
    }
    final value = BigInt.parse(
      match.group(2)! + fraction.padRight(digits, '0'),
    );
    if (value > BigInt.from(9000000000000000)) {
      throw const FormatException('Túl nagy összeg.');
    }
    return value.toInt() * (match.group(1) == '-' ? -1 : 1);
  }

  // Display only: keep the editable format unchanged for Money.parse.
  static String display(int minor, String currency) {
    final parts = format(minor, currency).split(',');
    final whole = parts.first;
    final grouped = whole.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ' ',
    );
    final fraction = parts.length > 1 && (currency != 'HUF' || parts[1] != '00')
        ? ',${parts[1]}'
        : '';
    return '$grouped$fraction ${currency == 'HUF' ? 'Ft' : currency}';
  }

  static String format(int minor, String currency) {
    final digits = currencies[currency]!;
    final raw = minor.abs().toString().padLeft(digits + 1, '0');
    final value = digits == 0
        ? raw
        : '${raw.substring(0, raw.length - digits)},${raw.substring(raw.length - digits)}';
    return '${minor < 0 ? '-' : ''}$value';
  }
}
