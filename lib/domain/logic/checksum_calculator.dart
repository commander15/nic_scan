class ChecksumCalculator {
  static const _weights = [7, 3, 1];

  /// Calculates the check digit for a given MRZ data string.
  /// Letters A-Z map to 10-35. < maps to 0. Digits keep their value.
  static int calculate(String data) {
    var sum = 0;
    for (var i = 0; i < data.length; i++) {
      final char = data[i];
      final weight = _weights[i % 3];
      sum += _getValue(char) * weight;
    }
    return sum % 10;
  }

  static int _getValue(String char) {
    if (RegExp(r'[0-9]').hasMatch(char)) {
      return int.parse(char);
    }
    if (RegExp(r'[A-Z]').hasMatch(char)) {
      return char.codeUnitAt(0) - 'A'.codeUnitAt(0) + 10;
    }
    if (char == '<') {
      return 0;
    }
    return 0; // Should not happen if normalized
  }

  /// Validates a specific field against its check digit.
  static bool validate(String data, String checkDigit) {
    try {
      final calculated = calculate(data);
      final expected = int.parse(checkDigit);
      return calculated == expected;
    } catch (e) {
      return false;
    }
  }
}
