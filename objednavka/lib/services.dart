import 'dart:convert';
import 'package:flutter/material.dart'; // debugPrint
import 'package:http/http.dart' as http;

import 'models.dart';

/// ---------- AUTH – SLUŽBA ----------

class AuthService {
  static const String baseUrl = 'https://kadernictvozvolen.sk/api.php';

  Future<bool> ping() async {
    final uri = Uri.parse(baseUrl);
    final res = await http.get(uri).timeout(const Duration(seconds: 10));
    return res.statusCode == 200;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String primaryColorHex,
  }) async {
    final uri = Uri.parse('$baseUrl?action=register');

    final res = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'role': role,
        'primary_color': primaryColorHex,
      }),
    );

    if (res.statusCode != 200) return false;
    final data = jsonDecode(res.body);
    return data['success'] == true;
  }

  Future<AuthResult?> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('$baseUrl?action=login');

    final res = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body);

    if (data['success'] != true) return null;

    return AuthResult(
      userId: data['user_id'] is int
          ? data['user_id'] as int
          : int.tryParse(data['user_id'].toString()) ?? 0,
      token: (data['token'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      role: (data['role'] ?? '').toString(),
      primaryColorHex: (data['primary_color'] as String?) ?? '#6366F1',
    );
  }
}

/// ---------- ORDER SERVICE – API ----------

class OrderService {
  static const String baseUrl = AuthService.baseUrl;

  /// Mapovanie enum -> string pre API/DB (dôležité kvôli no_show)
  String _toApiStatus(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.done:
        return 'done';
      case OrderStatus.noShow:
        return 'no_show';
      case OrderStatus.cancelled:
        // ak v DB/API nemáš cancelled, necháme pending
        return 'pending';
    }
  }

  /// Načítanie objednávok z API: action=get_orders + user_id + token v URL
  Future<List<OrderItem>> fetchOrders({
    required int userId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl?action=get_orders&user_id=$userId&token=$token');

    final res = await http.get(
      uri,
      headers: const {'Content-Type': 'application/json'},
    );

    if (res.statusCode != 200) {
      throw Exception('Nepodarilo sa načítať objednávky zo servera.');
    }

    final data = jsonDecode(res.body);
    if (data['success'] != true) {
      throw Exception('Server vrátil chybu pri načítavaní objednávok: ${data['message'] ?? ''}');
    }

    final List list = data['orders'] as List? ?? [];
    return list
        .map((e) => OrderItem.fromApiJson(e as Map<String, dynamic>))
        .toList();
  }

  /// INSERT alebo UPDATE – podľa toho, či má objednávka číslo id
  Future<OrderItem> saveOrder({
    required OrderItem order,
    required int userId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl?action=save_order&user_id=$userId&token=$token');

    final intId = int.tryParse(order.id) ?? 0; // 0 = nová objednávka
    final intCustomerId = order.customerId != null ? int.tryParse(order.customerId!) : null;

    final body = {
      'id': intId,
      'customer_id': intCustomerId,
      'customer_name': order.customerName,
      'phone': order.phone,
      'datetime': order.dateTime.toIso8601String(),
      'note': order.note,
      'status': _toApiStatus(order.status),
    };

    final res = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    debugPrint('save_order status: ${res.statusCode}, body: ${res.body}');

    if (res.statusCode != 200) {
      throw Exception('Nepodarilo sa uložiť objednávku na server.');
    }

    final data = jsonDecode(res.body);
    if (data['success'] != true) {
      throw Exception('Server vrátil chybu pri ukladaní objednávky: ${data['message'] ?? ''}');
    }

    final newId = data['id'] != null ? data['id'].toString() : order.id;

    return OrderItem(
      id: newId,
      customerName: order.customerName,
      phone: order.phone,
      dateTime: order.dateTime,
      note: order.note,
      status: order.status,
      customerId: order.customerId,
    );
  }

  /// ❌ HARD DELETE – úplné vymazanie objednávky z databázy
  Future<bool> deleteOrder({
    required String orderId,
    required int userId,
    required String token,
  }) async {
    final intId = int.tryParse(orderId) ?? 0;
    if (intId == 0) {
      debugPrint('deleteOrder: neplatné id = $orderId');
      return false;
    }

    final uri = Uri.parse('$baseUrl?action=delete_order&user_id=$userId&token=$token');

    final res = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({'id': intId}),
    );

    debugPrint('delete_order status: ${res.statusCode}, body: ${res.body}');

    if (res.statusCode != 200) return false;
    final data = jsonDecode(res.body);
    return data['success'] == true;
  }
}

/// ---------- CUSTOMER SERVICE – API ----------

class CustomerService {
  static const String baseUrl = AuthService.baseUrl;

  Future<List<Customer>> fetchCustomers({
    required int userId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl?action=get_customers&user_id=$userId&token=$token');

    final res = await http.get(
      uri,
      headers: const {'Content-Type': 'application/json'},
    );

    if (res.statusCode != 200) {
      throw Exception('Nepodarilo sa načítať zákazníkov zo servera.');
    }

    final data = jsonDecode(res.body);
    if (data['success'] != true) {
      throw Exception('Server chyba (get_customers): ${data['message'] ?? ''}');
    }

    final List list = data['customers'] as List? ?? [];
    return list.map((e) {
      final m = e as Map<String, dynamic>;
      return Customer(
        id: m['id'].toString(),
        name: (m['name'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
        notes: (m['notes'] as String?) ?? '',
      );
    }).toList();
  }

  Future<Customer> saveCustomer({
    required Customer customer,
    required int userId,
    required String token,
  }) async {
    final uri = Uri.parse('$baseUrl?action=save_customer&user_id=$userId&token=$token');

    final intId = int.tryParse(customer.id) ?? 0;

    final res = await http.post(
      uri,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'id': intId,
        'name': customer.name,
        'phone': customer.phone,
        'notes': customer.notes,
      }),
    );

    debugPrint('save_customer status: ${res.statusCode}, body: ${res.body}');

    if (res.statusCode != 200) {
      throw Exception('Nepodarilo sa uložiť zákazníka na server.');
    }

    final data = jsonDecode(res.body);
    if (data['success'] != true) {
      throw Exception('Server chyba (save_customer): ${data['message'] ?? ''}');
    }

    final newId = data['id']?.toString() ?? customer.id;

    return Customer(
      id: newId,
      name: customer.name,
      phone: customer.phone,
      notes: customer.notes,
    );
  }
}
