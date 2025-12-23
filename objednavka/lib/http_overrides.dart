import 'dart:io';
import 'package:flutter/services.dart';

class MyHttpOverrides extends HttpOverrides {
  static Future<void> init() async {
    final data = await rootBundle.load('assets/certs/isrgrootx1.pem');
    final bytes = data.buffer.asUint8List();

    final sc = SecurityContext(withTrustedRoots: true);
    sc.setTrustedCertificatesBytes(bytes);

    HttpOverrides.global = _ScopedHttpOverrides(sc);
  }
}

class _ScopedHttpOverrides extends HttpOverrides {
  final SecurityContext sc;
  _ScopedHttpOverrides(this.sc);

  @override
  HttpClient createHttpClient(SecurityContext? _) {
    return super.createHttpClient(sc);
  }
}
