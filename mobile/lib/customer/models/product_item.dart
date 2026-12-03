import 'customer_variation.dart';

class ProductItem {
  final String id;
  final int? menuId;
  final String name;
  final int price;
  final String category;
  final String imagePath;
  final String? description;
  final int? stock;
  final bool isAvailable;
  final List<CustomerVariationGroup> variationGroups;

  const ProductItem({
    required this.id,
    this.menuId,
    required this.name,
    required this.price,
    required this.category,
    required this.imagePath,
    this.description,
    this.stock,
    this.isAvailable = true,
    this.variationGroups = const [],
  });

  bool get isOutOfStock => !isAvailable || (stock != null && stock! <= 0);

  String get formattedPrice {
    final priceStr = price.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = priceStr.length - 1; i >= 0; i--) {
      buffer.write(priceStr[i]);
      count++;
      if (count % 3 == 0 && i != 0) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }

  factory ProductItem.fromApiJson(
    Map<String, dynamic> json, {
    required String categoryLabel,
  }) {
    final parsedId = (json['id'] as num).toInt();
    final parsedStock = (json['stock'] as num?)?.toInt() ?? 0;
    final rawGroups = (json['variation_groups'] as List<dynamic>?) ?? const [];

    return ProductItem(
      id: 'menu_$parsedId',
      menuId: parsedId,
      name: (json['name'] as String?) ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      category: categoryLabel,
      imagePath: (json['image_url'] as String?)?.isNotEmpty == true
          ? (json['image_url'] as String)
          : 'assets/images/products/mie_tarempa_kering.jpg',
      description: json['description'] as String?,
      stock: parsedStock,
      isAvailable: (json['is_available'] as bool?) ?? (parsedStock > 0),
      variationGroups: rawGroups
          .whereType<Map<String, dynamic>>()
          .map(CustomerVariationGroup.fromJson)
          .toList(),
    );
  }
}
