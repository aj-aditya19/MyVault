import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

class MotivationService {
  MotivationService._();
  static const String assetPath = 'assets/data/motivation_messages.json';
  static const List<String> fallback = ['Write you own story.'];
  static List<String>? cache;
  static final Random random = Random();

  static Future<List<String>> messageload() async {
    if (cache != null) {
      return cache!;
    }
    try {
      final raw = await rootBundle.loadString(assetPath);
      final decoded = jsonDecode(raw);
      final list = (decoded is Map ? decoded['messages'] : decoded) as List?;
      final messages = (list ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      cache = messages.isEmpty ? fallback : messages;
    } catch (e) {
      debugPrint('Motivation-Service: failed to load because: $assetPath: $e');
      cache = fallback;
    }
    return cache!;
  }

  static Future<String> getRandomMessage() async {
    final messages = await messageload();
    return messages[random.nextInt(messages.length)];
  }

  //Forget loaded message
  static void clearCache() => cache = null;
}
