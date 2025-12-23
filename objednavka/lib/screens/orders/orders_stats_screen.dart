import 'package:flutter/material.dart';

class OrdersStatsScreen extends StatelessWidget {
  final int totalOrders;
  final int pendingOrders;
  final int historyOrders;
  final int todayTotal;
  final int todayPending;
  final int todayHistory;

  const OrdersStatsScreen({
    super.key,
    required this.totalOrders,
    required this.pendingOrders,
    required this.historyOrders,
    required this.todayTotal,
    required this.todayPending,
    required this.todayHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Štatistiky',
          style: TextStyle(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFFF9FAFB), Color(0xFFE5E7EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: const Color(0xFFE5E7EB),
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 26,
                    color: Color(0xFF4F46E5),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Celkovo máš $totalOrders objednávok.\n'
                      '$pendingOrders aktívnych • $historyOrders v histórii.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF374151),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _StatPill(
                  label: 'Dnes',
                  value: '$todayTotal',
                  subtitle:
                      '$todayPending čaká • $todayHistory história',
                  icon: Icons.show_chart_rounded, // 📈
                  highlight: true,
                ),
                const SizedBox(width: 8),
                _StatPill(
                  label: 'Aktívne',
                  value: '$pendingOrders',
                  subtitle: 'Čakajúce termíny',
                  icon: Icons.hourglass_bottom_rounded, // ⏳
                ),
                const SizedBox(width: 8),
                _StatPill(
                  label: 'Vybavené',
                  value: '$historyOrders',
                  subtitle: 'História',
                  icon: Icons.check_circle_rounded, // ✅
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (todayTotal > 0)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Colors.white,
                  border: Border.all(
                    color: const Color(0xFFE5E7EB),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.insights_rounded,
                          size: 18,
                          color: Color(0xFF6366F1),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Dnešné termíny',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$todayTotal ks',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF4B5563),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 8,
                        child: Row(
                          children: [
                            Expanded(
                              flex: todayPending == 0 &&
                                      todayHistory == 0
                                  ? 1
                                  : (todayPending == 0
                                      ? 0
                                      : todayPending),
                              child: Container(
                                color: const Color(0xFF6366F1),
                              ),
                            ),
                            Expanded(
                              flex: todayPending == 0 &&
                                      todayHistory == 0
                                  ? 1
                                  : (todayHistory == 0
                                      ? 0
                                      : todayHistory),
                              child: Container(
                                color: const Color(0xFFF59E0B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: const [
                        _LegendDot(
                          color: Color(0xFF6366F1),
                          text: 'Čakajúce',
                        ),
                        SizedBox(width: 12),
                        _LegendDot(
                          color: Color(0xFFF59E0B),
                          text: 'Vybavené / ostatné',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String text;

  const _LegendDot({
    super.key,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF4B5563),
          ),
        ),
      ],
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final bool highlight;

  const _StatPill({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors = highlight
        ? const [
            Color(0xFFEEF2FF),
            Color(0xFFF5E0FF),
          ]
        : const [
            Color(0xFFFFFFFF),
            Color(0xFFFEF3C7),
          ];

    final borderColor = highlight
        ? const Color(0xFF818CF8)
        : const Color(0xFFFDE68A);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: 0.8,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: highlight
                      ? const Color(0xFF4F46E5)
                      : const Color(0xFF92400E),
                ),
                const SizedBox(width: 6),
                Text(
                  label.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: highlight
                        ? const Color(0xFF4B5563)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
