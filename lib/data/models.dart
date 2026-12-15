/// Domain models for Restaurant POS. Every model is immutable and serialises to JSON
/// so the whole application state can be persisted in a single document.
library;

enum PaymentMethod { cash, instapay }

extension PaymentMethodX on PaymentMethod {
  String get label => this == PaymentMethod.cash ? 'كاش' : 'إنستاباي';
  String get storageKey => name;
  static PaymentMethod fromKey(String? key) =>
      key == PaymentMethod.instapay.name ? PaymentMethod.instapay : PaymentMethod.cash;
}

enum OrderType { dineIn, takeaway, delivery }

extension OrderTypeX on OrderType {
  String get label => switch (this) {
        OrderType.dineIn => 'صالة',
        OrderType.takeaway => 'تيك أواي',
        OrderType.delivery => 'دليفري',
      };
  static OrderType fromKey(String? key) => OrderType.values.firstWhere(
        (value) => value.name == key,
        orElse: () => OrderType.takeaway,
      );
}

enum DiscountKind { none, percent, fixed, promo }

extension DiscountKindX on DiscountKind {
  String get label => switch (this) {
        DiscountKind.none => 'بدون خصم',
        DiscountKind.percent => 'نسبة %',
        DiscountKind.fixed => 'مبلغ ثابت',
        DiscountKind.promo => 'كود خصم',
      };
  static DiscountKind fromKey(String? key) => DiscountKind.values.firstWhere(
        (value) => value.name == key,
        orElse: () => DiscountKind.none,
      );
}

class MenuCategory {
  const MenuCategory({required this.id, required this.name, this.sortOrder = 0});

  final String id;
  final String name;
  final int sortOrder;

  MenuCategory copyWith({String? name, int? sortOrder}) => MenuCategory(
        id: id,
        name: name ?? this.name,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'sortOrder': sortOrder};

  static MenuCategory fromJson(Map<String, dynamic> json) => MenuCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    this.available = true,
    this.description = '',
  });

  final String id;
  final String categoryId;
  final String name;
  final int price;
  final bool available;
  final String description;

  MenuItem copyWith({
    String? categoryId,
    String? name,
    int? price,
    bool? available,
    String? description,
  }) =>
      MenuItem(
        id: id,
        categoryId: categoryId ?? this.categoryId,
        name: name ?? this.name,
        price: price ?? this.price,
        available: available ?? this.available,
        description: description ?? this.description,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'categoryId': categoryId,
        'name': name,
        'price': price,
        'available': available,
        'description': description,
      };

  static MenuItem fromJson(Map<String, dynamic> json) => MenuItem(
        id: json['id'] as String,
        categoryId: json['categoryId'] as String,
        name: json['name'] as String,
        price: (json['price'] as num).toInt(),
        available: json['available'] as bool? ?? true,
        description: json['description'] as String? ?? '',
      );
}

class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.name,
    required this.fee,
    required this.etaMinutes,
  });

  final String id;
  final String name;
  final int fee;
  final int etaMinutes;

  DeliveryZone copyWith({String? name, int? fee, int? etaMinutes}) => DeliveryZone(
        id: id,
        name: name ?? this.name,
        fee: fee ?? this.fee,
        etaMinutes: etaMinutes ?? this.etaMinutes,
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'fee': fee, 'etaMinutes': etaMinutes};

  static DeliveryZone fromJson(Map<String, dynamic> json) => DeliveryZone(
        id: json['id'] as String,
        name: json['name'] as String,
        fee: (json['fee'] as num).toInt(),
        etaMinutes: (json['etaMinutes'] as num).toInt(),
      );
}

class PromoCode {
  const PromoCode({
    required this.code,
    required this.kind,
    required this.value,
    this.active = true,
  });

  final String code;
  final DiscountKind kind;
  final int value;
  final bool active;

  String get description => kind == DiscountKind.percent
      ? 'خصم $value%'
      : 'خصم ${(value / 100).toStringAsFixed(2)} ج.م';

  PromoCode copyWith({bool? active}) =>
      PromoCode(code: code, kind: kind, value: value, active: active ?? this.active);

  Map<String, dynamic> toJson() =>
      {'code': code, 'kind': kind.name, 'value': value, 'active': active};

  static PromoCode fromJson(Map<String, dynamic> json) => PromoCode(
        code: json['code'] as String,
        kind: DiscountKindX.fromKey(json['kind'] as String?),
        value: (json['value'] as num).toInt(),
        active: json['active'] as bool? ?? true,
      );
}

class OrderLine {
  const OrderLine({
    required this.itemId,
    required this.name,
    required this.unitPrice,
    required this.quantity,
  });

  final String itemId;
  final String name;
  final int unitPrice;
  final int quantity;

  int get total => unitPrice * quantity;

  OrderLine copyWith({int? quantity}) => OrderLine(
        itemId: itemId,
        name: name,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
      );

  Map<String, dynamic> toJson() =>
      {'itemId': itemId, 'name': name, 'unitPrice': unitPrice, 'quantity': quantity};

  static OrderLine fromJson(Map<String, dynamic> json) => OrderLine(
        itemId: json['itemId'] as String,
        name: json['name'] as String,
        unitPrice: (json['unitPrice'] as num).toInt(),
        quantity: (json['quantity'] as num).toInt(),
      );
}

class Order {
  const Order({
    required this.id,
    required this.number,
    required this.lines,
    required this.type,
    required this.subtotal,
    required this.discountKind,
    required this.discountValue,
    required this.discountAmount,
    required this.deliveryFee,
    required this.total,
    required this.method,
    required this.paidAmount,
    required this.changeDue,
    required this.createdAt,
    required this.cashierName,
    this.discountLabel = '',
    this.zoneId,
    this.zoneName = '',
    this.note = '',
    this.settled = true,
  });

  final String id;
  final int number;
  final List<OrderLine> lines;
  final OrderType type;
  final int subtotal;
  final DiscountKind discountKind;
  final int discountValue;
  final int discountAmount;
  final String discountLabel;
  final int deliveryFee;
  final int total;
  final PaymentMethod method;
  final int paidAmount;
  final int changeDue;
  final DateTime createdAt;
  final String cashierName;
  final String? zoneId;
  final String zoneName;
  final String note;
  final bool settled;

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  Order copyWith({bool? settled}) => Order(
        id: id,
        number: number,
        lines: lines,
        type: type,
        subtotal: subtotal,
        discountKind: discountKind,
        discountValue: discountValue,
        discountAmount: discountAmount,
        discountLabel: discountLabel,
        deliveryFee: deliveryFee,
        total: total,
        method: method,
        paidAmount: paidAmount,
        changeDue: changeDue,
        createdAt: createdAt,
        cashierName: cashierName,
        zoneId: zoneId,
        zoneName: zoneName,
        note: note,
        settled: settled ?? this.settled,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'lines': lines.map((line) => line.toJson()).toList(),
        'type': type.name,
        'subtotal': subtotal,
        'discountKind': discountKind.name,
        'discountValue': discountValue,
        'discountAmount': discountAmount,
        'discountLabel': discountLabel,
        'deliveryFee': deliveryFee,
        'total': total,
        'method': method.name,
        'paidAmount': paidAmount,
        'changeDue': changeDue,
        'createdAt': createdAt.toIso8601String(),
        'cashierName': cashierName,
        'zoneId': zoneId,
        'zoneName': zoneName,
        'note': note,
        'settled': settled,
      };

  static Order fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        number: (json['number'] as num).toInt(),
        lines: (json['lines'] as List<dynamic>)
            .map((raw) => OrderLine.fromJson(raw as Map<String, dynamic>))
            .toList(),
        type: OrderTypeX.fromKey(json['type'] as String?),
        subtotal: (json['subtotal'] as num).toInt(),
        discountKind: DiscountKindX.fromKey(json['discountKind'] as String?),
        discountValue: (json['discountValue'] as num?)?.toInt() ?? 0,
        discountAmount: (json['discountAmount'] as num?)?.toInt() ?? 0,
        discountLabel: json['discountLabel'] as String? ?? '',
        deliveryFee: (json['deliveryFee'] as num?)?.toInt() ?? 0,
        total: (json['total'] as num).toInt(),
        method: PaymentMethodX.fromKey(json['method'] as String?),
        paidAmount: (json['paidAmount'] as num?)?.toInt() ?? 0,
        changeDue: (json['changeDue'] as num?)?.toInt() ?? 0,
        createdAt: DateTime.parse(json['createdAt'] as String),
        cashierName: json['cashierName'] as String? ?? '',
        zoneId: json['zoneId'] as String?,
        zoneName: json['zoneName'] as String? ?? '',
        note: json['note'] as String? ?? '',
        settled: json['settled'] as bool? ?? true,
      );
}

class ShiftRecord {
  const ShiftRecord({
    required this.index,
    required this.closedAt,
    required this.orderCount,
    required this.gross,
    required this.discounts,
    required this.deliveryFees,
    required this.net,
    required this.byMethod,
    required this.itemCount,
  });

  final int index;
  final DateTime closedAt;
  final int orderCount;
  final int gross;
  final int discounts;
  final int deliveryFees;
  final int net;
  final Map<PaymentMethod, int> byMethod;
  final int itemCount;

  Map<String, dynamic> toJson() => {
        'index': index,
        'closedAt': closedAt.toIso8601String(),
        'orderCount': orderCount,
        'gross': gross,
        'discounts': discounts,
        'deliveryFees': deliveryFees,
        'net': net,
        'byMethod': byMethod.map((key, value) => MapEntry(key.name, value)),
        'itemCount': itemCount,
      };

  static ShiftRecord fromJson(Map<String, dynamic> json) => ShiftRecord(
        index: (json['index'] as num).toInt(),
        closedAt: DateTime.parse(json['closedAt'] as String),
        orderCount: (json['orderCount'] as num).toInt(),
        gross: (json['gross'] as num).toInt(),
        discounts: (json['discounts'] as num).toInt(),
        deliveryFees: (json['deliveryFees'] as num).toInt(),
        net: (json['net'] as num).toInt(),
        byMethod: (json['byMethod'] as Map<String, dynamic>).map(
          (key, value) => MapEntry(PaymentMethodX.fromKey(key), (value as num).toInt()),
        ),
        itemCount: (json['itemCount'] as num).toInt(),
      );
}
