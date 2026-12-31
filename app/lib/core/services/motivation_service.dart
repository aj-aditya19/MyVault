// Motivation messages used in reminders.
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

// This class provides motivation messages.
class MotivationService {
  // This private constructor stops the class from being created.
  MotivationService._();

  static const String _assetPath = 'assets/data/motivation_messages.json';

  static const List<String> _fallback = [
    'Small steps count. Set one task and one budget for today, then make it happen.',
  ];

  static List<String>? _cache;
  static final Random _random = Random();

  // This function loads the messages.
  static Future<List<String>> _loadMessages() async {
    if (_cache != null) return _cache!;

    try {
      final raw = await rootBundle.loadString(_assetPath);
      final decoded = jsonDecode(raw);
      final list = (decoded is Map ? decoded['messages'] : decoded) as List?;
      final messages = (list ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      _cache = messages.isEmpty ? _fallback : messages;
    } catch (e) {
      debugPrint('MotivationService: failed to load $_assetPath: $e');
      _cache = _fallback;
    }

    return _cache!;
  }

  // This function returns a random message.
  static Future<String> getRandomMessage() async {
    final messages = await _loadMessages();
    return messages[_random.nextInt(messages.length)];
  }

  // This function forgets the loaded messages.
  static void clearCache() => _cache = null;
}
