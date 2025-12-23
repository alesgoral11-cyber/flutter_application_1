import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models.dart';
import '../../services.dart';
import '../../theme.dart';

import 'orders_stats_screen.dart';
import 'create_order_flow_screen.dart';
import 'orders_list_view.dart';
import 'customers_screen.dart';
import 'orders_diary_screen.dart';

enum OrdersFilter { pending, done }
enum OrdersRange { all, today, upcoming }

class OrdersScreen extends StatefulWidget {
  final VoidCallback? onLogout;
  final VoidCallback? onOpenSecurity;
  final String? userName;
  final String? role;
  final int userId;
  final String token;

  const OrdersScreen({
    super.key,
    this.onLogout,
    this.onOpenSecurity,
    this.userName,
    this.role,
    required this.userId,
    required this.token,
  });

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  final List<OrderItem> _orders = [];
  final List<Customer> _customers = [];
  SharedPreferences? _prefs;

  String get _storageKey => 'tk_orders_v2_${widget.userId}';
  String get _customersKey => 'tk_customers_v1_${widget.userId}';

  OrdersFilter _filter = OrdersFilter.pending;
  OrdersRange _range = OrdersRange.all;
  DateTimeRange? _customRange;

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final OrderService _orderService = OrderService();
  final CustomerService _customerService = CustomerService();

  bool _loadingFromServer = false;

  List<OrderItem> get _sortedOrders {
    final list = [..._orders];
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchController.addListener(() {
      final v = _searchController.text;
      if (v != _searchQuery) setState(() => _searchQuery = v);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isTempId(String id) {
    final n = int.tryParse(id);
    return n != null && n > 1000000000;
  }

  Future<void> _loadData() async {
    _prefs ??= await SharedPreferences.getInstance();

    final orderList = _prefs!.getStringList(_storageKey) ?? [];
    final customerList = _prefs!.getStringList(_customersKey) ?? [];

    _orders
      ..clear()
      ..addAll(orderList.map((e) => OrderItem.fromMap(jsonDecode(e) as Map<String, dynamic>)));

    _customers
      ..clear()
      ..addAll(customerList.map((e) => Customer.fromMap(jsonDecode(e) as Map<String, dynamic>)));

    if (mounted) setState(() {});

    await _refreshFromServer();
  }

  Future<void> _saveOrders() async {
    if (_prefs == null) return;
    final list = _orders.map((o) => jsonEncode(o.toMap())).toList();
    await _prefs!.setStringList(_storageKey, list);
  }

  Future<void> _saveCustomers() async {
    if (_prefs == null) return;
    final list = _customers.map((c) => jsonEncode(c.toMap())).toList();
    await _prefs!.setStringList(_customersKey, list);
  }

  Future<void> _refreshFromServer() async {
    try {
      if (mounted) setState(() => _loadingFromServer = true);

      final remoteOrders = await _orderService.fetchOrders(
        userId: widget.userId,
        token: widget.token,
      );

      final remoteCustomers = await _customerService.fetchCustomers(
        userId: widget.userId,
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        final tempLocal = _orders.where((o) => _isTempId(o.id)).toList();

        _orders
          ..clear()
          ..addAll(remoteOrders);

        final remoteKeySet = _orders
            .map((o) => '${o.customerName}|${o.phone}|${o.dateTime.toIso8601String()}')
            .toSet();

        for (final t in tempLocal) {
          final key = '${t.customerName}|${t.phone}|${t.dateTime.toIso8601String()}';
          if (!remoteKeySet.contains(key)) _orders.add(t);
        }

        _customers
          ..clear()
          ..addAll(remoteCustomers);
      });

      await _saveOrders();
      await _saveCustomers();
    } catch (e) {
      debugPrint('❌ refreshFromServer failed: $e');
    } finally {
      if (mounted) setState(() => _loadingFromServer = false);
    }
  }

  String _formatDateTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')} • $h:$minute';
  }

  String _formatRange(DateTimeRange r) {
    String f(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    return '${f(r.start)} – ${f(r.end)}';
  }

  Future<Customer?> _saveCustomerToServerIfNeeded(Customer? customer) async {
    if (customer == null) return null;

    try {
      final saved = await _customerService.saveCustomer(
        customer: customer,
        userId: widget.userId,
        token: widget.token,
      );

      if (!mounted) return saved;

      setState(() {
        int idx = _customers.indexWhere((c) => c.id == customer.id);
        if (idx == -1 && customer.phone.trim().isNotEmpty) {
          idx = _customers.indexWhere((c) => c.phone.trim() == customer.phone.trim());
        }
        if (idx >= 0) {
          _customers[idx] = saved;
        } else {
          _customers.add(saved);
        }
      });

      await _saveCustomers();
      return saved;
    } catch (e) {
      debugPrint('Chyba pri ukladaní zákazníka na server: $e');
      return null;
    }
  }

  Future<void> _createOrder() async {
    final result = await Navigator.of(context).push<OrderWithCustomerResult>(
      MaterialPageRoute(builder: (_) => CreateOrderFlowScreen(customers: _customers)),
    );
    if (result == null) return;

    final tempId = result.order.id;

    setState(() {
      _orders.add(result.order);
      if (result.customer != null) {
        final idx = _customers.indexWhere((c) => c.id == result.customer!.id);
        if (idx >= 0) {
          _customers[idx] = result.customer!;
        } else {
          _customers.add(result.customer!);
        }
      }
    });
    await _saveOrders();
    await _saveCustomers();

    try {
      final savedCustomer = await _saveCustomerToServerIfNeeded(result.customer);

      final orderToSend = OrderItem(
        id: tempId,
        customerName: result.order.customerName,
        phone: result.order.phone,
        dateTime: result.order.dateTime,
        note: result.order.note,
        status: result.order.status,
        customerId: savedCustomer?.id ?? result.order.customerId,
      );

      final savedOrder = await _orderService.saveOrder(
        order: orderToSend,
        userId: widget.userId,
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        final idx = _orders.indexWhere((o) => o.id == tempId);
        if (idx >= 0) {
          _orders[idx] = savedOrder;
        } else {
          _orders.add(savedOrder);
        }
      });
      await _saveOrders();

      await _refreshFromServer();
    } catch (e) {
      debugPrint('Chyba pri ukladaní na server: $e');
    }
  }

  Customer? _findCustomerById(String? id) {
    if (id == null) return null;
    for (final c in _customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _editOrder(OrderItem order) async {
    final customer = _findCustomerById(order.customerId);

    final result = await Navigator.of(context).push<OrderWithCustomerResult>(
      MaterialPageRoute(
        builder: (_) => CreateOrderFlowScreen(
          initialOrder: order,
          initialCustomer: customer,
          customers: _customers,
        ),
      ),
    );

    if (result == null) return;

    setState(() {
      final index = _orders.indexWhere((o) => o.id == result.order.id);
      if (index != -1) _orders[index] = result.order;

      if (result.customer != null) {
        final idx = _customers.indexWhere((c) => c.id == result.customer!.id);
        if (idx >= 0) {
          _customers[idx] = result.customer!;
        } else {
          _customers.add(result.customer!);
        }
      }
    });

    await _saveOrders();
    await _saveCustomers();

    try {
      final savedCustomer = await _saveCustomerToServerIfNeeded(result.customer);

      final orderToSend = OrderItem(
        id: result.order.id,
        customerName: result.order.customerName,
        phone: result.order.phone,
        dateTime: result.order.dateTime,
        note: result.order.note,
        status: result.order.status,
        customerId: savedCustomer?.id ?? result.order.customerId,
      );

      await _orderService.saveOrder(
        order: orderToSend,
        userId: widget.userId,
        token: widget.token,
      );

      await _refreshFromServer();
    } catch (e) {
      debugPrint('Chyba pri sync úpravy na server: $e');
    }
  }

  Future<void> _changeStatus(OrderItem order) async {
    final newStatus = await showModalBottomSheet<OrderStatus>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) {
        Widget tile(OrderStatus s, IconData icon, String title, String subtitle) {
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: statusBgColor(s),
              child: Icon(icon, size: 18, color: statusTextColor(s)),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            subtitle: Text(subtitle),
            onTap: () => Navigator.of(context).pop(s),
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(99))),
              const SizedBox(height: 16),
              const Text('Zmeniť stav', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF111827))),
              const SizedBox(height: 8),
              Text(order.customerName, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
              const SizedBox(height: 12),
              tile(OrderStatus.pending, Icons.timer_outlined, 'Čaká', 'Ešte nebol vybavený'),
              tile(OrderStatus.done, Icons.check_rounded, 'Vybavená', 'Termín vybavený'),
              tile(OrderStatus.cancelled, Icons.cancel_outlined, 'Zrušená', 'Zrušený termín'),
              tile(OrderStatus.noShow, Icons.block, 'No-show', 'Nedostavil sa'),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );

    if (newStatus == null) return;

    setState(() => order.status = newStatus);
    await _saveOrders();

    try {
      await _orderService.saveOrder(order: order, userId: widget.userId, token: widget.token);
      await _refreshFromServer();
    } catch (e) {
      debugPrint('Chyba pri zmene stavu na serveri: $e');
    }
  }

  Future<void> _duplicateOrder(OrderItem order) async {
    final newOrder = OrderItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      customerName: order.customerName,
      phone: order.phone,
      dateTime: order.dateTime.add(const Duration(minutes: 45)),
      note: order.note.isEmpty ? '(skopírované)' : '${order.note} • skopírované',
      status: OrderStatus.pending,
      customerId: order.customerId,
    );

    setState(() => _orders.add(newOrder));
    await _saveOrders();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Skopírované: ${order.customerName}')),
    );
  }

  Future<void> _showOrderActions(OrderItem order) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(width: 42, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(99))),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(_formatDateTime(order.dateTime)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.check_circle_outline),
                title: const Text('Zmeniť stav', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  Navigator.of(context).pop();
                  _changeStatus(order);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Upraviť', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  Navigator.of(context).pop();
                  _editOrder(order);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Skopírovať', style: TextStyle(fontWeight: FontWeight.w800)),
                onTap: () {
                  Navigator.of(context).pop();
                  _duplicateOrder(order);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteOrderEverywhere(OrderItem order) async {
    final ok = await _orderService.deleteOrder(
      orderId: order.id,
      userId: widget.userId,
      token: widget.token,
    );

    if (!mounted) return;

    if (ok) {
      setState(() => _orders.removeWhere((o) => o.id == order.id));
      await _saveOrders();
      await _refreshFromServer();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Vymazané: ${order.customerName}')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nepodarilo sa vymazať. Skús znova.')),
      );
    }
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Vyber rozsah dátumov',
    );
    if (picked != null) {
      setState(() => _customRange = picked);
    }
  }

  List<OrderItem> _applyFilters(List<OrderItem> source) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEndExclusive = todayStart.add(const Duration(days: 1));

    Iterable<OrderItem> filtered = source;

    if (_customRange != null) {
      final start = DateTime(_customRange!.start.year, _customRange!.start.month, _customRange!.start.day);
      final endExclusive = DateTime(_customRange!.end.year, _customRange!.end.month, _customRange!.end.day).add(const Duration(days: 1));
      filtered = filtered.where((o) => !o.dateTime.isBefore(start) && o.dateTime.isBefore(endExclusive));
    } else {
      switch (_range) {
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

    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtered = filtered.where((o) {
        return o.customerName.toLowerCase().contains(q) ||
            o.phone.toLowerCase().contains(q) ||
            o.note.toLowerCase().contains(q);
      });
    }

    return filtered.toList();
  }

  OrderItem? _findNextPending(List<OrderItem> pendingOrders) {
    final now = DateTime.now();
    OrderItem? next;
    for (final o in pendingOrders) {
      if (o.dateTime.isBefore(now)) continue;
      if (next == null || o.dateTime.isBefore(next.dateTime)) next = o;
    }
    return next;
  }

  // ---------- UI ----------
  Widget _rangeRow() {
    final label = _customRange != null
        ? _formatRange(_customRange!)
        : (_range == OrdersRange.all ? 'Všetko' : _range == OrdersRange.today ? 'Dnes' : 'Budúce');

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _RangeChip(
                  label: 'Všetko',
                  selected: _customRange == null && _range == OrdersRange.all,
                  onTap: () => setState(() {
                    _customRange = null;
                    _range = OrdersRange.all;
                  }),
                ),
                const SizedBox(width: 8),
                _RangeChip(
                  label: 'Dnes',
                  selected: _customRange == null && _range == OrdersRange.today,
                  onTap: () => setState(() {
                    _customRange = null;
                    _range = OrdersRange.today;
                  }),
                ),
                const SizedBox(width: 8),
                _RangeChip(
                  label: 'Budúce',
                  selected: _customRange == null && _range == OrdersRange.upcoming,
                  onTap: () => setState(() {
                    _customRange = null;
                    _range = OrdersRange.upcoming;
                  }),
                ),
                const SizedBox(width: 8),
                _RangeChip(
                  label: 'Od–Do',
                  selected: _customRange != null,
                  onTap: _pickCustomRange,
                  icon: Icons.date_range_rounded,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        if (_customRange != null)
          IconButton(
            tooltip: 'Zrušiť rozsah',
            onPressed: () => setState(() => _customRange = null),
            icon: const Icon(Icons.close_rounded, color: Color(0xFF6B7280)),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.indigo.shade100),
          ),
          child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF374151))),
        ),
      ],
    );
  }

  Widget _redHeroWithSearch({required OrderItem? nextPending}) {
    final title = nextPending == null
        ? 'Žiadny ďalší termín'
        : '${_formatDateTime(nextPending.dateTime)} • ${nextPending.customerName}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDC2626), Color(0xFFF97316)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.22), blurRadius: 18, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.25)),
                ),
                child: const Text(
                  'NAJBLIŽŠIE',
                  style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ),
              if (_loadingFromServer)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 10),

          // search inside red hero
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withOpacity(0.22)),
            ),
            child: Row(
              children: [
                const SizedBox(width: 10),
                const Icon(Icons.search_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w700),
                    cursorColor: Colors.white,
                    decoration: InputDecoration(
                      hintText: 'Hľadať…',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.75), fontWeight: FontWeight.w700, fontSize: 13.5),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                if (_searchQuery.trim().isNotEmpty)
                  IconButton(
                    tooltip: 'Vymazať',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Build ----------
  @override
  Widget build(BuildContext context) {
    final sorted = _sortedOrders;

    final pendingOrders = sorted.where((o) => o.status == OrderStatus.pending).toList();
    final historyOrders = sorted.where((o) => o.status != OrderStatus.pending).toList();

    final listForTab = _filter == OrdersFilter.pending ? pendingOrders : historyOrders;
    final filteredList = _applyFilters(listForTab);

    final nextPending = _findNextPending(pendingOrders);

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEndExclusive = todayStart.add(const Duration(days: 1));
    bool isToday(DateTime dt) => !dt.isBefore(todayStart) && dt.isBefore(todayEndExclusive);

    final total = sorted.length;
    final todayTotal = sorted.where((o) => isToday(o.dateTime)).length;
    final todayPending = pendingOrders.where((o) => isToday(o.dateTime)).length;
    final todayHistory = historyOrders.where((o) => isToday(o.dateTime)).length;

    void openDiary() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrdersDiaryScreen(orders: _orders)));

    void openCustomers() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CustomersScreen(
            customers: _customers,
            orders: _orders,
            onEditCustomer: (c) async {},
          ),
        ),
      );
    }

    void openStats() {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrdersStatsScreen(
            totalOrders: total,
            pendingOrders: pendingOrders.length,
            historyOrders: historyOrders.length,
            todayTotal: todayTotal,
            todayPending: todayPending,
            todayHistory: todayHistory,
          ),
        ),
      );
    }

    // ✅ moderné: jedna jasná ikona na prepnutie Vybavené / Čaká
    void toggleDoneView() {
      setState(() {
        _filter = (_filter == OrdersFilter.pending) ? OrdersFilter.done : OrdersFilter.pending;
      });
    }

    return Container(
      decoration: const BoxDecoration(gradient: kBackgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _createOrder,
          icon: const Icon(Icons.add),
          label: const Text('Nová', style: TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: const Color(0xFF6366F1),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
        body: RefreshIndicator(
          onRefresh: _refreshFromServer,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            slivers: [
              SliverAppBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                pinned: true,
                expandedHeight: 230,
                titleSpacing: 16,
                title: Row(
                  children: [
                    Text(
                      _filter == OrdersFilter.pending ? 'Objednávky' : 'Vybavené',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF111827)),
                    ),
                    const SizedBox(width: 10),
                    // malý pill count (len informácia, čisté)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.85),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.indigo.shade100),
                      ),
                      child: Text(
                        _filter == OrdersFilter.pending ? '⏳ ${pendingOrders.length}' : '✓ ${historyOrders.length}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF111827)),
                      ),
                    ),
                  ],
                ),
                actions: [
                  // ✅ ikona “vybavené” (prepína)
                  IconButton(
                    tooltip: _filter == OrdersFilter.pending ? 'Zobraziť vybavené' : 'Späť na čakajúce',
                    icon: Icon(
                      _filter == OrdersFilter.pending ? Icons.done_all_rounded : Icons.timelapse_rounded,
                      color: const Color(0xFF4B5563),
                    ),
                    onPressed: toggleDoneView,
                  ),
                  IconButton(
                    tooltip: 'Diár',
                    icon: const Icon(Icons.view_agenda_outlined, color: Color(0xFF4B5563)),
                    onPressed: openDiary,
                  ),
                  IconButton(
                    tooltip: 'Zákazníci',
                    icon: const Icon(Icons.people_alt_rounded, color: Color(0xFF4B5563)),
                    onPressed: openCustomers,
                  ),
                  IconButton(
                    tooltip: 'Štatistiky',
                    icon: const Icon(Icons.bar_chart_rounded, color: Color(0xFF4B5563)),
                    onPressed: openStats,
                  ),
                  if (widget.onOpenSecurity != null)
                    IconButton(
                      tooltip: 'PIN',
                      icon: const Icon(Icons.verified_user_outlined, color: Color(0xFF4B5563)),
                      onPressed: widget.onOpenSecurity,
                    ),
                  if (widget.onLogout != null)
                    IconButton(
                      tooltip: 'Odhlásiť',
                      icon: const Icon(Icons.logout, color: Color(0xFF6B21A8)),
                      onPressed: widget.onLogout,
                    ),
                  const SizedBox(width: 6),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 92, 16, 16),
                    child: _redHeroWithSearch(nextPending: nextPending),
                  ),
                ),
              ),

              // ✅ už len dátumové filtre – žiadne “Čakajúce / Vybavené” na stránke
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: _rangeRow(),
                ),
              ),

              SliverFillRemaining(
                hasScrollBody: true,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: OrdersListView(
                    orders: filteredList,
                    customers: _customers,
                    isPendingTab: _filter == OrdersFilter.pending,
                    onTapOrder: (order) => _changeStatus(order),
                    onLongPressOrder: (order) => _editOrder(order),
                    onMore: (order) => _showOrderActions(order),
                    onDelete: (order) => _deleteOrderEverywhere(order),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? const Color(0xFF111827) : Colors.white;
    final fg = selected ? Colors.white : const Color(0xFF111827);
    final border = selected ? const Color(0xFF111827) : Colors.indigo.shade100;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
          boxShadow: selected
              ? [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 10))]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
            ],
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: fg)),
          ],
        ),
      ),
    );
  }
}
