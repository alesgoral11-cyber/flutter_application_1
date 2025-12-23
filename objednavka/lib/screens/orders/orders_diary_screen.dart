import 'package:flutter/material.dart';
import '../../models.dart';

class OrdersDiaryScreen extends StatelessWidget {
  final List<OrderItem> orders;

  const OrdersDiaryScreen({
    super.key,
    required this.orders,
  });

  String _ddmmyyyy(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String _hhmm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _weekdaySk(DateTime d) {
    const days = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
    return days[(d.weekday - 1).clamp(0, 6)];
  }

  // krátky popis: prvý riadok / prvých ~36 znakov
  String _shortNote(String s) {
    final t = s.trim().replaceAll('\n', ' ');
    if (t.isEmpty) return 'Objednávka';
    if (t.length <= 36) return t;
    return '${t.substring(0, 36)}…';
  }

  Map<DateTime, List<OrderItem>> _groupByDay(List<OrderItem> list) {
    final map = <DateTime, List<OrderItem>>{};
    for (final o in list) {
      final day = DateTime(o.dateTime.year, o.dateTime.month, o.dateTime.day);
      (map[day] ??= []).add(o);
    }
    for (final e in map.entries) {
      e.value.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    }
    return map;
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // jemné farby podľa statusu (moderné, nie krikľavé)
  Color _statusDotBg(ColorScheme cs, OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return const Color(0xFF6366F1).withOpacity(0.14);
      case OrderStatus.done:
        return const Color(0xFF10B981).withOpacity(0.14);
      case OrderStatus.cancelled:
        return const Color(0xFFEF4444).withOpacity(0.14);
      case OrderStatus.noShow:
        return const Color(0xFF6B7280).withOpacity(0.14);
    }
  }

  Color _statusDotFg(ColorScheme cs, OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return const Color(0xFF6366F1);
      case OrderStatus.done:
        return const Color(0xFF10B981);
      case OrderStatus.cancelled:
        return const Color(0xFFEF4444);
      case OrderStatus.noShow:
        return const Color(0xFF6B7280);
    }
  }

  IconData _statusIcon(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return Icons.timelapse_rounded;
      case OrderStatus.done:
        return Icons.done_all_rounded;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
      case OrderStatus.noShow:
        return Icons.block;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final now = DateTime.now();

    // ✅ VŠETKY OBJEDNÁVKY (bez obmedzenia na 2 týždne)
    final allOrders = [...orders]..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    final grouped = _groupByDay(allOrders);
    final dayKeys = grouped.keys.toList()..sort();

    final int pendingCount =
        allOrders.where((o) => o.status == OrderStatus.pending).length;
    final int doneCount =
        allOrders.where((o) => o.status == OrderStatus.done).length;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 170,
            elevation: 0,
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            titleSpacing: 16,
            title: const Text(
              'Diár',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Color(0xFF111827),
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Padding(
                padding: const EdgeInsets.fromLTRB(16, 92, 16, 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      colors: [
                        cs.primary.withOpacity(0.16),
                        cs.secondary.withOpacity(0.12),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 24,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _KpiPill(
                        icon: Icons.timelapse_rounded,
                        label: 'Čaká',
                        value: pendingCount.toString(),
                        bg: const Color(0xFF6366F1).withOpacity(0.14),
                        fg: const Color(0xFF6366F1),
                      ),
                      const SizedBox(width: 10),
                      _KpiPill(
                        icon: Icons.done_all_rounded,
                        label: 'Hotové',
                        value: doneCount.toString(),
                        bg: const Color(0xFF10B981).withOpacity(0.14),
                        fg: const Color(0xFF10B981),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                        ),
                        child: Text(
                          'Všetky objednávky',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (dayKeys.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Text('Zatiaľ nemáš žiadne objednávky.'),
              ),
            )
          else
            SliverList.builder(
              itemCount: dayKeys.length,
              itemBuilder: (context, i) {
                final day = dayKeys[i];
                final dayOrders = grouped[day]!;
                final isToday = _sameDay(day, now);

                return Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: _ModernDayCard(
                    title: isToday ? 'Dnes' : _weekdaySk(day),
                    subtitle: _ddmmyyyy(day),
                    count: dayOrders.length,
                    items: dayOrders.map((o) {
                      return _ModernDiaryItem(
                        time: _hhmm(o.dateTime),
                        title: _shortNote(o.note),
                        customer: o.customerName,
                        status: o.status,
                        statusIcon: _statusIcon(o.status),
                        dotBg: _statusDotBg(cs, o.status),
                        dotFg: _statusDotFg(cs, o.status),
                      );
                    }).toList(),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _KpiPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  const _KpiPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: fg)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: fg.withOpacity(0.20)),
            ),
            child: Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: fg)),
          ),
        ],
      ),
    );
  }
}

class _ModernDiaryItem {
  final String time;
  final String title;
  final String customer;
  final OrderStatus status;
  final IconData statusIcon;
  final Color dotBg;
  final Color dotFg;

  _ModernDiaryItem({
    required this.time,
    required this.title,
    required this.customer,
    required this.status,
    required this.statusIcon,
    required this.dotBg,
    required this.dotFg,
  });
}

class _ModernDayCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final int count;
  final List<_ModernDiaryItem> items;

  const _ModernDayCard({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.65)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: cs.primary.withOpacity(0.12),
                    border: Border.all(color: cs.primary.withOpacity(0.18)),
                  ),
                  child: Icon(Icons.calendar_month_rounded, color: cs.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: cs.onSurface)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: cs.onSurface),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map((it) => _ModernRow(item: it)).toList(),
          ],
        ),
      ),
    );
  }
}

class _ModernRow extends StatelessWidget {
  final _ModernDiaryItem item;

  const _ModernRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 66,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
            ),
            child: Text(
              item.time,
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface),
            ),
          ),
          const SizedBox(width: 10),

          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: item.dotBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: item.dotFg.withOpacity(0.22)),
            ),
            child: Icon(item.statusIcon, size: 18, color: item.dotFg),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cs.outlineVariant.withOpacity(0.55)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w900, color: cs.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.customer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
