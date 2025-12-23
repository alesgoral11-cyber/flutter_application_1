import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models.dart';
import '../../theme.dart';

/// Moderný "diárový" list objednávok.
/// Zachováva pôvodnú logiku a callbacky:
/// - onTapOrder / onLongPressOrder / onMore / onDelete
/// - customers lookup pre poznámky k zákazníkovi
class OrdersListView extends StatelessWidget {
  final List<OrderItem> orders;
  final List<Customer> customers;

  /// True = čakajúce, False = história / vybavené (len texty empty state)
  final bool isPendingTab;

  final void Function(OrderItem) onTapOrder;
  final void Function(OrderItem) onLongPressOrder;
  final void Function(OrderItem) onMore;
  final Future<void> Function(OrderItem) onDelete;

  const OrdersListView({
    super.key,
    required this.orders,
    required this.customers,
    required this.isPendingTab,
    required this.onTapOrder,
    required this.onLongPressOrder,
    required this.onMore,
    required this.onDelete,
  });

  // ---------- helpers ----------
  String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _ddmmyyyy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String _weekdaySk(DateTime d) {
    const days = ['Pondelok', 'Utorok', 'Streda', 'Štvrtok', 'Piatok', 'Sobota', 'Nedeľa'];
    return days[(d.weekday - 1).clamp(0, 6)];
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  Customer? _findCustomerById(String? id) {
    if (id == null) return null;
    for (final c in customers) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> _copyPhone(BuildContext context, String phone) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Telefón $phone bol skopírovaný.')),
    );
  }

  // group by day
  List<_DayGroup> _groupByDaySorted(List<OrderItem> list) {
    final map = <DateTime, List<OrderItem>>{};
    for (final o in list) {
      final day = _dayOnly(o.dateTime);
      (map[day] ??= []).add(o);
    }
    final days = map.keys.toList()..sort();
    return days.map((d) {
      final items = map[d]!..sort((a, b) => a.dateTime.compareTo(b.dateTime));
      return _DayGroup(day: d, items: items);
    }).toList();
  }

  String _emptyText() {
    return isPendingTab
        ? 'Momentálne nemáš žiadne čakajúce objednávky 💼'
        : 'Zatiaľ nemáš žiadne vybavené objednávky.';
  }

  // ---------- UI blocks ----------
  Widget _dayHeader(BuildContext context, DateTime day, int count) {
    final now = DateTime.now();
    final isToday = _sameDay(day, now);

    final title = isToday ? 'Dnes' : _weekdaySk(day);
    final subtitle = _ddmmyyyy(day);

    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.86),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: isToday ? const Color(0xFFEEF2FF) : const Color(0xFFF3F4F6),
              border: Border.all(color: Colors.black.withOpacity(0.05)),
            ),
            child: Icon(
              Icons.calendar_month_rounded,
              color: isToday ? const Color(0xFF6366F1) : const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF111827)),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$count',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timePill(String time, {required bool isPast}) {
    return Container(
      width: 72,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.black.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 14,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Text(
        time,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          color: isPast ? const Color(0xFF6B7280) : const Color(0xFF111827),
        ),
      ),
    );
  }

  Widget _rail({required bool isPast}) {
    return Column(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: isPast ? Colors.black.withOpacity(0.12) : const Color(0xFF6366F1).withOpacity(0.35),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 3,
          height: 52,
          decoration: BoxDecoration(
            color: isPast ? Colors.black.withOpacity(0.08) : const Color(0xFF6366F1).withOpacity(0.22),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ],
    );
  }

  Widget _statusChip(OrderStatus status) {
    final bg = statusBgColor(status);
    final fg = statusTextColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statusLabel(status),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: fg),
      ),
    );
  }

  Widget _noteBlock({
    required IconData icon,
    required String title,
    required String text,
    required Color bg,
    required Color iconColor,
    bool italic = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.05)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF111827)),
                ),
                const SizedBox(height: 6),
                Text(
                  text,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.25,
                    color: const Color(0xFF111827),
                    fontWeight: FontWeight.w600,
                    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _diaryCard(BuildContext context, OrderItem o) {
    final customer = _findCustomerById(o.customerId);
    final isPast = o.dateTime.isBefore(DateTime.now());

    final hasOrderNote = o.note.trim().isNotEmpty;
    final hasCustomerNote = customer != null && customer.notes.trim().isNotEmpty;

    return Dismissible(
      key: ValueKey(o.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Zmazať objednávku?', style: TextStyle(fontWeight: FontWeight.w900)),
                content: Text('Naozaj chceš zmazať objednávku pre ${o.customerName}?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('Zrušiť'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('Zmazať', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            ) ??
            false;

        if (confirm) {
          await onDelete(o);
          return true;
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => onTapOrder(o),
        onLongPress: () => onLongPressOrder(o),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.black.withOpacity(0.06)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // top row: name + status + more
              Row(
                children: [
                  Expanded(
                    child: Text(
                      o.customerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF111827),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _statusChip(o.status),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF6B7280)),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => onMore(o),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // phone pill
              InkWell(
                onTap: () => _copyPhone(context, o.phone),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.black.withOpacity(0.05)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.phone_rounded, size: 16, color: Colors.black.withOpacity(0.55)),
                      const SizedBox(width: 8),
                      Text(
                        o.phone,
                        style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF111827)),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.copy_rounded, size: 16, color: Colors.black.withOpacity(0.35)),
                    ],
                  ),
                ),
              ),

              if (hasOrderNote || hasCustomerNote) ...[
                const SizedBox(height: 12),
                if (hasOrderNote)
                  _noteBlock(
                    icon: Icons.edit_note_rounded,
                    title: 'Poznámka k objednávke',
                    text: o.note.trim(),
                    bg: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF2563EB),
                  ),
                if (hasOrderNote && hasCustomerNote) const SizedBox(height: 10),
                if (hasCustomerNote)
                  _noteBlock(
                    icon: Icons.favorite_rounded,
                    title: 'Poznámka k zákazníkovi',
                    text: customer!.notes.trim(),
                    bg: const Color(0xFFFDF2F8),
                    iconColor: const Color(0xFFEC4899),
                    italic: true,
                  ),
              ],

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => onLongPressOrder(o),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Upraviť', style: TextStyle(fontWeight: FontWeight.w900)),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF6366F1),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _diaryRow(BuildContext context, OrderItem o) {
    final isPast = o.dateTime.isBefore(DateTime.now());

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _timePill(_hhmm(o.dateTime), isPast: isPast),
          const SizedBox(width: 12),
          _rail(isPast: isPast),
          const SizedBox(width: 12),
          Expanded(child: _diaryCard(context, o)),
        ],
      ),
    );
  }

  // ---------- build ----------
  @override
  Widget build(BuildContext context) {
    final sorted = [...orders]..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (sorted.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(
            _emptyText(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    final groups = _groupByDaySorted(sorted);

    // Dôležité: Toto je "normálny" scroll view, aby ti to sedelo do SliverFillRemaining v OrdersScreen.
    return ListView.builder(
      physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      padding: const EdgeInsets.only(bottom: 18),
      itemCount: groups.fold<int>(0, (p, g) => p + 1 + g.items.length),
      itemBuilder: (context, index) {
        // rozbalíme index do sekcií (header + items)
        int cursor = 0;
        for (final g in groups) {
          // header
          if (index == cursor) {
            return _dayHeader(context, g.day, g.items.length);
          }
          cursor++;

          // items
          final localIndex = index - cursor;
          if (localIndex >= 0 && localIndex < g.items.length) {
            return _diaryRow(context, g.items[localIndex]);
          }
          cursor += g.items.length;
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _DayGroup {
  final DateTime day;
  final List<OrderItem> items;

  _DayGroup({
    required this.day,
    required this.items,
  });
}
