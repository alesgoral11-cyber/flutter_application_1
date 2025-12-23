import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models.dart';

class CreateOrderFlowScreen extends StatefulWidget {
  final OrderItem? initialOrder;
  final Customer? initialCustomer;
  final List<Customer> customers;

  const CreateOrderFlowScreen({
    super.key,
    this.initialOrder,
    this.initialCustomer,
    required this.customers,
  });

  @override
  State<CreateOrderFlowScreen> createState() => _CreateOrderFlowScreenState();
}

class _CreateOrderFlowScreenState extends State<CreateOrderFlowScreen> {
  int _step = 1;

  String _name = '';
  String _phone = '';
  DateTime? _dateTime;
  String _note = '';

  String? _editingId;
  OrderStatus _editingStatus = OrderStatus.pending;
  Customer? _selectedCustomer;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _customerNotesController = TextEditingController();
  final TextEditingController _timeController = TextEditingController();

  final ScrollController _scroll = ScrollController();

  // ✅ Focus + auto scroll to field (mobile klavesnica fix)
  final _nameFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _customerNotesFocus = FocusNode();
  final _timeFocus = FocusNode();
  final _noteFocus = FocusNode();

  final _nameKey = GlobalKey();
  final _phoneKey = GlobalKey();
  final _customerNotesKey = GlobalKey();
  final _timeKey = GlobalKey();
  final _noteKey = GlobalKey();

  bool get _isEditing => _editingId != null;

  // ----- THEME -----
  static const _primary = Color(0xFF6366F1);
  static const _bg = Color(0xFFF7F8FC);
  static const _text = Color(0xFF111827);

  @override
  void initState() {
    super.initState();

    final now = DateTime.now().add(const Duration(minutes: 30));

    if (widget.initialOrder != null) {
      final o = widget.initialOrder!;
      _editingId = o.id;
      _editingStatus = o.status;
      _nameController.text = o.customerName;
      _phoneController.text = o.phone;
      _noteController.text = o.note;
      _dateTime = o.dateTime;
      _timeController.text = _formatTime(o.dateTime);
    } else {
      _dateTime = now;
      _timeController.text = _formatTime(now);
    }

    _selectedCustomer = widget.initialCustomer;
    if (_selectedCustomer != null) {
      _customerNotesController.text = _selectedCustomer!.notes;
      if (_nameController.text.isEmpty) _nameController.text = _selectedCustomer!.name;
      if (_phoneController.text.isEmpty) _phoneController.text = _selectedCustomer!.phone;
    }

    // ✅ auto scroll when focus
    _bindAutoScroll(_nameFocus, _nameKey);
    _bindAutoScroll(_phoneFocus, _phoneKey);
    _bindAutoScroll(_customerNotesFocus, _customerNotesKey);
    _bindAutoScroll(_timeFocus, _timeKey);
    _bindAutoScroll(_noteFocus, _noteKey);

    _nameController.addListener(() => setState(() {}));
  }

  void _bindAutoScroll(FocusNode focus, GlobalKey key) {
    focus.addListener(() {
      if (!focus.hasFocus) return;
      // počkaj kým sa otvorí klávesnica + prepočíta layout
      Future.delayed(const Duration(milliseconds: 220), () {
        final ctx = key.currentContext;
        if (ctx == null) return;
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: 0.25, // drž pole vyššie, aby bolo vidno aj label
        );
      });
    });
  }

  @override
  void dispose() {
    _scroll.dispose();

    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    _customerNotesController.dispose();
    _timeController.dispose();

    _nameFocus.dispose();
    _phoneFocus.dispose();
    _customerNotesFocus.dispose();
    _timeFocus.dispose();
    _noteFocus.dispose();

    super.dispose();
  }

  void _goBack() {
    FocusScope.of(context).unfocus();
    if (_step == 1) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step = 1);
      Future.microtask(() {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            0,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _pickDateTime() async {
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final initial = _dateTime ?? now;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(primary: _primary),
          ),
          child: child!,
        );
      },
    );

    if (date == null) return;

    final currentTime = _parseTime(_timeController.text.trim()) ??
        TimeOfDay.fromDateTime(_dateTime ?? now);

    setState(() {
      _dateTime = DateTime(
        date.year,
        date.month,
        date.day,
        currentTime.hour,
        currentTime.minute,
      );
    });
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Vyber dátum';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return 'Vyber čas';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  TimeOfDay? _parseTime(String value) {
    if (value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length != 2) return null;

    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);

    if (h == null || m == null) return null;
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;

    return TimeOfDay(hour: h, minute: m);
  }

  void _nextFromStep1() {
    _name = _nameController.text.trim();
    _phone = _phoneController.text.trim();

    if (_name.isEmpty || _phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vyplň meno a telefónne číslo.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _step = 2);

    Future.microtask(() {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Customer? _resolveCustomer() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final notes = _customerNotesController.text.trim();

    if (name.isEmpty) return null;

    if (_selectedCustomer != null) {
      return _selectedCustomer!.copyWith(name: name, phone: phone, notes: notes);
    }

    Customer? existing;
    for (final c in widget.customers) {
      if (c.name.toLowerCase() == name.toLowerCase()) {
        existing = c;
        break;
      }
    }

    if (existing != null) {
      return existing.copyWith(name: name, phone: phone, notes: notes);
    }

    return Customer(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      phone: phone,
      notes: notes,
    );
  }

  void _createOrUpdateOrder() {
    if (_dateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vyber dátum.')),
      );
      return;
    }

    final timeText = _timeController.text.trim();
    final time = _parseTime(timeText);

    if (time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Zadaj čas vo formáte HH:MM, napr. 14:30.')),
      );
      return;
    }

    final finalDateTime = DateTime(
      _dateTime!.year,
      _dateTime!.month,
      _dateTime!.day,
      time.hour,
      time.minute,
    );

    _note = _noteController.text.trim();
    _name = _nameController.text.trim();
    _phone = _phoneController.text.trim();

    final customer = _resolveCustomer();

    final order = OrderItem(
      id: _editingId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      customerName: _name,
      phone: _phone,
      dateTime: finalDateTime,
      note: _note,
      status: _editingStatus,
      customerId: customer?.id,
    );

    Navigator.of(context).pop(
      OrderWithCustomerResult(order: order, customer: customer),
    );
  }

  List<Customer> _suggestedCustomers() {
    final q = _nameController.text.trim().toLowerCase();
    if (q.length < 2) return [];
    return widget.customers.where((c) => c.name.toLowerCase().contains(q)).take(5).toList();
  }

  // ---------- UI HELPERS ----------
  InputDecoration _dec({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _primary, width: 1.6),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            blurRadius: 18,
            offset: const Offset(0, 8),
            color: Colors.black.withOpacity(0.06),
          )
        ],
        border: Border.all(color: Colors.grey.shade100),
      ),
      padding: const EdgeInsets.all(14),
      child: child,
    );
  }

  Widget _buildHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            _primary.withOpacity(0.12),
            const Color(0xFFFACC15).withOpacity(0.12),
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                  color: Colors.black.withOpacity(0.06),
                )
              ],
            ),
            child: Icon(icon, color: _primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _text,
                    )),
                const SizedBox(height: 4),
                Text(subtitle, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(1),
        const SizedBox(width: 8),
        _dot(2),
      ],
    );
  }

  Widget _dot(int step) {
    final isActive = _step == step;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isActive ? 22 : 10,
      height: 7,
      decoration: BoxDecoration(
        color: isActive ? _primary : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStep1 = _step == 1;

    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _text),
          onPressed: _goBack,
        ),
        centerTitle: true,
        title: _buildStepIndicator(),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(), // ✅ tap mimo = zavri klávesnicu
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bottomInset = MediaQuery.of(context).viewInsets.bottom;

              return AnimatedPadding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: SingleChildScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: isStep1 ? _buildStep1() : _buildStep2(),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    final suggestions = _suggestedCustomers();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(
          icon: Icons.person_outline,
          title: 'Zákazník',
          subtitle: _isEditing
              ? 'Uprav meno a telefón zákazníka'
              : 'Zadaj meno, telefón a prípadné preferencie',
        ),
        const SizedBox(height: 14),

        _card(
          child: Column(
            children: [
              KeyedSubtree(
                key: _nameKey,
                child: TextField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _phoneFocus.requestFocus(),
                  style: const TextStyle(fontSize: 15, color: _text),
                  decoration: _dec(
                    label: 'Meno a priezvisko',
                    hint: 'napr. Jana Nováková',
                    icon: Icons.badge_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (suggestions.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAFAFF),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _primary.withOpacity(0.18)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 10, left: 12, right: 12, bottom: 6),
                        child: Text(
                          'Nájdení stáli zákazníci',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF6B7280)),
                        ),
                      ),
                      const Divider(height: 1),
                      ...suggestions.map(
                        (c) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
                          title: Text(c.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                          subtitle: c.phone.isNotEmpty ? Text(c.phone, style: const TextStyle(fontSize: 12)) : null,
                          onTap: () {
                            setState(() {
                              _selectedCustomer = c;
                              _nameController.text = c.name;
                              _phoneController.text = c.phone;
                              _customerNotesController.text = c.notes;
                            });
                            FocusScope.of(context).unfocus();
                          },
                        ),
                      ),
                    ],
                  ),
                ),

              KeyedSubtree(
                key: _phoneKey,
                child: TextField(
                  controller: _phoneController,
                  focusNode: _phoneFocus,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _customerNotesFocus.requestFocus(),
                  style: const TextStyle(fontSize: 15, color: _text),
                  decoration: _dec(
                    label: 'Telefón',
                    hint: 'napr. +421 900 123 456',
                    icon: Icons.phone_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              KeyedSubtree(
                key: _customerNotesKey,
                child: TextField(
                  controller: _customerNotesController,
                  focusNode: _customerNotesFocus,
                  maxLines: 2,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 14, color: _text),
                  decoration: _dec(
                    label: 'Profil zákazníka (preferencie...)',
                    hint: 'napr. „krátky strih, citlivá pokožka…“',
                    icon: Icons.notes_outlined,
                  ),
                ),
              ),
            ],
          ),
        ),

        const Spacer(),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _nextFromStep1,
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            child: Text(
              _isEditing ? 'Pokračovať' : 'Ďalej',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(
          icon: Icons.calendar_today_outlined,
          title: 'Termín a popis',
          subtitle: _isEditing ? 'Uprav dátum, čas a popis objednávky' : 'Vyber dátum, čas a dopíš krátky popis',
        ),
        const SizedBox(height: 14),

        _card(
          child: Column(
            children: [
              InkWell(
                onTap: _pickDateTime,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200),
                    color: Colors.white,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_outlined, color: _primary),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Dátum',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _text),
                        ),
                      ),
                      Text(
                        _formatDate(_dateTime),
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _text),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              KeyedSubtree(
                key: _timeKey,
                child: TextField(
                  controller: _timeController,
                  focusNode: _timeFocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _noteFocus.requestFocus(),
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    const _TimeInputFormatter(),
                  ],
                  style: const TextStyle(fontSize: 15, color: _text),
                  decoration: _dec(
                    label: 'Čas',
                    hint: 'napr. 14:30',
                    icon: Icons.schedule_outlined,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              KeyedSubtree(
                key: _noteKey,
                child: TextField(
                  controller: _noteController,
                  focusNode: _noteFocus,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  style: const TextStyle(fontSize: 14, color: _text),
                  decoration: _dec(
                    label: 'Popis objednávky',
                    hint: 'napr. strih + farbenie, poznámky…',
                    icon: Icons.edit_note_outlined,
                  ),
                ),
              ),
            ],
          ),
        ),

        const Spacer(),
        const SizedBox(height: 14),

        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _createOrUpdateOrder,
            style: FilledButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            ),
            child: Text(
              _isEditing ? 'Uložiť zmeny' : 'Vytvoriť objednávku',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

/// ✅ Formatter: píšeš 4 čísla -> automaticky spraví HH:MM
/// Príklad: "1430" -> "14:30"
class _TimeInputFormatter extends TextInputFormatter {
  const _TimeInputFormatter();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');

    // max 4 čísla (HHMM)
    final clipped = digits.length > 4 ? digits.substring(0, 4) : digits;

    String out;
    if (clipped.length <= 2) {
      out = clipped;
    } else {
      out = '${clipped.substring(0, 2)}:${clipped.substring(2)}';
    }

    return TextEditingValue(
      text: out,
      selection: TextSelection.collapsed(offset: out.length),
    );
  }
}
