import 'package:flutter/material.dart';
import '../models/savings_pot.dart';
import '../models/savings_data.dart';
import '../services/etf_price_service.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  bool isLoadingPrices = false;

  @override
  void initState() {
    super.initState();
    // Beim Öffnen der Seite direkt die aktuellen ETF-Kurse holen.
    refreshEtfPrices();
  }

  String euro(double value) => "€ ${value.toStringAsFixed(2)}";

  double? parseNumber(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  // ─── ETF-Kurse aktualisieren ───
  Future<void> refreshEtfPrices() async {
    final etfs = SavingsData.pots
        .where((p) => p.type == PotType.etf && (p.ticker ?? '').isNotEmpty)
        .toList();
    if (etfs.isEmpty) return;

    setState(() => isLoadingPrices = true);
    final failed = <String>[];

    for (final pot in etfs) {
      final price = await EtfPriceService.fetchPriceInEur(pot.ticker!);
      if (price != null) {
        pot.pricePerShare = price;
        pot.priceUpdatedAt = DateTime.now();
      } else {
        failed.add(pot.ticker!);
      }
    }
    await SavingsData.save();

    if (!mounted) return;
    setState(() => isLoadingPrices = false);
    if (failed.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Could not load price for ${failed.join(', ')}. "
            "Use a Xetra ticker in EUR, e.g. VWCE.DE",
          ),
        ),
      );
    }
  }

  // ─── Einkommen bearbeiten ───
  void showEditIncomeSheet() {
    final controller = TextEditingController(
      text: SavingsData.monthlyIncome > 0
          ? SavingsData.monthlyIncome.toStringAsFixed(2)
          : '',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Monthly income",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: "BAföG per month in €",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  final income = parseNumber(controller.text);
                  if (income != null && income >= 0) {
                    setState(() => SavingsData.monthlyIncome = income);
                    SavingsData.save();
                  }
                  Navigator.pop(context);
                },
                child: const Text("Save", style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Topf hinzufügen / bearbeiten ───
  void openPotSheet({SavingsPot? potToEdit}) {
    final isEditing = potToEdit != null;
    PotType selectedType = potToEdit?.type ?? PotType.account;

    String numText(double? v) => v == null ? '' : v.toString();

    final nameController = TextEditingController(text: potToEdit?.name ?? '');
    final balanceController = TextEditingController(text: numText(potToEdit?.balance));
    final contributionController = TextEditingController(
      text: isEditing && potToEdit.monthlyContribution > 0
          ? potToEdit.monthlyContribution.toString()
          : '',
    );
    final tickerController = TextEditingController(text: potToEdit?.ticker ?? '');
    final sharesController = TextEditingController(text: numText(potToEdit?.shares));
    final priceController = TextEditingController(text: numText(potToEdit?.pricePerShare));

    InputDecoration field(String label, {String? hint}) => InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        );
    const numberKeyboard = TextInputType.numberWithOptions(decimal: true, signed: true);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final isEtf = selectedType == PotType.etf;
            final isAccount = selectedType == PotType.account;

            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing ? "Edit pot" : "Add new pot",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Art des Topfes
                    SegmentedButton<PotType>(
                      segments: PotType.values
                          .map((t) => ButtonSegment(value: t, label: Text(t.displayName)))
                          .toList(),
                      selected: {selectedType},
                      onSelectionChanged: (selection) {
                        setModalState(() => selectedType = selection.first);
                      },
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: nameController,
                      decoration: field(
                        "Name",
                        hint: isEtf
                            ? "e.g. MSCI World"
                            : isAccount
                                ? "e.g. Girokonto, Kreditkarte"
                                : "e.g. Notgroschen, BAföG-Rücklage",
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Konto / Rücklage: Kontostand.  ETF: Kürzel, Anteile, Kurs.
                    if (!isEtf)
                      TextField(
                        controller: balanceController,
                        keyboardType: numberKeyboard,
                        decoration: field(
                          "Current balance in €",
                          hint: isAccount ? "negative for credit card debt" : null,
                        ),
                      ),
                    if (isEtf) ...[
                      TextField(
                        controller: tickerController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: field("Ticker (Xetra)", hint: "e.g. VWCE.DE"),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: sharesController,
                        keyboardType: numberKeyboard,
                        decoration: field("Number of shares (from your broker)"),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: priceController,
                        keyboardType: numberKeyboard,
                        decoration: field(
                          "Price per share in €",
                          hint: "loaded automatically if ticker is set",
                        ),
                      ),
                    ],

                    // Monatlicher Sparbetrag – nicht bei normalen Konten.
                    if (!isAccount) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: contributionController,
                        keyboardType: numberKeyboard,
                        decoration: field(
                          isEtf ? "Savings plan per month in €" : "Saved per month in €",
                          hint: "is subtracted from your budget",
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () {
                        final name = nameController.text.trim();
                        if (name.isEmpty) return;

                        final ticker = tickerController.text.trim().toUpperCase();
                        final pot = potToEdit ?? SavingsPot(name: name, type: selectedType);
                        pot
                          ..name = name
                          ..type = selectedType
                          ..balance = isEtf ? 0 : (parseNumber(balanceController.text) ?? 0)
                          ..monthlyContribution =
                              isAccount ? 0 : (parseNumber(contributionController.text) ?? 0)
                          ..ticker = isEtf && ticker.isNotEmpty ? ticker : null
                          ..shares = isEtf ? parseNumber(sharesController.text) : null
                          ..pricePerShare = isEtf ? parseNumber(priceController.text) : null;

                        setState(() {
                          if (!isEditing) SavingsData.pots.add(pot);
                        });
                        SavingsData.save();
                        Navigator.pop(context);

                        // Bei ETF mit Kürzel gleich den aktuellen Kurs laden.
                        if (pot.ticker != null) refreshEtfPrices();
                      },
                      child: Text(isEditing ? "Save changes" : "Add",
                          style: const TextStyle(fontSize: 16)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<bool> confirmDelete(SavingsPot pot) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete "${pot.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ─── UI-Bausteine ───

  Widget summaryRow(String label, double value) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Text(euro(value), style: const TextStyle(color: Colors.white, fontSize: 13)),
        ],
      ),
    );
  }

  Widget whiteCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget incomeRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 14,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }

  IconData iconFor(PotType type) {
    switch (type) {
      case PotType.account:
        return Icons.account_balance_wallet_outlined;
      case PotType.reserve:
        return Icons.savings_outlined;
      case PotType.etf:
        return Icons.show_chart;
    }
  }

  Widget potCard(SavingsPot pot) {
    final details = <String>[];
    if (pot.type == PotType.etf) {
      details.add(
        "${pot.shares ?? 0} shares × ${pot.pricePerShare != null ? euro(pot.pricePerShare!) : '?'}",
      );
    }
    if (pot.monthlyContribution > 0) {
      details.add("+ ${euro(pot.monthlyContribution)} / month");
    }

    return Dismissible(
      key: ObjectKey(pot),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDelete(pot),
      onDismissed: (_) {
        setState(() => SavingsData.pots.remove(pot));
        SavingsData.save();
      },
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 28),
      ),
      child: GestureDetector(
        onTap: () => openPotSheet(potToEdit: pot),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: whiteCard(
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.deepPurple.withValues(alpha: 0.1),
                  child: Icon(iconFor(pot.type), color: Colors.deepPurple),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(pot.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      if (details.isNotEmpty)
                        Text(details.join("  •  "),
                            style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ),
                Text(
                  euro(pot.currentValue),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: pot.currentValue < 0 ? Colors.red : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Abschnitt mit Überschrift für eine Topf-Art (nur wenn es Töpfe gibt).
  List<Widget> potSection(PotType type, String title) {
    final pots = SavingsData.pots.where((p) => p.type == type).toList();
    if (pots.isEmpty) return [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 8),
        child: Text(title,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: Colors.grey[700])),
      ),
      ...pots.map(potCard),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final budget = SavingsData.automaticBudget;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Savings"),
        actions: [
          if (isLoadingPrices)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: "Refresh ETF prices",
              onPressed: refreshEtfPrices,
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => openPotSheet(),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          // ─── 1. Gesamtvermögen ───
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.deepPurple, Colors.purpleAccent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Total wealth",
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 6),
                Text(
                  euro(SavingsData.netWorth),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                summaryRow("Accounts", SavingsData.availableMoney),
                summaryRow("Reserves", SavingsData.reservesTotal),
                summaryRow("ETFs", SavingsData.etfTotal),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ─── 2. Einkommen -> automatisches Budget ───
          GestureDetector(
            onTap: showEditIncomeSheet,
            child: whiteCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text("Monthly budget",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      const Spacer(),
                      Icon(Icons.edit, size: 16, color: Colors.grey[500]),
                    ],
                  ),
                  const Divider(),
                  if (budget == null)
                    Text(
                      "Tap to enter your BAföG – your budget will then be calculated automatically.",
                      style: TextStyle(color: Colors.grey[600]),
                    )
                  else ...[
                    incomeRow("Income (BAföG)", euro(SavingsData.monthlyIncome)),
                    incomeRow("− Savings per month",
                        euro(SavingsData.totalMonthlyContributions)),
                    const Divider(),
                    incomeRow("= Budget to spend", euro(budget), bold: true),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ─── 3. Töpfe ───
          const Text("Your pots",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          if (SavingsData.pots.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                "No pots yet. Tap + to add your Girokonto, Kreditkarte, Notgroschen, BAföG-Rücklage or ETF.",
                style: TextStyle(color: Colors.grey[600]),
              ),
            ),
          ...potSection(PotType.account, "ACCOUNTS"),
          ...potSection(PotType.reserve, "RESERVES"),
          ...potSection(PotType.etf, "ETFs"),
        ],
      ),
    );
  }
}
