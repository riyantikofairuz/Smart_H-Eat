class RestockLogModel {
  final int restockLogId;
  final int menuId;
  final String menuName;
  final int operatorId;
  final String operatorName;
  final int qtyAdded;
  final int stockBefore;
  final int stockAfter;
  final String note;
  final DateTime createdAt;

  RestockLogModel({
    required this.restockLogId,
    required this.menuId,
    required this.menuName,
    required this.operatorId,
    required this.operatorName,
    required this.qtyAdded,
    required this.stockBefore,
    required this.stockAfter,
    this.note = 'Restock rutin',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory RestockLogModel.fromJson(Map<String, dynamic> json) {
    final createdRaw = json['created_at'] as String?;
    return RestockLogModel(
      restockLogId:
          ((json['restock_log_id'] ?? json['id']) as num?)?.toInt() ?? 0,
      menuId: (json['menu_id'] as num?)?.toInt() ?? 0,
      menuName: (json['menu_name'] as String?) ?? '',
      operatorId: (json['operator_id'] as num?)?.toInt() ?? 0,
      operatorName: (json['operator_name'] as String?) ?? 'Operator',
      qtyAdded: (json['qty_added'] as num?)?.toInt() ?? 0,
      stockBefore: (json['stock_before'] as num?)?.toInt() ?? 0,
      stockAfter: (json['stock_after'] as num?)?.toInt() ?? 0,
      note: (json['note'] as String?) ?? '',
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
    );
  }
}
