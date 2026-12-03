import 'topping_item.dart';

class CartItem {
  final String productId;
  final int? menuId;
  final String productName;
  final String productImagePath;
  final int basePrice;
  final int spiceExtraPrice;
  final int quantity;
  final String spiceLevel;
  final List<ToppingItem> selectedToppings;
  final List<int> variationOptionIds;
  final int? maxStock;

  const CartItem({
    required this.productId,
    this.menuId,
    required this.productName,
    required this.productImagePath,
    required this.basePrice,
    this.spiceExtraPrice = 0,
    required this.quantity,
    required this.spiceLevel,
    required this.selectedToppings,
    this.variationOptionIds = const [],
    this.maxStock,
  });

  int get toppingPricePerServing {
    return selectedToppings.fold(0, (sum, t) => sum + t.price);
  }

  int get pricePerServing => basePrice + spiceExtraPrice + toppingPricePerServing;

  int get totalPrice => pricePerServing * quantity;

  String get formattedTotalPrice {
    final val = totalPrice.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = val.length - 1; i >= 0; i--) {
      buffer.write(val[i]);
      count++;
      if (count % 3 == 0 && i != 0) buffer.write('.');
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }

  CartItem copyWith({
    String? productId,
    int? menuId,
    String? productName,
    String? productImagePath,
    int? basePrice,
    int? spiceExtraPrice,
    int? quantity,
    String? spiceLevel,
    List<ToppingItem>? selectedToppings,
    List<int>? variationOptionIds,
    int? maxStock,
  }) {
    return CartItem(
      productId: productId ?? this.productId,
      menuId: menuId ?? this.menuId,
      productName: productName ?? this.productName,
      productImagePath: productImagePath ?? this.productImagePath,
      basePrice: basePrice ?? this.basePrice,
      spiceExtraPrice: spiceExtraPrice ?? this.spiceExtraPrice,
      quantity: quantity ?? this.quantity,
      spiceLevel: spiceLevel ?? this.spiceLevel,
      selectedToppings: selectedToppings ?? this.selectedToppings,
      variationOptionIds: variationOptionIds ?? this.variationOptionIds,
      maxStock: maxStock ?? this.maxStock,
    );
  }

  bool isIdenticalConfiguration(CartItem other) {
    if (productId != other.productId) return false;
    if (spiceLevel != other.spiceLevel) return false;

    final thisToppingIds = selectedToppings.map((t) => t.id).toSet();
    final otherToppingIds = other.selectedToppings.map((t) => t.id).toSet();

    if (thisToppingIds.length != otherToppingIds.length) return false;
    return thisToppingIds.containsAll(otherToppingIds);
  }
}
