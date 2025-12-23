import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'theme.dart';
import 'http_overrides.dart';

import 'session_store.dart';

import 'screens/rezervo_entry_screen.dart';
import 'screens/orders/orders_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ iba mimo webu (Android 7 fix)
  if (!kIsWeb) {
    await MyHttpOverrides.init();
  }

  runApp(const RezervoApp());
}

class RezervoApp extends StatelessWidget {
  const RezervoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF6366F1);

    // ✅ LIGHT: biele pozadie
    final light = buildRezervoTheme(primaryColor).copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF9FAFB),
      canvasColor: Colors.white,
      dialogBackgroundColor: Colors.white,
    );

    // ✅ DARK: aj tak svetlé (aby nebolo čierne pozadie nikde)
    final forcedWhiteDark = buildRezervoDarkTheme(primaryColor).copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF9FAFB),
      canvasColor: Colors.white,
      dialogBackgroundColor: Colors.white,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rezervo',

      theme: light,
      darkTheme: forcedWhiteDark,

      // 🔒 vždy svetlá appka (biznis app, žiadne čierne pozadia)
      themeMode: ThemeMode.light,

      // ✅ tu je najdôležitejšie: rozhodne či si prihlásený
      home: const SessionGate(defaultPrimaryColor: primaryColor),
    );
  }
}

class SessionGate extends StatefulWidget {
  final Color defaultPrimaryColor;
  const SessionGate({super.key, required this.defaultPrimaryColor});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  Session? _session;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final s = await SessionStore.load();
    if (!mounted) return;
    setState(() {
      _session = s;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await SessionStore.clear();
    if (!mounted) return;
    setState(() => _session = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // ✅ Ak je session uložená -> rovno OrdersScreen
    if (_session != null) {
      return Container(
        decoration: const BoxDecoration(gradient: kBackgroundGradient),
        child: OrdersScreen(
          userId: _session!.userId,
          token: _session!.token,
          userName: _session!.name,
          role: _session!.role,
          onLogout: () async => _logout(),
        ),
      );
    }

    // ❗ Inak -> Entry/Login
    return RezervoEntryScreen(primaryColor: widget.defaultPrimaryColor);
  }
}
