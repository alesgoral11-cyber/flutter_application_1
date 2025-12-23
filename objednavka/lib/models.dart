// lib/models.dart
// POZOR: parseHexColor TU UŽ NIE JE, aby nebol konflikt s theme.dart

enum OrderStatus { pending, done, cancelled, noShow }

OrderStatus parseOrderStatus(String? s) {
  final v = (s ?? '').toLowerCase().trim();
  switch (v) {
    case 'done':
    case 'completed':
    case 'vybavene':
    case 'vybavené':
      return OrderStatus.done;

    case 'cancelled':
    case 'canceled':
    case 'zrusene':
    case 'zrušené':
      return OrderStatus.cancelled;

    case 'noshow':
    case 'no_show':
    case 'no-show':
    case 'nedosiel':
    case 'neprišiel':
    case 'neprisiel':
      return OrderStatus.noShow;

    default:
      return OrderStatus.pending;
  }
}

String orderStatusToString(OrderStatus s) {
  switch (s) {
    case OrderStatus.done:
      return 'done';
    case OrderStatus.cancelled:
      return 'cancelled';
    case OrderStatus.noShow:
      return 'no_show'; // ✅ oprava
    case OrderStatus.pending:
    default:
      return 'pending';
  }
}


class Customer {
  final String id;
  final String name;
  final String phone;

  /// V tvojej appke sa používa "notes" (nie "note")
  final String notes;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.notes = '',
  });

  Customer copyWith({
    String? id,
    String? name,
    String? phone,
    String? notes,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      notes: notes ?? this.notes,
    );
  }

  factory Customer.fromMap(Map<String, dynamic> m) => Customer(
        id: (m['id'] ?? '').toString(),
        name: (m['name'] ?? '').toString(),
        phone: (m['phone'] ?? '').toString(),
        notes: (m['notes'] ?? m['note'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'notes': notes,
      };

  factory Customer.fromApiJson(Map<String, dynamic> j) => Customer(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        notes: (j['notes'] ?? j['note'] ?? '').toString(),
      );

  Map<String, dynamic> toApiJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'notes': notes,
      };
}

class OrderItem {
  final String id;
  final String customerName;
  final String phone;
  final DateTime dateTime;

  /// nechávam note ako String (prázdny = bez poznámky)
  final String note;

  /// DÔLEŽITÉ: nie je final, aby fungovalo order.status = newStatus;
  OrderStatus status;

  final String? customerId;

  OrderItem({
    required this.id,
    required this.customerName,
    required this.phone,
    required this.dateTime,
    this.note = '',
    this.status = OrderStatus.pending,
    this.customerId,
  });

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        id: (m['id'] ?? '').toString(),
        customerName: (m['customerName'] ?? m['customer_name'] ?? '').toString(),
        phone: (m['phone'] ?? '').toString(),
        dateTime: DateTime.tryParse((m['dateTime'] ?? m['date_time'] ?? '').toString()) ??
            DateTime.now(),
        note: (m['note'] ?? '').toString(),
        status: parseOrderStatus(m['status']?.toString()),
        customerId: m['customerId']?.toString() ?? m['customer_id']?.toString(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerName': customerName,
        'phone': phone,
        'dateTime': dateTime.toIso8601String(),
        'note': note,
        'status': orderStatusToString(status),
        'customerId': customerId,
      };

  /// Robustné parsovanie zo servera (u teba raz býva datetime, raz date_time…)
  factory OrderItem.fromApiJson(Map<String, dynamic> j) {
    final dtRaw = (j['datetime'] ?? j['date_time'] ?? j['dateTime'] ?? j['dateTimeIso'])
        ?.toString();

    DateTime dt = DateTime.now();
    if (dtRaw != null && dtRaw.isNotEmpty) {
      final asInt = int.tryParse(dtRaw);
      if (asInt != null) {
        dt = asInt > 2000000000
            ? DateTime.fromMillisecondsSinceEpoch(asInt)
            : DateTime.fromMillisecondsSinceEpoch(asInt * 1000);
      } else {
        dt = DateTime.parse(dtRaw);
      }
    }

    return OrderItem(
      id: (j['id'] ?? '').toString(),
      customerName: (j['customer_name'] ?? j['customerName'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      dateTime: dt,
      note: (j['note'] ?? '').toString(),
      status: parseOrderStatus(j['status']?.toString()),
      customerId: j['customer_id']?.toString(),
    );
  }

  Map<String, dynamic> toApiJson() => {
        'id': id,
        'customer_name': customerName,
        'phone': phone,
        'date_time': dateTime.toIso8601String(),
        'note': note,
        'status': orderStatusToString(status),
        'customer_id': customerId,
      };
}

/// Používaš to v Navigator.push<OrderWithCustomerResult>(...)
class OrderWithCustomerResult {
  final OrderItem order;
  final Customer? customer;

  const OrderWithCustomerResult({
    required this.order,
    this.customer,
  });
}
class AuthResult {
  final int userId;
  final String token;
  final String name;
  final String role;
  final String primaryColorHex;

  AuthResult({
    required this.userId,
    required this.token,
    required this.name,
    required this.role,
    required this.primaryColorHex,
  });

  factory AuthResult.fromJson(Map<String, dynamic> j) => AuthResult(
  userId: int.tryParse((j['user_id'] ?? j['userId'] ?? '').toString()) ?? 0, // ✅ oprava
  token: (j['token'] ?? '').toString(),
  name: (j['name'] ?? '').toString(),
  role: (j['role'] ?? '').toString(),
  primaryColorHex: (j['primaryColorHex'] ?? j['primary_color'] ?? '#6366F1').toString(),
);
}