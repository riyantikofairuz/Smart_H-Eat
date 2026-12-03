class CustomerVariationOption {
  final int id;
  final String name;
  final int extraPrice;

  const CustomerVariationOption({
    required this.id,
    required this.name,
    required this.extraPrice,
  });

  String get formattedExtraPrice {
    if (extraPrice <= 0) return 'Gratis';
    final s = extraPrice.toString();
    final buf = StringBuffer();
    int count = 0;
    for (int i = s.length - 1; i >= 0; i--) {
      buf.write(s[i]);
      count++;
      if (count % 3 == 0 && i != 0) buf.write('.');
    }
    return '+Rp ${buf.toString().split('').reversed.join('')}';
  }

  factory CustomerVariationOption.fromJson(Map<String, dynamic> json) {
    return CustomerVariationOption(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      extraPrice: (json['extra_price'] as num?)?.toInt() ?? 0,
    );
  }
}

class CustomerVariationGroup {
  final int id;
  final String name;
  final bool isRequired;
  final List<CustomerVariationOption> options;

  const CustomerVariationGroup({
    required this.id,
    required this.name,
    required this.isRequired,
    required this.options,
  });

  factory CustomerVariationGroup.fromJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List<dynamic>?) ?? const [];
    return CustomerVariationGroup(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      isRequired: (json['is_required'] as bool?) ?? false,
      options: rawOptions
          .whereType<Map<String, dynamic>>()
          .map(CustomerVariationOption.fromJson)
          .toList(),
    );
  }
}
