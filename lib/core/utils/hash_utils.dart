import 'dart:convert';
import 'package:crypto/crypto.dart';

abstract final class HashUtils {
  /// Normalizes and hashes an answer for verification.
  ///
  /// Normalization: trim, lowercase, remove leading articles (a, an, the),
  /// collapse multiple whitespace into single space.
  static String hashAnswer(String answer) {
    final normalized = normalizeAnswer(answer);
    final bytes = utf8.encode(normalized);
    return sha256.convert(bytes).toString();
  }

  /// Normalizes an answer string without hashing.
  static String normalizeAnswer(String answer) {
    var normalized = answer.trim().toLowerCase();
    // Remove leading articles
    normalized = normalized.replaceFirst(RegExp(r'^(a|an|the)\s+'), '');
    // Collapse whitespace
    normalized = normalized.replaceAll(RegExp(r'\s+'), ' ');
    return normalized;
  }
}
