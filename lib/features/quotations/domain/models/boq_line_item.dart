/// Domain model representing an itemized Bill of Quantities (BOQ) line item.
/// Aligned with Shared API Contract v2.4 (GET /v1/quotations/{quotationId}/boq-lines).
///
/// NOTE on unpriced items:
/// An item with [amountMinorUnits] == null is explicitly UNPRICED (scope gap/allowance pending).
/// It must NEVER be defaulted to zero or assumed free.
class BoqLineItem {
  final String id;
  final String quotationId;
  final String title;
  final String description;
  final String category;
  final double? quantity;
  final String? unit;
  final int? unitPriceMinorUnits;
  final int? amountMinorUnits;
  final String? scopeNotes;
  final int orderIndex;

  const BoqLineItem({
    required this.id,
    required this.quotationId,
    required this.title,
    this.description = '',
    this.category = 'General',
    this.quantity,
    this.unit,
    this.unitPriceMinorUnits,
    this.amountMinorUnits,
    this.scopeNotes,
    this.orderIndex = 0,
  });

  /// True if contractor submitted this line without a pricing commitment.
  bool get isUnpriced => amountMinorUnits == null;

  /// Amount in full LKR (for display calculations if priced).
  double? get amountLkr =>
      amountMinorUnits != null ? amountMinorUnits! / 100.0 : null;

  /// Unit price in full LKR.
  double? get unitPriceLkr =>
      unitPriceMinorUnits != null ? unitPriceMinorUnits! / 100.0 : null;

  BoqLineItem copyWith({
    String? id,
    String? quotationId,
    String? title,
    String? description,
    String? category,
    double? quantity,
    String? unit,
    int? unitPriceMinorUnits,
    int? amountMinorUnits,
    String? scopeNotes,
    int? orderIndex,
  }) {
    return BoqLineItem(
      id: id ?? this.id,
      quotationId: quotationId ?? this.quotationId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitPriceMinorUnits: unitPriceMinorUnits ?? this.unitPriceMinorUnits,
      amountMinorUnits: amountMinorUnits ?? this.amountMinorUnits,
      scopeNotes: scopeNotes ?? this.scopeNotes,
      orderIndex: orderIndex ?? this.orderIndex,
    );
  }

  factory BoqLineItem.fromJson(Map<String, dynamic> json) {
    int? parseMinorUnits(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.round();
      return int.tryParse(value.toString());
    }

    double? parseQty(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    return BoqLineItem(
      id: json['id'] as String? ??
          json['lineItemId'] as String? ??
          json['lineId'] as String? ??
          '',
      quotationId: json['quotationId'] as String? ?? '',
      title: json['title'] as String? ??
          json['itemTitle'] as String? ??
          json['description'] as String? ??
          '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? json['itemCode'] as String? ?? 'General',
      quantity: parseQty(json['quantity'] ?? json['qty']),
      unit: json['unit'] as String?,
      unitPriceMinorUnits: parseMinorUnits(
        json['unitPriceMinorUnits'] ?? json['rateMinorUnits'],
      ),
      amountMinorUnits: parseMinorUnits(json['amountMinorUnits']),
      scopeNotes: json['scopeNotes'] as String? ?? json['notes'] as String?,
      orderIndex: (json['orderIndex'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'quotationId': quotationId,
      'title': title,
      'description': description,
      'category': category,
      'quantity': quantity,
      'unit': unit,
      'unitPriceMinorUnits': unitPriceMinorUnits,
      'amountMinorUnits': amountMinorUnits,
      'scopeNotes': scopeNotes,
      'orderIndex': orderIndex,
    };
  }
}
