import 'package:hive_flutter/hive_flutter.dart';
import 'savings_pot.dart';

// Hält alle Töpfe und das Einkommen – und speichert sie mit Hive.
class SavingsData {
  static List<SavingsPot> pots = [];
  static double monthlyIncome = 0; // z.B. BAföG

  static late Box _box;

  static Future<void> load(String boxName) async {
    // Gleiche Box wie bei den Ausgaben – Hive gibt die schon offene Box zurück.
    _box = await Hive.openBox(boxName);

    final savedPots = _box.get('pots', defaultValue: []) as List;
    pots = savedPots.map((m) => SavingsPot.fromMap(m as Map)).toList();

    monthlyIncome = (_box.get('monthlyIncome', defaultValue: 0.0) as num).toDouble();
  }

  static Future<void> save() async {
    await _box.put('pots', pots.map((p) => p.toMap()).toList());
    await _box.put('monthlyIncome', monthlyIncome);
  }

  // ---- Summen ----

  static double _sumOf(PotType type) => pots
      .where((p) => p.type == type)
      .fold(0.0, (sum, p) => sum + p.currentValue);

  static double get availableMoney => _sumOf(PotType.account); // Girokonto + Kreditkarte
  static double get reservesTotal => _sumOf(PotType.reserve); // Notgroschen, BAföG-Rücklage
  static double get etfTotal => _sumOf(PotType.etf);
  static double get savedTotal => reservesTotal + etfTotal;
  static double get netWorth => availableMoney + savedTotal;

  static double get totalMonthlyContributions =>
      pots.fold(0.0, (sum, p) => sum + p.monthlyContribution);

  // Einkommen − alles, was monatlich gespart wird.
  // null = noch kein Einkommen eingetragen -> dann gilt das alte Standardbudget.
  static double? get automaticBudget =>
      monthlyIncome > 0 ? monthlyIncome - totalMonthlyContributions : null;
}
