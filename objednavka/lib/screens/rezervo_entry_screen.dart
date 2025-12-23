import 'package:flutter/material.dart';

import '../theme.dart';
import 'auth_screen.dart';

/// ONBOARDING + ENTRY PRE REZERVO (MODERN)
class RezervoEntryScreen extends StatelessWidget {
  final Color primaryColor;

  const RezervoEntryScreen({
    super.key,
    this.primaryColor = const Color(0xFF6366F1),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: kBackgroundGradient),
      child: OnboardingScreen(primaryColor: primaryColor),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  final Color primaryColor;

  const OnboardingScreen({
    super.key,
    required this.primaryColor,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  final _pages = const [
    _OnbPageData(
      title: 'Diár ako v mobile',
      subtitle:
          'Hneď vidíš dnešné časy: 09:00, 10:30… Tapni na voľný slot a pridaj termín za pár sekúnd.',
      icon: Icons.calendar_month_rounded,
    ),
    _OnbPageData(
      title: 'Zákazníci a poznámky',
      subtitle:
          'Každý zákazník má históriu, telefón, poznámky a preferencie. Všetko na jednom mieste.',
      icon: Icons.people_alt_rounded,
    ),
    _OnbPageData(
      title: 'Súkromie a bezpečie',
      subtitle:
          'Tvoje dáta patria tebe. PIN zámok, prehľadné stavy a jednoduchá práca každý deň.',
      icon: Icons.lock_rounded,
    ),
  ];

  void _goNext() {
    if (_page < _pages.length - 1) {
      _controller.animateToPage(
        _page + 1,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _openAuth();
    }
  }

  void _skip() => _openAuth();

  void _openAuth() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => AuthScreen(primaryColor: widget.primaryColor),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.primaryColor;
    final last = _page == _pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
              child: Column(
                children: [
                  // TOP BAR
                  Row(
                    children: [
                      _BrandPill(primary: primary),
                      const Spacer(),
                      InkWell(
                        onTap: _skip,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.78),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.black.withOpacity(0.06)),
                          ),
                          child: const Text(
                            'Preskočiť',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // HERO + PAGE
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        color: Colors.white.withOpacity(0.75),
                        border: Border.all(color: Colors.black.withOpacity(0.06)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 28,
                            offset: const Offset(0, 18),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // progress top
                          _ProgressBar(
                            count: _pages.length,
                            active: _page,
                            primary: primary,
                          ),
                          const SizedBox(height: 10),

                          // PageView
                          Expanded(
                            child: PageView.builder(
                              controller: _controller,
                              itemCount: _pages.length,
                              onPageChanged: (i) => setState(() => _page = i),
                              itemBuilder: (context, index) {
                                final p = _pages[index];
                                return _OnboardingPageModern(
                                  data: p,
                                  primaryColor: primary,
                                  index: index,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // BOTTOM CTA
                  Row(
                    children: [
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: last
                              ? _PrimaryCTA(
                                  key: const ValueKey('start'),
                                  text: 'Začať používať Rezervo',
                                  onTap: _goNext,
                                  primary: primary,
                                  icon: Icons.rocket_launch_rounded,
                                )
                              : _PrimaryCTA(
                                  key: const ValueKey('next'),
                                  text: 'Pokračovať',
                                  onTap: _goNext,
                                  primary: primary,
                                  icon: Icons.arrow_forward_rounded,
                                ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // little hint
                  Text(
                    'Tip: potiahni do strán (swipe) →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.black.withOpacity(0.45),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OnbPageData {
  final String title;
  final String subtitle;
  final IconData icon;

  const _OnbPageData({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
}

class _BrandPill extends StatelessWidget {
  final Color primary;
  const _BrandPill({required this.primary});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: LinearGradient(
          colors: [primary, const Color(0xFFFACC15)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: primary.withOpacity(0.25),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
          SizedBox(width: 8),
          Text(
            'Rezervo',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final int count;
  final int active;
  final Color primary;

  const _ProgressBar({
    required this.count,
    required this.active,
    required this.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final on = i == active;
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: EdgeInsets.only(right: i == count - 1 ? 0 : 8),
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: on ? primary : const Color(0xFFE5E7EB),
            ),
          ),
        );
      }),
    );
  }
}

class _PrimaryCTA extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final Color primary;
  final IconData icon;

  const _PrimaryCTA({
    super.key,
    required this.text,
    required this.onTap,
    required this.primary,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            colors: [primary, const Color(0xFF111827)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: primary.withOpacity(0.25),
              blurRadius: 22,
              offset: const Offset(0, 14),
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageModern extends StatelessWidget {
  final _OnbPageData data;
  final Color primaryColor;
  final int index;

  const _OnboardingPageModern({
    super.key,
    required this.data,
    required this.primaryColor,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final accent = [
      const Color(0xFF6366F1),
      const Color(0xFF10B981),
      const Color(0xFFF59E0B),
    ][index % 3];

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
      child: Column(
        children: [
          const SizedBox(height: 8),
          // modern icon orb
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [primaryColor, accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryColor.withOpacity(0.22),
                  blurRadius: 34,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Icon(data.icon, size: 64, color: Colors.white),
          ),
          const SizedBox(height: 26),

          Text(
            data.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
              height: 1.05,
            ),
          ),
          const SizedBox(height: 12),

          Text(
            data.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF4B5563),
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),

          const Spacer(),

          // little “benefit chips”
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              _Chip(text: 'Rýchle termíny', icon: Icons.flash_on_rounded, color: primaryColor),
              _Chip(text: 'Poznámky', icon: Icons.edit_note_rounded, color: accent),
              _Chip(text: 'Prehľad', icon: Icons.view_timeline_rounded, color: const Color(0xFF111827)),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _Chip({
    required this.text,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: color,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
