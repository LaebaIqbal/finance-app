import 'package:flutter_test/flutter_test.dart';
import 'package:finance_app/models/savings_pot.dart';

void main() {
  test('ETF-Wert ist Anteile × Kurs', () {
    final pot = SavingsPot(name: 'ETF', type: PotType.etf, shares: 3.5, pricePerShare: 120);
    expect(pot.currentValue, 420.0);
  });

  test('Konto-Wert ist der Kontostand, auch negativ', () {
    final pot = SavingsPot(name: 'Kreditkarte', type: PotType.account, balance: -45);
    expect(pot.currentValue, -45.0);
  });

  test('toMap und fromMap ergeben wieder denselben Topf', () {
    final original = SavingsPot(
      name: 'ETF Sparplan',
      type: PotType.etf,
      monthlyContribution: 50,
      shares: 3.5,
      pricePerShare: 120,
    );
    final copy = SavingsPot.fromMap(original.toMap());

    expect(copy.name, 'ETF Sparplan');
    expect(copy.type, PotType.etf);
    expect(copy.monthlyContribution, 50);
    expect(copy.currentValue, 420.0);
  });
}
