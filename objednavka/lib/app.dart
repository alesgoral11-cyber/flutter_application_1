import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'theme.dart';
import 'services.dart' hide parseHexColor; // skryjeme parseHexColor zo services.dart

import 'screens/auth_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/pin_lock_screen.dart';
import 'screens/pin_settings_screen.dart';

class RezervoApp extends StatefulWidget {
  const RezervoApp({super.key});

  @override
  State<RezervoApp> createState() => _RezervoAppState();
}

class _RezervoAppState extends State<RezervoApp> {
  bool _loading = true;
  int? _userId;
  String? _token;
  String? _userName;
  String? _role;
  String _primaryColorHex = '#6366F1';

  String? _pinCode;
  bool _pinVerified = false;

  @override
  void initState() {
    super.initState();
    _initFromPrefs();
  }

  Future<void> _initFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getInt('user_id');
      _token = prefs.getString('token');
      _userName = prefs.getString('user_name');
      _role = prefs.getString('role');
      _primaryColorHex = prefs.getString('primary_color') ?? '#6366F1';
      _pinCode = prefs.getString('pin_code');
      _pinVerified = _pinCode == null || _pinCode!.isEmpty;
      _loading = false;
    });
  }

  Future<void> _handleLoggedIn(AuthResult result) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', result.userId);
    await prefs.setString('token', result.token);
    await prefs.setString('user_name', result.name);
    await prefs.setString('role', result.role);
    await prefs.setString('primary_color', result.primaryColorHex);

    setState(() {
      _userId = result.userId;
      _token = result.token;
      _userName = result.name;
      _role = result.role;
      _primaryColorHex = result.primaryColorHex;
    });
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('token');
    await prefs.remove('user_name');
    await prefs.remove('role');
    await prefs.remove('pin_code');

    setState(() {
      _userId = null;
      _token = null;
      _userName = null;
      _role = null;
      _pinCode = null;
      _pinVerified = false;
    });
  }

  Future<void> _savePin(String? newPin) async {
    final prefs = await SharedPreferences.getInstance();
    if (newPin == null || newPin.isEmpty) {
      await prefs.remove('pin_code');
    } else {
      await prefs.setString('pin_code', newPin);
    }
    setState(() {
      _pinCode = newPin;
      _pinVerified = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = parseHexColor(_primaryColorHex);

    if (_loading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    Widget home;
    if (_userId == null || _token == null) {
     home = AuthScreen(primaryColor: Colors.indigo);

    } else {
      if (_pinCode != null &&
          _pinCode!.isNotEmpty &&
          _pinVerified == false) {
        home = PinLockScreen(
          userName: _userName,
          pinCode: _pinCode!,
          onUnlocked: () async {
            setState(() => _pinVerified = true);
          },
          onLogout: _logout,
        );
      } else {
        home = Container(
          // POZOR: bez const, kvôli gradientu
          decoration: BoxDecoration(gradient: kBackgroundGradient),
          child: OrdersScreen(
            onLogout: _logout,
            onOpenSecurity: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => PinSettingsScreen(
                    currentPin: _pinCode,
                    onSavePin: _savePin,
                  ),
                ),
              );
            },
            userName: _userName,
            role: _role,
            userId: _userId!,
            token: _token!,
          ),
        );
      }
    }

    return MaterialApp(
      title: 'Rezervo – objednávky',
      debugShowCheckedModeBanner: false,
      theme: buildRezervoTheme(primaryColor),
      home: home,
    );
  }
}
