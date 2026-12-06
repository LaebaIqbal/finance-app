import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../services/pin_service.dart';

enum PinMode {
  unlock, // PIN eingeben, um "My profile" zu öffnen
  create, // neue PIN festlegen (2x eingeben)
  change, // alte PIN prüfen, dann neue festlegen
}

// Gibt beim Schließen true zurück, wenn alles geklappt hat.
class PinScreen extends StatefulWidget {
  final PinMode mode;
  const PinScreen({super.key, required this.mode});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

enum _Step { enterCurrent, enterNew, confirmNew }

class _PinScreenState extends State<PinScreen> {
  static const pinLength = 4;

  String entered = '';
  String? newPin; // erste Eingabe beim Festlegen
  String? error;
  late _Step step;

  @override
  void initState() {
    super.initState();
    step = widget.mode == PinMode.create ? _Step.enterNew : _Step.enterCurrent;
  }

  String get title {
    switch (step) {
      case _Step.enterCurrent:
        return widget.mode == PinMode.change ? "Enter current PIN" : "Enter your PIN";
      case _Step.enterNew:
        return widget.mode == PinMode.change ? "Choose a new PIN" : "Create a PIN";
      case _Step.confirmNew:
        return "Confirm your PIN";
    }
  }

  void onDigit(String digit) {
    if (entered.length >= pinLength) return;
    setState(() {
      entered += digit;
      error = null;
    });
    if (entered.length == pinLength) onComplete();
  }

  void onDelete() {
    if (entered.isEmpty) return;
    setState(() => entered = entered.substring(0, entered.length - 1));
  }

  Future<void> onComplete() async {
    final pin = entered;
    // Kurz warten, damit man den 4. Punkt noch gefüllt sieht.
    await Future.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;

    switch (step) {
      case _Step.enterCurrent:
        if (!PinService.verify(pin)) {
          setState(() {
            entered = '';
            error = "Wrong PIN";
          });
          return;
        }
        if (widget.mode == PinMode.unlock) {
          Navigator.pop(context, true);
        } else {
          setState(() {
            entered = '';
            step = _Step.enterNew;
          });
        }
      case _Step.enterNew:
        setState(() {
          newPin = pin;
          entered = '';
          step = _Step.confirmNew;
        });
      case _Step.confirmNew:
        if (pin != newPin) {
          setState(() {
            entered = '';
            newPin = null;
            step = _Step.enterNew;
            error = "PINs didn't match – try again";
          });
          return;
        }
        await PinService.setPin(pin);
        if (mounted) Navigator.pop(context, true);
    }
  }

  Future<void> forgotPin() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Forgot PIN?"),
        content: const Text(
          "The PIN can't be recovered. You can reset it, but this deletes ALL data "
          "of \"My profile\" (spendings, budgets, pots). This cannot be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete data & reset", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await PinService.resetPinAndDeleteData(Profile.me.boxName);
    if (!mounted) return;
    setState(() {
      entered = '';
      error = null;
      step = _Step.enterNew; // direkt neue PIN festlegen
    });
  }

  Widget dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(pinLength, (i) {
        final filled = i < entered.length;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: filled ? Colors.white : Colors.transparent,
            border: Border.all(color: error != null ? Colors.redAccent : Colors.white, width: 2),
          ),
        );
      }),
    );
  }

  Widget padKey(String label, {VoidCallback? onTap, Widget? child}) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Material(
        color: label.isEmpty ? Colors.transparent : Colors.white.withValues(alpha: 0.15),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: child ??
                Text(label,
                    style: const TextStyle(
                        fontSize: 28, color: Colors.white, fontWeight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }

  Widget keypad() {
    Widget row(List<Widget> keys) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: keys),
        );
    Widget digit(String d) => padKey(d, onTap: () => onDigit(d));

    return Column(
      children: [
        row([digit('1'), digit('2'), digit('3')]),
        row([digit('4'), digit('5'), digit('6')]),
        row([digit('7'), digit('8'), digit('9')]),
        row([
          padKey(''),
          digit('0'),
          padKey('⌫',
              onTap: onDelete,
              child: const Icon(Icons.backspace_outlined, color: Colors.white)),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4C1D95), Colors.deepPurple, Colors.purpleAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              children: [
                const Spacer(),
                const Icon(Icons.lock_outline, size: 44, color: Colors.white),
                const SizedBox(height: 16),
                Text(title,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 28),
                dots(),
                const SizedBox(height: 16),
                SizedBox(
                  height: 20,
                  child: error != null
                      ? Text(error!, style: const TextStyle(color: Colors.white))
                      : null,
                ),
                const Spacer(),
                keypad(),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: step == _Step.enterCurrent
                      ? TextButton(
                          onPressed: forgotPin,
                          child: const Text("Forgot PIN?",
                              style: TextStyle(color: Colors.white70)),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
