class MenuVariationOption {
  final int optionId;
  final int groupId;
  String name;
  double extraPrice;

  MenuVariationOption({
    required this.optionId,
    required this.groupId,
    required this.name,
    this.extraPrice = 0.0,
  });

  MenuVariationOption copyWith({
    int? optionId,
    int? groupId,
    String? name,
    double? extraPrice,
  }) {
    return MenuVariationOption(
      optionId: optionId ?? this.optionId,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      extraPrice: extraPrice ?? this.extraPrice,
    );
  }

  factory MenuVariationOption.fromJson(Map<String, dynamic> json) {
    return MenuVariationOption(
      optionId: ((json['option_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      groupId: (json['group_id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      extraPrice: (json['extra_price'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class MenuVariationGroup {
  final int groupId;
  final int menuId;
  String name;
  bool isRequired;
  List<MenuVariationOption> options;

  MenuVariationGroup({
    required this.groupId,
    required this.menuId,
    required this.name,
    this.isRequired = false,
    List<MenuVariationOption>? options,
  }) : options = options ?? [];

  MenuVariationGroup copyWith({
    int? groupId,
    int? menuId,
    String? name,
    bool? isRequired,
    List<MenuVariationOption>? options,
  }) {
    return MenuVariationGroup(
      groupId: groupId ?? this.groupId,
      menuId: menuId ?? this.menuId,
      name: name ?? this.name,
      isRequired: isRequired ?? this.isRequired,
      options: options ?? this.options.map((o) => o.copyWith()).toList(),
    );
  }

  factory MenuVariationGroup.fromJson(Map<String, dynamic> json) {
    final rawOpts = (json['options'] as List<dynamic>?) ?? const [];
    return MenuVariationGroup(
      groupId: ((json['group_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      menuId: (json['menu_id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      isRequired: (json['is_required'] as bool?) ?? false,
      options: rawOpts
          .whereType<Map<String, dynamic>>()
          .map(MenuVariationOption.fromJson)
          .toList(),
    );
  }
}
