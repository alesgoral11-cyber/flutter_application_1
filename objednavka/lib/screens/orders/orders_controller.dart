import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models.dart';
import '../../services.dart';
import 'orders_filters.dart';

enum ControllerStatus { idle, loading, error }

class OrdersController extends ChangeNotifier {
  final int userId;
  final String token;

  OrdersController({
    required this.userId,
    required this.token,
  });

  // Dáta
  final List<OrderItem> orders = [];
  final List<Customer> customers = [];

  // Services
  final OrderService orderService = OrderService();
  final CustomerService customerService = CustomerService();

  SharedPreferences? _prefs;

  // Stav
  ControllerStatus status = ControllerStatus.idle;
  String? lastError;

  // Kľúče
  String get storageKey => 'tk_orders_v2_$userId';
  String get customersKey => 'tk_customers_v1_$userId';

  bool get loadingFromServer => status == ControllerStatus.loading;

  bool isTempId(String id) {
    final n = int.tryParse(id);
    return n != null && n > 1000000000;
  }

  /// Init: cache -> server refresh
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    await _loadFromCache();
    notifyListeners();
    await refreshFromServer();
  }

  Future<void> _loadFromCache() async {
    if (_prefs == null) return;

    final orderList = _prefs!.getStringList(storageKey) ?? [];
    final customerList = _prefs!.getStringList(customersKey) ?? [];

    orders
      ..clear()
      ..addAll(orderList.map((e) => OrderItem.fromMap(jsonDecode(e) as Map<String, dynamic>)));

    customers
      ..clear()
      ..addAll(customerList.map((e) => Customer.fromMap(jsonDecode(e) as Map<String, dynamic>)));
  }

  Future<void> saveOrders() async {
    if (_prefs == null) return;
    final list = orders.map((o) => jsonEncode(o.toMap())).toList();
    await _prefs!.setStringList(storageKey, list);
  }

  Future<void> saveCustomers() async {
    if (_prefs == null) return;
    final list = customers.map((c) => jsonEncode(c.toMap())).toList();
    await _prefs!.setStringList(customersKey, list);
  }

  /// Bezpečný notifier (ak je controller už dispose-nutý, nenotifikuj)
  bool _alive = true;
  @override
  void dispose() {
    _alive = false;
    super.dispose();
  }

  void _safeNotify() {
    if (_alive) notifyListeners();
  }

  Future<void> refreshFromServer({bool silent = false}) async {
    if (!silent) {
      status = ControllerStatus.loading;
      lastError = null;
      _safeNotify();
    }

    try {
      final remoteOrders = await orderService.fetchOrders(userId: userId, token: token);
      final remoteCustomers = await customerService.fetchCustomers(userId: userId, token: token);

      // temp objednávky necháme
      final tempLocal = orders.where((o) => isTempId(o.id)).toList();

      orders
        ..clear()
        ..addAll(remoteOrders);

      final remoteKeySet = orders
          .map((o) => '${o.customerName}|${o.phone}|${o.dateTime.toIso8601String()}')
          .toSet();

      for (final t in tempLocal) {
        final key = '${t.customerName}|${t.phone}|${t.dateTime.toIso8601String()}';
        if (!remoteKeySet.contains(key)) orders.add(t);
      }

      customers
        ..clear()
        ..addAll(remoteCustomers);

      await saveOrders();
      await saveCustomers();

      status = ControllerStatus.idle;
      lastError = null;
      _safeNotify();
    } catch (e) {
      debugPrint('❌ refreshFromServer failed: $e');
      status = ControllerStatus.error;
      lastError = e.toString();
      _safeNotify();
    }
  }

  List<OrderItem> sortedOrders() {
    final list = [...orders];
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  List<OrderItem> applyFilters({
    required List<OrderItem> source,
    required OrdersRange range,
    required DateTimeRange? customRange,
    required String searchQuery,
  }) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEndExclusive = todayStart.add(const Duration(days: 1));

    Iterable<OrderItem> filtered = source;

    if (customRange != null) {
      final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
      final endExclusive = DateTime(customRange.end.year, customRange.end.month, customRange.end.day)
          .add(const Duration(days: 1));
      filtered = filtered.where((o) => !o.dateTime.isBefore(start) && o.dateTime.isBefore(endExclusive));
    } else {
      switch (range) {
        case OrdersRange.all:
          break;
        case OrdersRange.today:
          filtered = filtered.where((o) => !o.dateTime.isBefore(todayStart) && o.dateTime.isBefore(todayEndExclusive));
          break;
        case OrdersRange.upcoming:
          filtered = filtered.where((o) => !o.dateTime.isBefore(now));
          break;
      }
    }

    final q = searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered.where((o) =>
          o.customerName.toLowerCase().contains(q) ||
          o.phone.toLowerCase().contains(q) ||
          o.note.toLowerCase().contains(q));
    }

    return filtered.toList();
  }

  OrderItem? findNextPending(List<OrderItem> pendingOrders) {
    final now = DateTime.now();
    OrderItem? next;
    for (final o in pendingOrders) {
      if (o.dateTime.isBefore(now)) continue;
      if (next == null || o.dateTime.isBefore(next.dateTime)) next = o;
    }
    return next;
  }

  Customer? findCustomerById(String? id) {
    if (id == null) return null;
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<Customer?> saveCustomerToServerIfNeeded(Customer? customer) async {
    if (customer == null) return null;

    try {
      final saved = await customerService.saveCustomer(
        customer: customer,
        userId: userId,
        token: token,
      );

      int idx = customers.indexWhere((c) => c.id == customer.id);
      if (idx == -1 && customer.phone.trim().isNotEmpty) {
        idx = customers.indexWhere((c) => c.phone.trim() == customer.phone.trim());
      }
      if (idx >= 0) {
        customers[idx] = saved;
      } else {
        customers.add(saved);
      }

      await saveCustomers();
      _safeNotify();
      return saved;
    } catch (e) {
      debugPrint('Chyba pri ukladaní zákazníka na server: $e');
      return null;
    }
  }

  /// Bonus: rýchly setter na lokálne dáta (napr. po Create/Edit) + auto persist
  Future<void> upsertOrderLocal(OrderItem order) async {
    final idx = orders.indexWhere((o) => o.id == order.id);
    if (idx >= 0) {
      orders[idx] = order;
    } else {
      orders.add(order);
    }
    await saveOrders();
    _safeNotify();
  }

  Future<void> removeOrderLocal(String orderId) async {
    orders.removeWhere((o) => o.id == orderId);
    await saveOrders();
    _safeNotify();
  }
}
