// PIN and biometric security.
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

// This class manages the app lock.
class PinService extends ChangeNotifier {
  static const _pinKey = 'myvault_pin_v1';
  static const _biometricKey = 'myvault_biometric_enabled_v1';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isUnlocked = false;
  // This function tells if the app is unlocked.
  bool get isUnlocked => _isUnlocked;

  // This function checks if a PIN is set.
  Future<bool> hasPin() async {
    final value = await _secureStorage.read(key: _pinKey);
    return value != null && value.isNotEmpty;
  }

  // This function saves a new PIN.
  Future<void> setPin(String pin) async {
    await _secureStorage.write(key: _pinKey, value: pin);
    _isUnlocked = true;
    notifyListeners();
  }

  // This function deletes the PIN and biometric setting.
  Future<void> removePin() async {
    await _secureStorage.delete(key: _pinKey);
    await _secureStorage.delete(key: _biometricKey);
    _isUnlocked = false;
    notifyListeners();
  }

  // This function checks if the entered PIN is correct.
  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.read(key: _pinKey);
    final ok = stored != null && stored == pin;
    if (ok) {
      _isUnlocked = true;
      notifyListeners();
    }
    return ok;
  }

  // This function checks if biometric unlock is on.
  Future<bool> isBiometricEnabled() async {
    final value = await _secureStorage.read(key: _biometricKey);
    return value == 'true';
  }

  // This function turns biometric unlock on or off.
  Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: _biometricKey,
      value: enabled ? 'true' : 'false',
    );
  }

  // This function checks if the device supports biometrics.
  Future<bool> biometricAvailable() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final supported = await _localAuth.isDeviceSupported();
      return canCheck && supported;
    } catch (e) {
      debugPrint('Biometric availability check error: $e');
      return false;
    }
  }

  /// Get available biometric types on device
  // This function lists the supported biometric types.
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } catch (e) {
      debugPrint('Error getting available biometrics: $e');
      return [];
    }
  }

  /// Authenticate with biometric
  /// Returns: true if successful, false if failed/cancelled
  // This function unlocks with fingerprint or face.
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

      final ok = await _localAuth.authenticate(
        localizedReason: 'Unlock this section of MyVault',
        options: const AuthenticationOptions(
          biometricOnly: true, // FIXED: Only allow biometric, not device PIN
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      if (ok) {
        _isUnlocked = true;
        notifyListeners();
      }
      return ok;
    } catch (e) {
      debugPrint('Biometric authentication error: $e');
      // Return false on any error (user cancelled, permission denied, etc)
      return false;
    }
  }

  /// Authenticate with PIN
  /// Returns: true if successful, false if failed
  // This function unlocks with the PIN.
  Future<bool> authenticateWithPin(String pin) async {
    try {
      return await verifyPin(pin);
    } catch (e) {
      debugPrint('PIN authentication error: $e');
      return false;
    }
  }

  // This function locks immediately.
  void lockNow() {
    _isUnlocked = false;
    notifyListeners();
  }

  // This function turns off the app lock.
  Future<void> disableSecurity() async {
    await removePin();
  }
}
