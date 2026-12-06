import 'package:flutter/material.dart';
import '../models/profile.dart';
import 'home_screen.dart';
import 'pin_screen.dart';
import '../services/pin_service.dart';

// Startseite: Profil auswählen. Jedes Profil hat seine eigenen Daten.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isLoading = false;

  Future<void> choose(Profile profile) async {
    // "My profile" ist mit PIN geschützt: beim ersten Mal festlegen, danach eingeben.
    if (profile == Profile.me) {
      final ok = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) =>
              PinScreen(mode: PinService.hasPin ? PinMode.unlock : PinMode.create),
        ),
      );
      if (ok != true || !mounted) return;
    }

    setState(() => isLoading = true);
    await ProfileManager.open(profile);
    if (!mounted) return;

    // pushReplacement: Login-Seite wird ersetzt, man kann nicht "zurück" wischen.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const HomeScreen()),
    );
  }

  Widget profileButton({
    required Profile profile,
    required IconData icon,
    required String subtitle,
  }) {
    return GestureDetector(
      onTap: isLoading ? null : () => choose(profile),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: Colors.deepPurple.withValues(alpha: 0.12),
              child: Icon(icon, color: Colors.deepPurple),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.displayName,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey[400]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.account_balance_wallet_rounded, size: 64, color: Colors.white),
                const SizedBox(height: 16),
                const Text(
                  "Welcome to your\nFinance App!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Choose a profile",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.white70),
                ),
                const SizedBox(height: 40),
                profileButton(
                  profile: Profile.me,
                  icon: Icons.person_outline,
                  subtitle: "Your own data · protected with PIN",
                ),
                const SizedBox(height: 14),
                profileButton(
                  profile: Profile.demo,
                  icon: Icons.slideshow_outlined,
                  subtitle: "Example data to show the app",
                ),
                const SizedBox(height: 24),
                if (isLoading)
                  const Center(child: CircularProgressIndicator(color: Colors.white)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
