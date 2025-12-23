import 'package:flutter/material.dart';

class PinSettingsScreen extends StatefulWidget {
  final String? currentPin;
  final Future<void> Function(String? newPin) onSavePin;

  const PinSettingsScreen({
    super.key,
    required this.currentPin,
    required this.onSavePin,
  });

  @override
  State<PinSettingsScreen> createState() => _PinSettingsScreenState();
}

class _PinSettingsScreenState extends State<PinSettingsScreen> {
  final TextEditingController _oldPinCtrl = TextEditingController();
  final TextEditingController _newPinCtrl = TextEditingController();
  final TextEditingController _newPinAgainCtrl = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _oldPinCtrl.dispose();
    _newPinCtrl.dispose();
    _newPinAgainCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      if (widget.currentPin != null && widget.currentPin!.isNotEmpty) {
        if (_oldPinCtrl.text.trim() != widget.currentPin) {
          setState(() => _error = 'Pôvodný PIN nesedí.');
          return;
        }
      }

      final newPin = _newPinCtrl.text.trim();
      final again = _newPinAgainCtrl.text.trim();

      if (newPin.isEmpty && again.isEmpty) {
        // zmazanie PINu
        await widget.onSavePin(null);
        if (!mounted) return;
        Navigator.of(context).pop();
        return;
      }

      if (newPin.length < 4) {
        setState(() => _error = 'PIN musí mať aspoň 4 číslice.');
        return;
      }

      if (newPin != again) {
        setState(() => _error = 'Nový PIN a potvrdenie sa nezhodujú.');
        return;
      }

      await widget.onSavePin(newPin);
      if (!mounted) return;
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPin = widget.currentPin != null && widget.currentPin!.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'PIN a zabezpečenie',
          style: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF111827)),
      ),
      backgroundColor: const Color(0xFFF9FAFB),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Chráň svoju aplikáciu PIN kódom. Pri ďalšom spustení bude treba zadať PIN, aby sa zobrazili objednávky.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF4B5563),
              ),
            ),
            const SizedBox(height: 20),
            if (hasPin) ...[
              TextField(
                controller: _oldPinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Aktuálny PIN',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide(color: Colors.indigo.shade100),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _newPinCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration: InputDecoration(
                labelText: hasPin ? 'Nový PIN (alebo nechaj prázdne)' : 'Nový PIN',
                hintText: 'napr. 2580',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: Colors.indigo.shade100),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _newPinAgainCtrl,
              keyboardType: TextInputType.number,
              obscureText: true,
              decoration: InputDecoration(
                labelText: hasPin
                    ? 'Zopakuj nový PIN (alebo nechaj prázdne)'
                    : 'Zopakuj nový PIN',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: Colors.indigo.shade100),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              hasPin
                  ? 'Ak necháš obidve polia pre nový PIN prázdne, PIN sa zruší.'
                  : 'PIN môžeš kedykoľvek neskôr zmeniť alebo zrušiť.',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: const TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Uložiť'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
