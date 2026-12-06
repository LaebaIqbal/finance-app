import 'spending.dart';
import 'spending_data.dart';
import 'savings_data.dart';
import 'savings_pot.dart';

// Die zwei Profile der App. Jedes hat eine eigene Hive-Box,
// dadurch mischen sich die Daten nie.
enum Profile {
  me,
  demo;

  // "finance" ist der alte Box-Name -> deine bisherigen Daten bleiben erhalten.
  String get boxName => this == Profile.me ? 'finance' : 'finance_demo';

  String get displayName => this == Profile.me ? 'My profile' : 'Demo';
}

class ProfileManager {
  static Profile current = Profile.me;

  // Lädt die Daten des gewählten Profils.
  static Future<void> open(Profile profile) async {
    current = profile;
    await SpendingData.load(profile.boxName);
    await SavingsData.load(profile.boxName);

    // Demo startet jedes Mal frisch -> Änderungen beim Vorzeigen bleiben nicht hängen.
    if (profile == Profile.demo) {
      _fillDemoData();
      await SpendingData.save();
      await SavingsData.save();
    }
  }

  static void _fillDemoData() {
    final now = DateTime.now();
    DateTime day(int d, {int monthsAgo = 0}) => DateTime(now.year, now.month - monthsAgo, d);
    final today = now.day;

    SpendingData.monthlyBudgetOverrides = {};
    SpendingData.spendings = [
      // Fixkosten
      Spending(name: "Deutschlandticket", amount: 58, date: day(1, monthsAgo: 2),
          category: SpendingCategory.transport, isRecurring: true),
      Spending(name: "Spotify", amount: 6.99, date: day(3, monthsAgo: 2),
          category: SpendingCategory.subscriptions, isRecurring: true),
      Spending(name: "Handyvertrag", amount: 12.99, date: day(5, monthsAgo: 2),
          category: SpendingCategory.subscriptions, isRecurring: true),
      // Dieser Monat
      Spending(name: "Rewe", amount: 42.30, date: day(today), category: SpendingCategory.food),
      Spending(name: "Mensa", amount: 4.80, date: day(today > 1 ? today - 1 : 1),
          category: SpendingCategory.food),
      Spending(name: "Kino", amount: 12.50, date: day(today > 2 ? today - 2 : 1),
          category: SpendingCategory.leisure),
      Spending(name: "Buchhandlung", amount: 24.90, date: day(today > 3 ? today - 3 : 1),
          category: SpendingCategory.shopping),
      // Letzter Monat
      Spending(name: "Lidl", amount: 38.15, date: day(12, monthsAgo: 1), category: SpendingCategory.food),
      Spending(name: "Konzert", amount: 45, date: day(18, monthsAgo: 1), category: SpendingCategory.leisure),
      Spending(name: "Spende Tafel", amount: 10, date: day(20, monthsAgo: 1),
          category: SpendingCategory.donations),
    ];

    SavingsData.monthlyIncome = 950;
    SavingsData.pots = [
      SavingsPot(name: "Girokonto", type: PotType.account, balance: 1240.50),
      SavingsPot(name: "Kreditkarte", type: PotType.account, balance: -82.40),
      SavingsPot(name: "Notgroschen", type: PotType.reserve, balance: 1500, monthlyContribution: 50),
      SavingsPot(name: "BAföG-Rücklage", type: PotType.reserve, balance: 800, monthlyContribution: 40),
      SavingsPot(name: "MSCI World", type: PotType.etf, ticker: "EUNL.DE",
          shares: 12.5, pricePerShare: 105, monthlyContribution: 75),
    ];
  }
}
