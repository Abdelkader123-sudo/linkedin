import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum BleServiceFailure {
  unsupported,
  permissionDenied,
  permissionPermanentlyDenied,
  bluetoothOff,
  bluetoothEnableFailed,
  scanFailed,
}

class BleServiceException implements Exception {
  const BleServiceException(this.failure, [this.details]);

  final BleServiceFailure failure;
  final String? details;

  @override
  String toString() =>
      details == null ? failure.name : '${failure.name}: $details';
}

class BleService {
  static const dureeMaxScan = Duration(minutes: 5);

  final StreamController<int> _rssiController =
      StreamController<int>.broadcast();
  StreamSubscription<List<ScanResult>>? _scanSubscription;

  Stream<int> get rssiUpdates => _rssiController.stream;

  static String nomCollier(int numero) {
    if (numero < 0 || numero > 999) {
      throw RangeError.range(numero, 0, 999, 'numero');
    }
    return 'COL-${numero.toString().padLeft(3, '0')}';
  }

  Future<int> _androidSdkVersion() async {
    if (kIsWeb || !Platform.isAndroid) {
      throw const BleServiceException(BleServiceFailure.unsupported);
    }
    return (await DeviceInfoPlugin().androidInfo).version.sdkInt;
  }

  Future<int> _requestPermissions() async {
    final sdk = await _androidSdkVersion();
    final permissions = sdk >= 31
        ? [Permission.bluetoothScan, Permission.bluetoothConnect]
        : [Permission.locationWhenInUse];
    final statuses = await permissions.request();
    final denied = statuses.values.where((status) => !status.isGranted);
    if (denied.isNotEmpty) {
      final permanentlyDenied = denied.any(
        (status) => status.isPermanentlyDenied || status.isRestricted,
      );
      throw BleServiceException(
        permanentlyDenied
            ? BleServiceFailure.permissionPermanentlyDenied
            : BleServiceFailure.permissionDenied,
      );
    }
    return sdk;
  }

  Future<void> startScan(String targetName) async {
    await stopScan();
    final sdk = await _requestPermissions();

    if (!await FlutterBluePlus.isSupported) {
      throw const BleServiceException(BleServiceFailure.unsupported);
    }

    final adapterState = await FlutterBluePlus.adapterState.first.timeout(
      const Duration(seconds: 8),
      onTimeout: () => BluetoothAdapterState.unknown,
    );
    if (adapterState == BluetoothAdapterState.off ||
        adapterState == BluetoothAdapterState.turningOff) {
      throw const BleServiceException(BleServiceFailure.bluetoothOff);
    }
    if (adapterState != BluetoothAdapterState.on) {
      throw BleServiceException(
        BleServiceFailure.scanFailed,
        'État Bluetooth : ${adapterState.name}.',
      );
    }

    _scanSubscription = FlutterBluePlus.onScanResults.listen(
      (results) {
        for (final result in results) {
          if (result.advertisementData.advName == targetName) {
            _rssiController.add(result.rssi);
          }
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        _rssiController.addError(
          BleServiceException(BleServiceFailure.scanFailed, error.toString()),
          stackTrace,
        );
      },
    );

    try {
      await FlutterBluePlus.startScan(
        timeout: dureeMaxScan,
        continuousUpdates: true,
        oneByOne: true,
        androidUsesFineLocation: sdk < 31,
        androidCheckLocationServices: sdk < 31,
      );
    } catch (error) {
      await _scanSubscription?.cancel();
      _scanSubscription = null;
      throw BleServiceException(BleServiceFailure.scanFailed, error.toString());
    }
  }

  Future<void> enableBluetooth() async {
    await _androidSdkVersion();
    try {
      await FlutterBluePlus.turnOn(timeout: 30);
      final state = await FlutterBluePlus.adapterState.first.timeout(
        const Duration(seconds: 8),
      );
      if (state != BluetoothAdapterState.on) {
        throw const BleServiceException(
          BleServiceFailure.bluetoothEnableFailed,
        );
      }
    } on BleServiceException {
      rethrow;
    } catch (error) {
      throw BleServiceException(
        BleServiceFailure.bluetoothEnableFailed,
        error.toString(),
      );
    }
  }

  Future<void> stopScan() async {
    final subscription = _scanSubscription;
    _scanSubscription = null;
    await subscription?.cancel();
    if (FlutterBluePlus.isScanningNow) {
      await FlutterBluePlus.stopScan();
    }
  }

  Future<void> dispose() async {
    await stopScan();
    await _rssiController.close();
  }
}

class LissageRssi {
  LissageRssi({this.tailleFenetre = 5}) : assert(tailleFenetre > 0);

  final int tailleFenetre;
  final List<int> _valeurs = [];

  int ajouter(int valeur) {
    _valeurs.add(valeur);
    if (_valeurs.length > tailleFenetre) _valeurs.removeAt(0);
    return (_valeurs.reduce((a, b) => a + b) / _valeurs.length).round();
  }

  void reinitialiser() => _valeurs.clear();
}
