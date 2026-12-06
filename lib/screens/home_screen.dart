import 'package:flutter/material.dart';
import 'spending_screen.dart';
import 'savings_screen.dart';
import '../models/spending.dart';
import '../models/spending_data.dart';
import '../models/savings_data.dart';
import '../models/profile.dart';
import 'login_screen.dart';
import 'pin_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // ─── Hilfsfunktionen ───

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good morning";
    if (hour < 18) return "Good afternoon";
    return "Good evening";
  }

  String get todayText {
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    final now = DateTime.now();
    return "${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}";
  }

  String euro(double value, {int decimals = 2}) => "€ ${value.toStringAsFixed(decimals)}";

  // Wie viele Tage hat der Monat noch (heute mitgezählt)?
  int get daysLeftInMonth {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;
    return lastDay - now.day + 1;
  }

  // Öffnet eine Seite und aktualisiert die Startseite beim Zurückkommen.
  void open(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen))
        .then((_) => setState(() {}));
  }

  void switchProfile() {
    // Alle Seiten entfernen und die Profil-Auswahl neu öffnen.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  void showProfileMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: const Text("Switch profile"),
                onTap: () {
                  Navigator.pop(sheetContext);
                  switchProfile();
                },
              ),
              if (ProfileManager.current == Profile.me)
                ListTile(
                  leading: const Icon(Icons.lock_reset),
                  title: const Text("Change PIN"),
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    final changed = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PinScreen(mode: PinMode.change)),
                    );
                    if (changed == true && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("PIN changed")),
                      );
                    }
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget whiteCard({required Widget child, EdgeInsets padding = const EdgeInsets.all(18)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget sectionTitle(String title, {VoidCallback? onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: const Text("See all",
                  style: TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }

  // ─── 1. Kopfzeile ───
  Widget buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(todayText, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
                  if (ProfileManager.current == Profile.demo) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text("DEMO",
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text("$greeting 👋",
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        // Profil-Symbol antippen -> Menü (Profil wechseln, PIN ändern)
        GestureDetector(
          onTap: showProfileMenu,
          child: CircleAvatar(
            radius: 24,
            backgroundColor: Colors.deepPurple.withValues(alpha: 0.12),
            child: Icon(
              ProfileManager.current == Profile.demo
                  ? Icons.slideshow_outlined
                  : Icons.person_outline,
              color: Colors.deepPurple,
            ),
          ),
        ),
      ],
    );
  }

  // ─── 2. Vermögens-Karte ───
  Widget buildWealthCard() {
    Widget part(String label, double value) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 2),
            Text(euro(value, decimals: 0),
                style: const TextStyle(
                    color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: () => open(const SavingsScreen()),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4C1D95), Colors.deepPurple, Colors.purpleAccent],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.deepPurple.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text("Total wealth",
                    style: TextStyle(color: Colors.white70, fontSize: 14)),
                const Spacer(),
                Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white.withValues(alpha: 0.7)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              euro(SavingsData.netWorth),
              style: const TextStyle(
                  color: Colors.white, fontSize: 34, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            if (SavingsData.pots.isEmpty)
              const Text("Tap to add your accounts, savings and ETFs →",
                  style: TextStyle(color: Colors.white, fontSize: 13))
            else
              Row(
                children: [
                  part("Accounts", SavingsData.availableMoney),
                  part("Savings", SavingsData.reservesTotal),
                  part("ETFs", SavingsData.etfTotal),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ─── 3. Budget-Karte mit Ring ───
  Widget buildBudgetCard() {
    final now = DateTime.now();
    final budget = SpendingData.getMonthlyBudget(now);
    final spent = SpendingData.totalSpent;
    final left = budget - spent;
    final usedRatio = budget > 0 ? (spent / budget) : 0.0;
    final isOver = left < 0;
    final perDay = left > 0 ? left / daysLeftInMonth : 0.0;

    // Farbe je nach Verbrauch: grün -> orange -> rot
    final ringColor = isOver
        ? Colors.red
        : usedRatio > 0.8
            ? Colors.orange
            : Colors.green;

    return GestureDetector(
      onTap: () => open(const SpendingScreen()),
      child: whiteCard(
        child: Row(
          children: [
            SizedBox(
              width: 84,
              height: 84,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: usedRatio.clamp(0.0, 1.0),
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(ringColor),
                  ),
                  Center(
                    child: Text(
                      "${(usedRatio * 100).toStringAsFixed(0)}%",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isOver ? "Over budget" : "Budget left this month",
                      style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                  const SizedBox(height: 4),
                  Text(
                    euro(left.abs()),
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: isOver ? Colors.red : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isOver
                        ? "of ${euro(budget, decimals: 0)} budget"
                        : "≈ ${euro(perDay)} per day · $daysLeftInMonth days left",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── 4. Zwei kleine Kacheln ───
  Widget statTile({
    required IconData icon,
    required Color color,
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: whiteCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 12),
              Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  // ─── 5. Top-Kategorien ───
  Widget buildTopCategories() {
    final totals = SpendingData.categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final spent = SpendingData.totalSpent;

    if (totals.isEmpty) {
      return whiteCard(
        child: Text("No spendings this month yet.", style: TextStyle(color: Colors.grey[600])),
      );
    }

    return whiteCard(
      child: Column(
        children: totals.take(3).map((entry) {
          final share = spent > 0 ? entry.value / spent : 0.0;
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(entry.key.icon, color: entry.key.color, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(entry.key.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          const Spacer(),
                          Text(euro(entry.value),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 6,
                          backgroundColor: Colors.grey.shade200,
                          valueColor: AlwaysStoppedAnimation(entry.key.color),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── 6. Letzte Ausgaben ───
  Widget buildRecentSpendings() {
    final recent = [...SpendingData.spendings]..sort((a, b) => b.date.compareTo(a.date));

    if (recent.isEmpty) {
      return whiteCard(
        child: Text("Your latest spendings will show up here.",
            style: TextStyle(color: Colors.grey[600])),
      );
    }

    return whiteCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Column(
        children: recent.take(4).map((Spending s) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: s.category.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(s.category.icon, color: s.category.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                          overflow: TextOverflow.ellipsis),
                      Text(
                        "${s.date.day.toString().padLeft(2, '0')}.${s.date.month.toString().padLeft(2, '0')}."
                        "${s.isRecurring ? ' · monthly' : ''}",
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Text("− ${euro(s.amount)}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        bottom: false, // Inhalt darf unter den Home-Balken scrollen
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            buildHeader(),
            const SizedBox(height: 24),
            buildWealthCard(),
            const SizedBox(height: 16),
            buildBudgetCard(),
            const SizedBox(height: 16),
            Row(
              children: [
                statTile(
                  icon: Icons.shopping_cart_outlined,
                  color: Colors.orange,
                  label: "Spent this month",
                  value: euro(SpendingData.totalSpent),
                  onTap: () => open(const SpendingScreen()),
                ),
                const SizedBox(width: 12),
                statTile(
                  icon: Icons.savings_outlined,
                  color: Colors.teal,
                  label: "Saving per month",
                  value: euro(SavingsData.totalMonthlyContributions),
                  onTap: () => open(const SavingsScreen()),
                ),
              ],
            ),
            const SizedBox(height: 28),
            sectionTitle("Top categories", onSeeAll: () => open(const SpendingScreen())),
            buildTopCategories(),
            const SizedBox(height: 28),
            sectionTitle("Recent spendings", onSeeAll: () => open(const SpendingScreen())),
            buildRecentSpendings(),
          ],
        ),
      ),
    );
  }
}
