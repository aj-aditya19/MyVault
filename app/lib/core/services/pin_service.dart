import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class PinService extends ChangeNotifier {
  static const pinKey = 'myvault_pin_v1';
  static const biometricKey = 'myvault_biometric_enabled_v1';

  final FlutterSecureStorage secureStorage = const FlutterSecureStorage();
  final LocalAuthentication localAuth = LocalAuthentication();

  Future<bool> pin_is_already_set_or_not() async {
    final value = await secureStorage.read(key: pinKey);
    return value != null && value.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    await secureStorage.write(key: pinKey, value: pin);
    notifyListeners();
  }

  Future<void> removePin() async {
    await secureStorage.delete(key: pinKey);
    await secureStorage.delete(key: biometricKey);
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await secureStorage.read(key: pinKey);
    final ok = stored != null && stored == pin;
    if (ok) {
      notifyListeners();
    }
    return ok;
  }

  // Currently Unavialable but needed to be part of the code for future use.
  Future<bool> isBiometricEnabled() async {
    final value = await secureStorage.read(key: biometricKey);
    return value == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await secureStorage.write(
      key: biometricKey,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<bool> biometricAvailable() async {
    try {
      final canCheck = await localAuth.canCheckBiometrics;
      final supported = await localAuth.isDeviceSupported();
      return canCheck && supported;
    } catch (e) {
      debugPrint('Biometric availability check error: $e');
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await localAuth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('Error getting available biometrics: $e');
      return [];
    }
  }

  Future<bool> tryBiometricUnlock() async {
    try {
      final enabled = await isBiometricEnabled();
      if (!enabled) {
        debugPrint('Biometric is not enabled');
        return false;
      }

      final available = await biometricAvailable();
      if (!available) {
        debugPrint('Biometric is not available on this device');
        return false;
      }

      final ok = await localAuth.authenticate(
        localizedReason: 'Unlock this section of MyVault',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (ok) {
        notifyListeners();
      }
      return ok;
    } catch (e) {
      debugPrint('Biometric authentication error: $e');
      return false;
    }
  }

  Future<bool> authenticateWithPin(String pin) async {
    try {
      return await verifyPin(pin);
    } catch (e) {
      debugPrint('PIN authentication error: $e');
      return false;
    }
  }

  void lockNow() {
    notifyListeners();
  }

  Future<void> disableSecurity() async {
    await removePin();
  }
}
