import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Deterministic 16-digit User ID generator & PIN hasher.
/// Uses [BigInt] so 64-bit unsigned integer math is identical across
/// Android, iOS, Desktop, and Web (avoiding JS 53-bit double precision loss).
class IdGenerator {
  IdGenerator._();

  static final BigInt _mod16Digits = BigInt.parse('10000000000000000'); // 10^16

  /// Normalizes an email address (trim whitespace, lowercase).
  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// Basic RFC-light email validation for offline onboarding.
  static bool isValidEmail(String email) {
    final normalized = normalizeEmail(email);
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return regex.hasMatch(normalized);
  }

  /// Deterministically derives a strictly 16-digit numeric User ID from an email.
  ///
  /// Algorithm:
  /// 1. Normalize email (trim + lowercase)
  /// 2. Compute SHA-256 digest
  /// 3. Read first 8 bytes (64 bits, big-endian unsigned) as [BigInt]
  /// 4. Modulo 10^16 and left-pad with zeros to exactly 16 digits
  static String fromEmail(String email) {
    final normalized = normalizeEmail(email);
    final digest = sha256.convert(utf8.encode(normalized));
    final bytes = Uint8List.fromList(digest.bytes.sublist(0, 8));

    BigInt value = BigInt.zero;
    for (final byte in bytes) {
      value = (value << 8) | BigInt.from(byte);
    }

    final reduced = value % _mod16Digits;
    return reduced.toString().padLeft(16, '0');
  }

  /// Formats a 16-digit ID for readability: 4829 1049 2817 4620
  static String formatForDisplay(String userId) {
    final digits = userId.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 16) return userId;
    return '${digits.substring(0, 4)} ${digits.substring(4, 8)} '
        '${digits.substring(8, 12)} ${digits.substring(12, 16)}';
  }

  /// Hashes a 4-digit local Owner PIN using SHA-256 with the Owner's userId as salt.
  static String hashPin(String pin, String ownerUserId) {
    final salted = 'stockflow_pin_v1:$ownerUserId:${pin.trim()}';
    return sha256.convert(utf8.encode(salted)).toString();
  }
}
