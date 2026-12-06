import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:finance_app/services/pin_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('pin_test');
    Hive.init(tempDir.path);
    await PinService.init();
  });

  tearDown(() async {
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  test('ohne PIN ist hasPin false', () {
    expect(PinService.hasPin, false);
  });

  test('richtige PIN wird akzeptiert, falsche nicht', () async {
    await PinService.setPin('1234');
    expect(PinService.hasPin, true);
    expect(PinService.verify('1234'), true);
    expect(PinService.verify('0000'), false);
  });

  test('Zurücksetzen löscht PIN und Profildaten', () async {
    await PinService.setPin('1234');
    final box = await Hive.openBox('finance_test');
    await box.put('spendings', ['x']);

    await PinService.resetPinAndDeleteData('finance_test');

    expect(PinService.hasPin, false);
    final reopened = await Hive.openBox('finance_test');
    expect(reopened.get('spendings'), null);
  });
}
