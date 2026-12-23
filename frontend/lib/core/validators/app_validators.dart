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

  static final RegExp _usernameRegex = RegExp(r'^[a-z0-9][a-z0-9._-]{2,29}$');

  static String? staffUsername(String? value) {
    final req = required(value, label: 'Username');
    if (req != null) return req;
    if (!_usernameRegex.hasMatch(value!.trim().toLowerCase())) {
      return 'Use 3-30 lowercase letters, numbers, dot, dash or underscore';
    }
    return null;
  }

  static String? usernameOrEmail(String? value) {
    final req = required(value, label: 'Email or username');
    if (req != null) return req;
    final text = value!.trim().toLowerCase();
    if (text.contains('@')) {
      return _emailRegex.hasMatch(text) ? null : 'Enter a valid email address';
    }
    return _usernameRegex.hasMatch(text) ? null : 'Enter a valid username';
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

  static final RegExp _strongPasswordRegex = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{10,64}$',
  );

  static String? newPassword(String? value) {
    final req = required(value, label: 'New password');
    if (req != null) return req;
    if (!_strongPasswordRegex.hasMatch(value!)) {
      return 'Use 10-64 characters with upper and lower case letters, '
          'a number and a symbol';
    }
    return null;
  }

  static final RegExp _moneyRegex = RegExp(r'^\d{1,7}(\.\d{1,2})?$');
  static final RegExp _quantityRegex = RegExp(r'^\d{1,6}(\.\d{1,3})?$');

  static String? positivePrice(String? value, {String label = 'Price'}) {
    final req = required(value, label: label);
    if (req != null) return req;
    final text = value!.trim();
    if (!_moneyRegex.hasMatch(text)) {
      return 'Enter a valid amount with up to 2 decimals';
    }
    if (double.parse(text) <= 0) {
      return '$label must be greater than 0';
    }
    return null;
  }

  static String? offerPrice(String? value, String sellingPriceRaw) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    final text = value.trim();
    if (!_moneyRegex.hasMatch(text)) {
      return 'Enter a valid amount with up to 2 decimals';
    }
    final offer = double.parse(text);
    if (offer <= 0) {
      return 'Offer price must be greater than 0';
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
    if (!_quantityRegex.hasMatch(value!.trim())) {
      return 'Enter a valid quantity with up to 3 decimals';
    }
    return null;
  }

  static String? latitude(String? value) {
    final req = required(value, label: 'Latitude');
    if (req != null) return req;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < -90 || parsed > 90) {
      return 'Enter latitude between -90 and 90';
    }
    return null;
  }

  static String? longitude(String? value) {
    final req = required(value, label: 'Longitude');
    if (req != null) return req;
    final parsed = double.tryParse(value!.trim());
    if (parsed == null || parsed < -180 || parsed > 180) {
      return 'Enter longitude between -180 and 180';
    }
    return null;
  }
}
