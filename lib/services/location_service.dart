import 'dart:async';

import 'package:geolocator/geolocator.dart';

enum LocationIssue { disabled, denied, deniedForever, timeout }

class LocationException implements Exception {
  final String message;
  final LocationIssue issue;
  const LocationException(this.message, this.issue);
  @override
  String toString() => message;
}

class LocationService {
  static final instance = LocationService._();
  LocationService._();
  Future<Position> getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(
        'O GPS está desativado. Ative a localização e tente novamente.',
        LocationIssue.disabled,
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Autorize a localização nas configurações do aplicativo.',
        LocationIssue.deniedForever,
      );
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const LocationException(
        'Permissão de localização negada.',
        LocationIssue.denied,
      );
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
    } on TimeoutException {
      throw const LocationException(
        'Não foi possível obter a localização a tempo. Tente novamente.',
        LocationIssue.timeout,
      );
    }
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
