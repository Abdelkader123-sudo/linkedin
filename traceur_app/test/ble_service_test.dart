import 'package:flutter_test/flutter_test.dart';
import 'package:traceur_app/ble_service.dart';

void main() {
  test('formate le numéro de collier sur trois chiffres', () {
    expect(BleService.nomCollier(50), 'COL-050');
    expect(BleService.nomCollier(7), 'COL-007');
    expect(BleService.nomCollier(999), 'COL-999');
  });

  test('rejette un numéro hors de la plage de trois chiffres', () {
    expect(() => BleService.nomCollier(1000), throwsRangeError);
  });

  test('limite un scan à cinq minutes', () {
    expect(BleService.dureeMaxScan, const Duration(minutes: 5));
  });

  test('lisse le RSSI sur les cinq dernières mesures', () {
    final lissage = LissageRssi();
    expect(lissage.ajouter(-50), -50);
    expect(lissage.ajouter(-60), -55);
    expect(lissage.ajouter(-70), -60);
    expect(lissage.ajouter(-80), -65);
    expect(lissage.ajouter(-90), -70);
    expect(lissage.ajouter(-100), -80);
  });
}
