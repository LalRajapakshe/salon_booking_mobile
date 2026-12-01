class Validators {
  Validators._();

  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required.';
    }

    final regex = RegExp(
      r'^[\w-.]+@([\w-]+\.)+[\w-]{2,4}$',
    );

    if (!regex.hasMatch(value)) {
      return 'Enter a valid email address.';
    }

    return null;
  }

  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required.';
    }

    return _tenDigits(value);
  }

  /// Empty is allowed. A value that is present must be 10 digits.
  static String? optionalPhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    return _tenDigits(value);
  }

  static String? _tenDigits(String value) {
    final compact = value.trim().replaceAll(RegExp(r'[\s\-()]'), '');
    if (RegExp(r'^\d{10}$').hasMatch(compact)) {
      return null;
    }

    return 'Enter a valid phone number.';
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }

    if (value.length < 6) {
      return 'Password must contain at least 6 characters.';
    }

    return null;
  }

  static String? minLength(
    String? value,
    int length,
  ) {
    if (value == null || value.length < length) {
      return 'Minimum $length characters required.';
    }

    return null;
  }

  static String? maxLength(
    String? value,
    int length,
  ) {
    if (value != null && value.length > length) {
      return 'Maximum $length characters allowed.';
    }

    return null;
  }

  static String? number(String? value) {
    if (value == null || value.isEmpty) {
      return 'Value is required.';
    }

    if (num.tryParse(value) == null) {
      return 'Enter a valid number.';
    }

    return null;
  }

  static String? decimal(String? value) {
    if (value == null || value.isEmpty) {
      return 'Value is required.';
    }

    if (double.tryParse(value) == null) {
      return 'Enter a valid decimal number.';
    }

    return null;
  }
}