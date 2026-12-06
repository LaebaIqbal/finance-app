import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:hive_flutter/hive_flutter.dart';

// Speichert und prüft die PIN für "My profile".
// Gespeichert wird nie die PIN selbst, sondern nur ein Hash (SHA-256 + Salt).
// So kann man die PIN aus der gespeicherten Datei nicht einfach ablesen.
class PinService {
  static late Box _box;

  static Future<void> init() async {
    _box = await Hive.openBox('settings');
  }

  static bool get hasPin => _box.get('pinHash') != null;

  static String _hash(String pin, String salt) =>
      sha256.convert(utf8.encode('$salt:$pin')).toString();

  static Future<void> setPin(String pin) async {
    // Salt = zufällige Zeichen, damit gleiche PINs unterschiedliche Hashes ergeben.
    final random = Random.secure();
    final salt = base64Encode(List.generate(16, (_) => random.nextInt(256)));
    await _box.put('pinSalt', salt);
    await _box.put('pinHash', _hash(pin, salt));
  }

  static bool verify(String pin) {
    final salt = _box.get('pinSalt') as String?;
    final hash = _box.get('pinHash') as String?;
    if (salt == null || hash == null) return false;
    return _hash(pin, salt) == hash;
  }

  // "PIN vergessen": PIN entfernen UND alle Daten von "My profile" löschen.
  // Sonst könnte jeder die PIN einfach zurücksetzen und deine Daten sehen.
  static Future<void> resetPinAndDeleteData(String profileBoxName) async {
    await Hive.deleteBoxFromDisk(profileBoxName);
    await _box.delete('pinHash');
    await _box.delete('pinSalt');
  }
}
