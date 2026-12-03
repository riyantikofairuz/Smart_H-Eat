class OrderItemVariationModel {
  final int orderItemVariationId;
  final int orderItemId;
  final String groupName;
  final String optionName;
  final double extraPrice;

  OrderItemVariationModel({
    required this.orderItemVariationId,
    required this.orderItemId,
    required this.groupName,
    required this.optionName,
    this.extraPrice = 0.0,
  });

  factory OrderItemVariationModel.fromJson(Map<String, dynamic> json) {
    return OrderItemVariationModel(
      orderItemVariationId:
          ((json['order_item_variation_id'] ?? json['id']) as num?)?.toInt() ??
              0,
      orderItemId: (json['order_item_id'] as num?)?.toInt() ?? 0,
      groupName: (json['group_name'] as String?) ?? '',
      optionName: (json['option_name'] as String?) ?? '',
      extraPrice: (json['extra_price'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class OrderItemModel {
  final int orderItemId;
  final int orderId;
  final int menuId;
  final String menuName;
  final double price;
  final int qty;
  final double subtotal;
  final List<OrderItemVariationModel> variations;

  OrderItemModel({
    required this.orderItemId,
    required this.orderId,
    required this.menuId,
    required this.menuName,
    required this.price,
    required this.qty,
    required this.subtotal,
    List<OrderItemVariationModel>? variations,
  }) : variations = variations ?? [];

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final rawVars = (json['variations'] as List<dynamic>?) ?? const [];
    return OrderItemModel(
      orderItemId:
          ((json['order_item_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      orderId: (json['order_id'] as num?)?.toInt() ?? 0,
      menuId: (json['menu_id'] as num?)?.toInt() ?? 0,
      menuName: (json['menu_name'] as String?) ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      qty: (json['qty'] as num?)?.toInt() ?? 1,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      variations: rawVars
          .whereType<Map<String, dynamic>>()
          .map(OrderItemVariationModel.fromJson)
          .toList(),
    );
  }
}

class OrderModel {
  final int orderId;
  final String orderCode;
  final String queueNumber;
  final double totalAmount;
  String status;
  final DateTime paidAt;
  final DateTime? expiredAt;
  final List<OrderItemModel> items;

  OrderModel({
    required this.orderId,
    required this.orderCode,
    required this.queueNumber,
    required this.totalAmount,
    required this.status,
    required this.paidAt,
    this.expiredAt,
    List<OrderItemModel>? items,
  }) : items = items ?? [];

  OrderModel copyWith({
    int? orderId,
    String? orderCode,
    String? queueNumber,
    double? totalAmount,
    String? status,
    DateTime? paidAt,
    DateTime? expiredAt,
    List<OrderItemModel>? items,
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      orderCode: orderCode ?? this.orderCode,
      queueNumber: queueNumber ?? this.queueNumber,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      expiredAt: expiredAt ?? this.expiredAt,
      items: items ?? this.items,
    );
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final paidRaw = json['paid_at'] as String?;
    final expiredRaw = json['expired_at'] as String?;
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];

    return OrderModel(
      orderId: ((json['order_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      orderCode: (json['order_code'] as String?) ?? '',
      queueNumber: (json['queue_number'] as String?) ?? '-',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] as String?) ?? 'diproses',
      paidAt: paidRaw != null
          ? (DateTime.tryParse(paidRaw) ?? DateTime.now())
          : DateTime.now(),
      expiredAt: expiredRaw != null ? DateTime.tryParse(expiredRaw) : null,
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(OrderItemModel.fromJson)
          .toList(),
    );
  }
}
