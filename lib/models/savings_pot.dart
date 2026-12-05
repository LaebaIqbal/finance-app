// Art eines Topfes – bestimmt, wie die App damit rechnet.
enum PotType {
  account, // Girokonto, Kreditkarte
  reserve, // Notgroschen, BAföG-Rücklage
  etf;

  String get displayName {
    switch (this) {
      case PotType.account:
        return 'Account';
      case PotType.reserve:
        return 'Reserve';
      case PotType.etf:
        return 'ETF';
    }
  }
}

// Ein "Topf": ein Konto, eine Rücklage oder ein ETF-Sparplan.
class SavingsPot {
  String name;
  PotType type;
  double balance; // Kontostand (bei ETF nicht benutzt)
  double monthlyContribution; // wie viel jeden Monat reinkommt
  double? shares; // nur ETF: Anzahl Anteile
  double? pricePerShare; // nur ETF: aktueller Kurs
  String? ticker; // nur ETF: Börsenkürzel, z.B. "VWCE.DE"
  DateTime? priceUpdatedAt; // wann der Kurs zuletzt geladen wurde

  SavingsPot({
    required this.name,
    required this.type,
    this.balance = 0,
    this.monthlyContribution = 0,
    this.shares,
    this.pricePerShare,
    this.ticker,
    this.priceUpdatedAt,
  });

  // Aktueller Wert: bei ETF Anteile × Kurs, sonst der Kontostand.
  double get currentValue {
    if (type == PotType.etf) {
      return (shares ?? 0) * (pricePerShare ?? 0);
    }
    return balance;
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'type': type.name,
      'balance': balance,
      'monthlyContribution': monthlyContribution,
      'shares': shares,
      'pricePerShare': pricePerShare,
      'ticker': ticker,
      'priceUpdatedAt': priceUpdatedAt?.toIso8601String(),
    };
  }

  factory SavingsPot.fromMap(Map map) {
    return SavingsPot(
      name: map['name'] as String,
      type: PotType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => PotType.reserve,
      ),
      balance: (map['balance'] as num?)?.toDouble() ?? 0,
      monthlyContribution: (map['monthlyContribution'] as num?)?.toDouble() ?? 0,
      shares: (map['shares'] as num?)?.toDouble(),
      pricePerShare: (map['pricePerShare'] as num?)?.toDouble(),
      ticker: map['ticker'] as String?,
      priceUpdatedAt: map['priceUpdatedAt'] == null
          ? null
          : DateTime.parse(map['priceUpdatedAt'] as String),
    );
  }
}
