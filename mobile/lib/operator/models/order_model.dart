class OrderModel {
  final int orderId;
  final String orderCode;
  final int menuId;
  final String menuName;
  final String queueNumber;
  final double totalAmount;
  String status;
  final DateTime paidAt;
  final DateTime? expiredAt;

  OrderModel({
    required this.orderId,
    required this.orderCode,
    this.menuId = 0,
    this.menuName = '',
    required this.queueNumber,
    required this.totalAmount,
    required this.status,
    required this.paidAt,
    this.expiredAt,
  });

  OrderModel copyWith({
    int? orderId,
    String? orderCode,
    int? menuId,
    String? menuName,
    String? queueNumber,
    double? totalAmount,
    String? status,
    DateTime? paidAt,
    DateTime? expiredAt,
  }) {
    return OrderModel(
      orderId: orderId ?? this.orderId,
      orderCode: orderCode ?? this.orderCode,
      menuId: menuId ?? this.menuId,
      menuName: menuName ?? this.menuName,
      queueNumber: queueNumber ?? this.queueNumber,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      paidAt: paidAt ?? this.paidAt,
      expiredAt: expiredAt ?? this.expiredAt,
    );
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final paidRaw = json['paid_at'] as String?;
    final expiredRaw = json['expired_at'] as String?;

    return OrderModel(
      orderId: ((json['order_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      orderCode: (json['order_code'] as String?) ?? '',
      menuId: (json['menu_id'] as num?)?.toInt() ?? 0,
      menuName: (json['menu_name'] as String?) ?? '',
      queueNumber: (json['queue_number'] as String?) ?? '-',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] as String?) ?? 'diproses',
      paidAt: paidRaw != null
          ? (DateTime.tryParse(paidRaw) ?? DateTime.now())
          : DateTime.now(),
      expiredAt: expiredRaw != null ? DateTime.tryParse(expiredRaw) : null,
    );
  }
}
