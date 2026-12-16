class DeliveryAddress {
  const DeliveryAddress({
    required this.recipientName,
    required this.phone,
    required this.addressLine1,
    required this.addressLine2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
  });

  final String recipientName;
  final String phone;
  final String addressLine1;
  final String addressLine2;
  final String city;
  final String state;
  final String postalCode;
  final String country;

  Map<String, dynamic> toMap() => {
    'recipientName': recipientName.trim(),
    'phone': phone.trim(),
    'addressLine1': addressLine1.trim(),
    'addressLine2': addressLine2.trim(),
    'city': city.trim(),
    'state': state.trim(),
    'postalCode': postalCode.trim(),
    'country': country.trim(),
  };

  factory DeliveryAddress.fromMap(Map<String, dynamic> data) {
    String requiredString(String field) {
      final value = data[field];
      if (value is String) return value;
      throw FormatException('Delivery address field "$field" must be a string.');
    }

    return DeliveryAddress(
      recipientName: requiredString('recipientName'),
      phone: requiredString('phone'),
      addressLine1: requiredString('addressLine1'),
      addressLine2: requiredString('addressLine2'),
      city: requiredString('city'),
      state: requiredString('state'),
      postalCode: requiredString('postalCode'),
      country: requiredString('country'),
    );
  }

  static String? validationErrorFor(String field, String value) {
    final trimmed = value.trim();
    final (label, maxLength) = switch (field) {
      'recipientName' => ('Recipient name', 100),
      'phone' => ('Phone number', 32),
      'addressLine1' => ('Street address', 200),
      'addressLine2' => ('Address line 2', 200),
      'city' => ('City', 100),
      'state' => ('State or province', 100),
      'postalCode' => ('Postal code', 32),
      'country' => ('Country', 100),
      _ => throw ArgumentError.value(field, 'field', 'is not an address field'),
    };
    if (trimmed.isEmpty && field != 'addressLine2') {
      return '$label is required.';
    }
    if (trimmed.length > maxLength) {
      return '$label must be at most $maxLength characters.';
    }
    return null;
  }
}
