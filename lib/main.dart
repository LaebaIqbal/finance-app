import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'models/spending_data.dart';
import 'models/savings_data.dart';
import 'screens/login_screen.dart';

void main() async {
  // Flutter-Engine starten, bevor Plugins (Hive) benutzt werden
  WidgetsFlutterBinding.ensureInitialized();
  // Hive initialisieren und gespeicherte Daten laden
  await Hive.initFlutter();
  await SpendingData.load();
  await SavingsData.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  //Konstruktor
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Finance App',
      theme: ThemeData(
        colorScheme: .fromSeed(seedColor: Colors.green),
      ),
      home: LoginScreen(),
    );
  }
}

