import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// Holt den aktuellen Kurs eines ETFs von Yahoo Finance.
// Achtung: Das ist eine inoffizielle, kostenlose Schnittstelle – sie kann sich ändern.
class EtfPriceService {
  // Gibt den Kurs in EUR zurück, oder null bei Fehler / falscher Währung.
  static Future<double?> fetchPriceInEur(String ticker) async {
    try {
      final uri = Uri.parse(
        'https://query1.finance.yahoo.com/v8/finance/chart/${Uri.encodeComponent(ticker)}?interval=1d&range=1d',
      );
      final response = await http
          .get(uri, headers: {'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        debugPrint('Kurs für $ticker nicht gefunden (${response.statusCode})');
        return null;
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final meta = json['chart']['result'][0]['meta'] as Map<String, dynamic>;

      // Nur EUR-Kurse übernehmen, sonst wäre der Wert falsch (z.B. USD an der Londoner Börse).
      if (meta['currency'] != 'EUR') {
        debugPrint('$ticker wird in ${meta['currency']} gehandelt, nicht in EUR');
        return null;
      }
      return (meta['regularMarketPrice'] as num).toDouble();
    } catch (e) {
      debugPrint('Fehler beim Laden des Kurses für $ticker: $e');
      return null;
    }
  }
}
