import 'package:flutter/material.dart';

import '../../models.dart';
import '../../theme.dart';

class CustomersScreen extends StatefulWidget {
  final List<Customer> customers;
  final List<OrderItem> orders;

  final Future<void> Function(Customer customer)? onEditCustomer;

  const CustomersScreen({
    super.key,
    required this.customers,
    required this.orders,
    this.onEditCustomer,
  });

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final TextEditingController _search = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _countOrdersForCustomer(Customer c) {
    if (c.id.trim().isNotEmpty) {
      final byId = widget.orders.where((o) => (o.customerId ?? '').trim() == c.id.trim()).length;
      if (byId > 0) return byId;
    }
    final phone = c.phone.trim();
    if (phone.isEmpty) return 0;
    return widget.orders.where((o) => o.phone.trim() == phone).length;
  }

  DateTime? _lastVisit(Customer c) {
    Iterable<OrderItem> list;

    if (c.id.trim().isNotEmpty) {
      list = widget.orders.where((o) => (o.customerId ?? '').trim() == c.id.trim());
    } else {
      final phone = c.phone.trim();
      list = widget.orders.where((o) => o.phone.trim() == phone);
    }

    DateTime? last;
    for (final o in list) {
      if (last == null || o.dateTime.isAfter(last)) last = o.dateTime;
    }
    return last;
  }

  String _formatLast(DateTime? dt) {
    if (dt == null) return '—';
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    return '$d.$m.$y';
  }

  List<Customer> get _filtered {
    final q = _q.trim().toLowerCase();
    final base = [...widget.customers];

    base.sort((a, b) {
      final ca = _countOrdersForCustomer(a);
      final cb = _countOrdersForCustomer(b);
      final diff = cb.compareTo(ca);
      if (diff != 0) return diff;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    if (q.isEmpty) return base;

    return base.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.notes.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      // ✅ už nie transparent — nech to neťahá čierne pozadie spodku
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Text(
          'Moji zákazníci',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: cs.onBackground, // ✅ z theme
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          children: [
            // Search
            TextField(
              controller: _search,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Hľadaj meno, telefón alebo poznámku',
                prefixIcon: const Icon(Icons.search, size: 20),
                isDense: true,
                filled: true,
                fillColor: cs.surface, // ✅ theme surface
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: cs.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: cs.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide(color: cs.primary, width: 1.6),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Summary chips
            Row(
              children: [
                _MiniPill(
                  icon: Icons.people_alt_rounded,
                  label: '${widget.customers.length} zákazníkov',
                ),
                const SizedBox(width: 8),
                _MiniPill(
                  icon: Icons.event_available_rounded,
                  label: '${widget.orders.length} objednávok',
                ),
              ],
            ),
            const SizedBox(height: 14),

            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'Zatiaľ tu nemáš žiadnych zákazníkov.',
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final c = list[i];
                        final count = _countOrdersForCustomer(c);
                        final last = _lastVisit(c);

                        return InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: widget.onEditCustomer == null ? null : () => widget.onEditCustomer!(c),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(24),
                              // jemný “light” gradient, ale sedí aj keď by bol dark
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  cs.surface,
                                  cs.surfaceContainerHighest,
                                ],
                              ),
                              border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 18,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // avatar
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [cs.primary, cs.secondary],
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    (c.name.isNotEmpty ? c.name.characters.first : '?').toUpperCase(),
                                    style: TextStyle(
                                      color: cs.onPrimary,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.name.isEmpty ? 'Bez mena' : c.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        c.phone,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                      if (c.notes.trim().isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          c.notes.trim(),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                            fontStyle: FontStyle.italic,
                                            height: 1.2,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 10),

                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(999),
                                        color: cs.primaryContainer, // ✅ theme
                                      ),
                                      child: Text(
                                        '$count×',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: cs.onPrimaryContainer, // ✅ theme
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Naposledy: ${_formatLast(last)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniPill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: cs.surface,
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: cs.primary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
