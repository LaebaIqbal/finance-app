import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'screens/login_screen.dart';
import 'services/pin_service.dart';

void main() async {
  // Flutter-Engine starten, bevor Plugins (Hive) benutzt werden
  WidgetsFlutterBinding.ensureInitialized();
  // Hive initialisieren – die Daten lädt der LoginScreen je nach Profil
  await Hive.initFlutter();
  await PinService.init();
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

