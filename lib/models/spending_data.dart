import 'package:hive_flutter/hive_flutter.dart';
import 'spending.dart';
import 'savings_data.dart';    
                                              
                                                                             
    class SpendingData {                                                     
        static double defaultMonthlyBudget = 170.0;    
        static Map<int, double> monthlyBudgetOverrides = {};
        static double getMonthlyBudget(DateTime month) {
        final key = month.year * 12 + month.month;
        // 1. Für diesen Monat selbst geändert?  2. Automatisch aus Einkommen − Sparen  3. Standardwert
        return monthlyBudgetOverrides[key] ?? SavingsData.automaticBudget ?? defaultMonthlyBudget;
        }    
        static void updateMonthlyBudget(DateTime month, double newBudget) {
          if (newBudget >= 0) {
            final key = month.year * 12 + month.month;
            monthlyBudgetOverrides[key] = newBudget;
            save();
          }
        }

        static bool hasBudgetOverride(DateTime month) =>
            monthlyBudgetOverrides.containsKey(month.year * 12 + month.month);

        // Entfernt die manuelle Änderung -> der Monat nutzt wieder das automatische Budget.
        static void resetMonthlyBudget(DateTime month) {
          monthlyBudgetOverrides.remove(month.year * 12 + month.month);
          save();
        }                       
                                                                             
      static List<Spending> spendings = [];

      // ---- Speichern mit Hive (nur lokal auf dem Gerät) ----
      static late Box _box;

      // Wird einmal beim App-Start aufgerufen: öffnet die Box und lädt alles.
      static Future<void> load(String boxName) async {
        _box = await Hive.openBox(boxName);

        final savedSpendings = _box.get('spendings', defaultValue: []) as List;
        spendings = savedSpendings.map((m) => Spending.fromMap(m as Map)).toList();

        final savedOverrides = _box.get('budgetOverrides', defaultValue: {}) as Map;
        monthlyBudgetOverrides = savedOverrides.map(
          (key, value) => MapEntry(key as int, (value as num).toDouble()),
        );
      }

      // Schreibt die aktuellen Daten in die Box.
      static Future<void> save() async {
        await _box.put('spendings', spendings.map((s) => s.toMap()).toList());
        await _box.put('budgetOverrides', monthlyBudgetOverrides);
      }       

      // Wiederkehrende Kosten filtern                                                                       
    static List<Spending> get recurringSpendings =>                                                        
        spendings.where((s) => s.isRecurring).toList();                                                    
                                                                                                           
    // Summe aller Fixkosten                                                                               
    static double get totalRecurring =>                                                                    
        recurringSpendings.fold(0.0, (sum, item) => sum + item.amount);                                    
                                                                                                           
    // Wie viel Prozent des Budgets sind durch Fixkosten gebunden?                                         
    static double get fixedBudgetPercentage =>                                                             
        getMonthlyBudget(DateTime.now()) > 0 ? (totalRecurring / getMonthlyBudget(DateTime.now())) * 100 : 0;                                                               
                                                                             
      // Alle Ausgaben, die in einem bestimmten Monat zählen (inkl. laufender Fixkosten).
      static List<Spending> spendingsForMonth(DateTime month) {
        final monthKey = month.year * 12 + month.month;
        return spendings.where((s) {
          final startKey = s.date.year * 12 + s.date.month;
          if (s.isRecurring) {
            if (monthKey < startKey) return false;
            if (s.endDate != null && monthKey > s.endDate!.year * 12 + s.endDate!.month) return false;
            return true;
          }
          return monthKey == startKey;
        }).toList();
      }

      static double spentInMonth(DateTime month) =>
          spendingsForMonth(month).fold(0.0, (sum, item) => sum + item.amount);

      // Ausgaben im aktuellen Monat
      static double get totalSpent => spentInMonth(DateTime.now());

      // Verbleibendes Budget im aktuellen Monat
      static double get remainingBudget => getMonthlyBudget(DateTime.now()) - totalSpent;

      // Summe pro Kategorie im aktuellen Monat
      static Map<SpendingCategory, double> get categoryTotals {
        final Map<SpendingCategory, double> map = {};
        for (var spending in spendingsForMonth(DateTime.now())) {
          map[spending.category] = (map[spending.category] ?? 0.0) + spending.amount;
        }
        return map;
      }
    }
