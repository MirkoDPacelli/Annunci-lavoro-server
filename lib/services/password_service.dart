import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

class PasswordService {
    final Random _random = Random.secure();

    String hashPassword(String plainPassword) {
        final saltBytes = List<int>.generate(16, (_) => _random.nextInt(256));
        final salt = base64UrlEncode(saltBytes);
        final hash = _computeHash(plainPassword, salt);
        return '$salt:$hash';
    }

    bool verifyPassword(String plainPassword, String storedValue) {
        final parts = storedValue.split(':');
        if (parts.length != 2) return false;

        final salt = parts[0];
        final expectedHash = parts[1];
        final actualHash = _computeHash(plainPassword, salt);

        return _constantTimeEquals(actualHash, expectedHash);
    }

    String _computeHash(String plainPassword, String salt) {
        final bytes = utf8.encode('$salt:$plainPassword');
        return sha256.convert(bytes).toString();
    }

    bool _constantTimeEquals(String a, String b) {
        if (a.length != b.length) return false;
        var diff = 0;
        for (var i = 0; i < a.length; i++) {
            diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
        }
        return diff == 0;
    }
}