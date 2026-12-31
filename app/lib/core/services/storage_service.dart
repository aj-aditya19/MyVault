// Encrypted local storage with cloud sync.
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app/core/services/sync_manager.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:path_provider/path_provider.dart';

// This class saves and reads app data.
class StorageService {
  // This private constructor stops the class from being created.
  StorageService._();

  // This value goes up whenever data changes, so totals can refresh.
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static final encrypt.Key _key = encrypt.Key.fromUtf8(
    'my 32 length key................',
  );
  static final encrypt.Encrypter _encrypter = encrypt.Encrypter(
    encrypt.AES(_key),
  );

  // This function encrypts text before saving.
  static String encryptData(String data) {
    final iv = encrypt.IV.fromSecureRandom(16);
    final encrypted = _encrypter.encrypt(data, iv: iv);
    final combined = iv.bytes + encrypted.bytes;
    return base64Encode(combined);
  }

  // This function decrypts saved text.
  static String decryptData(String base64Data) {
    final combined = base64Decode(base64Data);
    final iv = encrypt.IV(combined.sublist(0, 16));
    final encryptedBytes = combined.sublist(16);
    final encrypted = encrypt.Encrypted(encryptedBytes);
    return _encrypter.decrypt(encrypted, iv: iv);
  }

  // This function returns the file of a data box.
  static Future<File> _fileFor(String boxName) async {
    final dir = await getApplicationDocumentsDirectory();
    final myVaultDir = Directory('${dir.path}/MyVault');
    await myVaultDir.create(recursive: true);
    return File('${myVaultDir.path}/$boxName.box.txt');
  }

  // This function extracts the value from the saved format.
  static dynamic normalizeStoredValue(
    dynamic decoded, {
    required dynamic fallback,
  }) {
    if (decoded == null) return fallback;

    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      if (map.containsKey('value')) {
        return map['value'] ?? fallback;
      }
      if (map.containsKey('updatedAt') || map.containsKey('updatedBy')) {
        return map['value'] ?? fallback;
      }
      return map;
    }

    if (decoded is List) return decoded;
    return fallback;
  }

  // This function reads a data box, or returns the fallback.
  static Future<T> read<T>(String boxName, T fallback) async {
    try {
      final file = await _fileFor(boxName);

      Map<String, dynamic> localEnvelope = {
        'value': fallback,
        'updatedAt': 0,
        'updatedBy': 'local-device',
      };

      if (await file.exists()) {
        final content = await file.readAsString();

        if (content.isNotEmpty) {
          try {
            final decrypted = decryptData(content);
            final decoded = jsonDecode(decrypted);

            if (decoded is Map && decoded.containsKey('value')) {
              localEnvelope = Map<String, dynamic>.from(decoded);
            } else {
              localEnvelope = {
                'value': normalizeStoredValue(decoded, fallback: fallback),
                'updatedAt': 0,
                'updatedBy': 'local-device',
              };
            }
          } catch (_) {
            try {
              final decoded = jsonDecode(content);

              if (decoded is Map && decoded.containsKey('value')) {
                localEnvelope = Map<String, dynamic>.from(decoded);
              } else {
                localEnvelope = {
                  'value': normalizeStoredValue(decoded, fallback: fallback),
                  'updatedAt': 0,
                  'updatedBy': 'local-device',
                };
              }

              await write(boxName, localEnvelope['value'] ?? fallback);
            } catch (_) {
              localEnvelope = {
                'value': fallback,
                'updatedAt': 0,
                'updatedBy': 'local-device',
              };
            }
          }
        }
      }

      if (SyncManager.isSignedIn) {
        final remoteSnapshot = await SyncManager.pullRemoteSnapshot(boxName);

        if (remoteSnapshot != null) {
          final merged = SyncManager.resolveMerge(
            localEnvelope,
            remoteSnapshot,
          );

          if (merged is Map) {
            final mergedMap = Map<String, dynamic>.from(merged);

            final mergedValue = mergedMap['value'] ?? fallback;

            await _writeLocalOnly(
              boxName,
              mergedValue,
              updatedAt: _updatedAtOf(mergedMap),
              updatedBy: mergedMap['updatedBy']?.toString(),
            );

            return mergedValue as T;
          }
        }
      }

      return (localEnvelope['value'] ?? fallback) as T;
    } catch (_) {
      return fallback;
    }
  }

  // This function saves cloud data on the device.
  static Future<void> saveRemoteBox(
    String boxName,
    Map<String, dynamic> envelope,
  ) async {
    try {
      final value = envelope['value'];

      final updatedAt = envelope['updatedAt'];
      final updatedBy = envelope['updatedBy'];

      final file = await _fileFor(boxName);

      final localEnvelope = {
        'value': value,
        'updatedAt': updatedAt ?? 0,
        'updatedBy': updatedBy ?? 'remote-device',
      };

      await file.writeAsString(encryptData(jsonEncode(localEnvelope)));
      revision.value++;
    } catch (_) {}
  }

  // This function returns when data was last changed.
  static int _updatedAtOf(Map<String, dynamic> envelope) {
    final value = envelope['updatedAt'];

    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;

    return 0;
  }

  // This function saves data only on the device.
  static Future<void> _writeLocalOnly(
    String boxName,
    dynamic value, {
    required int updatedAt,
    String? updatedBy,
  }) async {
    final file = await _fileFor(boxName);

    final envelope = {
      'value': value,
      'updatedAt': updatedAt,
      'updatedBy': updatedBy ?? 'remote-device',
    };

    await file.writeAsString(encryptData(jsonEncode(envelope)));
  }

  // This function saves data on the device and syncs it.
  static Future<void> write(String boxName, dynamic value) async {
    final file = await _fileFor(boxName);
    if (!await file.exists()) {
      await file.create(recursive: true);
    }

    final envelope = SyncManager.createSyncEnvelope(
      value,
      userId: SyncManager.currentUserId,
    );

    // Local save always happens first and completes instantly, offline or
    // not — this is the source of truth the UI reads back immediately.
    await file.writeAsString(encryptData(jsonEncode(envelope)));
    revision.value++;

    // Push to the cloud in the background WITHOUT awaiting it. While
    // offline, Firestore keeps a `set()` call's Future pending until it
    // reconnects and the write is acknowledged — awaiting it here used to
    // block this whole function (and anything the caller did after saving)
    // until the device came back online. Firing it and letting it resolve
    // on its own means the save always finishes right away; if this
    // particular push doesn't make it, the box is simply picked up again by
    // the next resync (live connectivity change or app resume — see
    // SyncManager).
    unawaited(
      SyncManager.syncLocalBox(
        boxName,
        value,
        updatedAt: _updatedAtOf(envelope),
        updatedBy: envelope['updatedBy']?.toString(),
      ),
    );
  }

  // This function uploads all local data.
  static Future<void> syncAllLocalBoxesToCloud() async {
    if (!SyncManager.isSignedIn) return;

    final dir = await getApplicationDocumentsDirectory();
    final myVaultDir = Directory('${dir.path}/MyVault');
    if (!await myVaultDir.exists()) return;

    final files = myVaultDir.listSync().whereType<File>().where(
      (file) => file.path.endsWith('.box.txt'),
    );

    for (final file in files) {
      final fileName = file.path.split(Platform.pathSeparator).last;
      final boxName = fileName.substring(
        0,
        fileName.length - '.box.txt'.length,
      );

      try {
        final content = await file.readAsString();
        if (content.isEmpty) continue;

        dynamic decoded;
        try {
          decoded = jsonDecode(decryptData(content));
        } catch (_) {
          decoded = jsonDecode(content);
        }

        final normalized = normalizeStoredValue(decoded, fallback: decoded);

        // Carry over the box's real edit time/author instead of stamping a
        // fresh "now" on every resync. Without this, an untouched box looks
        // freshly edited every time a sync runs (login, reconnect, app
        // resume, ...), which breaks last-write-wins comparisons against
        // other devices and can let a genuinely newer edit lose a merge.
        int? preservedUpdatedAt;
        String? preservedUpdatedBy;
        if (decoded is Map) {
          final decodedMap = Map<String, dynamic>.from(decoded);
          if (decodedMap.containsKey('updatedAt')) {
            preservedUpdatedAt = _updatedAtOf(decodedMap);
          }
          preservedUpdatedBy = decodedMap['updatedBy']?.toString();
        }

        await SyncManager.syncLocalBox(
          boxName,
          normalized,
          updatedAt: preservedUpdatedAt,
          updatedBy: preservedUpdatedBy,
        );
      } catch (_) {}
    }
  }

  /// Deletes every local data file (all the `.box.txt` files under the
  /// MyVault folder on this device) without touching anything in Firestore.
  /// Used on logout: the account's data stays safe on the server, it's just
  /// wiped from this device until the user signs back in and `syncAllBoxes`
  /// pulls it down again.
  // This function deletes all local data.
  static Future<void> clearAllLocalBoxes() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final myVaultDir = Directory('${dir.path}/MyVault');
      if (!await myVaultDir.exists()) return;

      final files = myVaultDir.listSync().whereType<File>().where(
        (file) => file.path.endsWith('.box.txt'),
      );

      for (final file in files) {
        try {
          await file.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  // This function syncs device and cloud data both ways.
  static Future<void> syncAllBoxes() async {
    if (!SyncManager.isSignedIn) return;

    try {
      final remoteBoxes = await SyncManager.getAllRemoteBoxes();

      for (final entry in remoteBoxes.entries) {
        await _mergeRemoteBox(entry.key, entry.value);
      }

      await syncAllLocalBoxesToCloud();
    } catch (e) {
      print('Full sync failed: $e');
    }
  }

  // This function combines one cloud box with the local one.
  static Future<void> _mergeRemoteBox(
    String boxName,
    Map<String, dynamic> remoteEnvelope,
  ) async {
    try {
      final file = await _fileFor(boxName);

      Map<String, dynamic>? localEnvelope;

      if (await file.exists()) {
        final content = await file.readAsString();

        if (content.isNotEmpty) {
          try {
            final decrypted = decryptData(content);
            final decoded = jsonDecode(decrypted);

            if (decoded is Map) {
              localEnvelope = Map<String, dynamic>.from(decoded);
            }
          } catch (_) {}
        }
      }

      if (localEnvelope == null) {
        await file.writeAsString(encryptData(jsonEncode(remoteEnvelope)));
        return;
      }

      final merged = SyncManager.resolveMerge(localEnvelope, remoteEnvelope);

      if (merged is Map) {
        final mergedMap = Map<String, dynamic>.from(merged);

        await file.writeAsString(encryptData(jsonEncode(mergedMap)));
      }
    } catch (_) {}
  }

  // This function reads a data box as a list.
  static Future<List<Map<String, dynamic>>> readList(String boxName) async {
    final raw = await read<dynamic>(boxName, <dynamic>[]);
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // This function reads a data box as a map.
  static Future<Map<String, dynamic>> readMap(String boxName) async {
    final raw = await read<dynamic>(boxName, <String, dynamic>{});
    if (raw is! Map) return {};
    return Map<String, dynamic>.from(raw);
  }

  // This function reads an old file by name.
  static Future<dynamic> readLegacyFile(String fileName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$fileName');
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.isEmpty) return null;
      try {
        return jsonDecode(decryptData(content));
      } catch (_) {
        return jsonDecode(content);
      }
    } catch (_) {
      return null;
    }
  }

  // This function reads an old file by full path.
  static Future<dynamic> readLegacyPath(String fullPath) async {
    try {
      final file = File(fullPath);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.isEmpty) return null;
      try {
        return jsonDecode(decryptData(content));
      } catch (_) {
        return jsonDecode(content);
      }
    } catch (_) {
      return null;
    }
  }
}
