class AppValidators {
  AppValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9]{10,15}$');

  static String? required(String? value, {String label = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? minLength(
    String? value,
    int min, {
    String label = 'This field',
  }) {
    final req = required(value, label: label);
    if (req != null) return req;
    if (value!.trim().length < min) {
      return '$label must be at least $min characters';
    }
    return null;
  }

  static String? email(String? value) {
    final req = required(value, label: 'Email');
    if (req != null) return req;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? usernameOrEmail(String? value) {
    final req = required(value, label: 'Username or email');
    if (req != null) return req;
    final trimmed = value!.trim().toLowerCase();
    if (trimmed == 'admin') return null;
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email or username';
    }
    return null;
  }

  static String? phone(String? value) {
    final req = required(value, label: 'Mobile number');
    if (req != null) return req;
    final cleaned = value!.replaceAll(RegExp(r'[\s-]'), '').trim();
    if (!_phoneRegex.hasMatch(cleaned)) {
      return 'Enter a valid 10 to 15 digit mobile number';
    }
    return null;
  }

  static String? password(String? value) {
    final req = required(value, label: 'Password');
    if (req != null) return req;
    if (value!.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  static String? positivePrice(String? value, {String label = 'Price'}) {
    final req = required(value, label: label);
    if (req != null) return req;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed <= 0) {
      return '$label must be greater than 0';
    }
    return null;
  }

  static String? offerPrice(String? value, String sellingPriceRaw) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final offer = double.tryParse(value.trim());
    if (offer == null || offer < 0) {
      return 'Offer price must be a valid non-negative amount';
    }
    final selling = double.tryParse(sellingPriceRaw.trim());
    if (selling != null && offer > selling) {
      return 'Offer price cannot exceed selling price';
    }
    return null;
  }

  static String? nonNegativeQuantity(String? value) {
    final req = required(value, label: 'Quantity');
    if (req != null) return req;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < 0) {
      return 'Quantity cannot be negative';
    }
    return null;
  }
}
