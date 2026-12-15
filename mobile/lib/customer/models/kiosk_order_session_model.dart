class KioskOrderSession {
  final int orderId;
  final String orderCode;
  final int? menuId;
  final String? menuName;
  final String? queueNumber;
  final int totalAmount;
  final String status;
  final DateTime? expiredAt;
  final int remainingSeconds;
  final String? qrUrl;
  final String? qrString;
  final String? gatewayOrderId;

  const KioskOrderSession({
    required this.orderId,
    required this.orderCode,
    this.menuId,
    this.menuName,
    this.queueNumber,
    required this.totalAmount,
    required this.status,
    this.expiredAt,
    required this.remainingSeconds,
    this.qrUrl,
    this.qrString,
    this.gatewayOrderId,
  });

  factory KioskOrderSession.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'] as Map<String, dynamic>?;
    final expiredRaw = json['expired_at'] as String?;

    return KioskOrderSession(
      orderId: (json['order_id'] as num?)?.toInt() ?? 0,
      orderCode: (json['order_code'] as String?) ?? '',
      menuId: (json['menu_id'] as num?)?.toInt(),
      menuName: json['menu_name'] as String?,
      queueNumber: json['queue_number'] as String?,
      totalAmount: (json['total_amount'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? 'pending',
      expiredAt: expiredRaw != null ? DateTime.tryParse(expiredRaw) : null,
      remainingSeconds: (json['remaining_seconds'] as num?)?.toInt() ?? 0,
      qrUrl: payment?['qr_url'] as String?,
      qrString: payment?['qr_string'] as String?,
      gatewayOrderId: payment?['gateway_order_id'] as String?,
    );
  }
}
