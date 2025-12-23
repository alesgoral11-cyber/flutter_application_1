import 'package:flutter/material.dart';

enum OrdersFilter { pending, done }
enum OrdersRange { all, today, upcoming }

String formatRange(DateTimeRange r) {
  String f(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  return '${f(r.start)} – ${f(r.end)}';
}

String formatDateTime(DateTime dt) {
  final months = [
    'Jan','Feb','Mar','Apr','Máj','Jún','Júl','Aug','Sep','Okt','Nov','Dec'
  ];
  final m = months[dt.month - 1];
  final h = dt.hour.toString().padLeft(2, '0');
  final minute = dt.minute.toString().padLeft(2, '0');
  return '$m ${dt.day}, $h:$minute';
}
