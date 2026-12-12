import 'dart:convert';
import 'package:crypto/crypto.dart';

class AuthService {
  static const String _salt = 'HousesApp_2026_Salt';
  static const String _storedPasswordHash =
      '5639747690a90ab136e59046f5eac5f5702c50e194fe522d8b01e99e9512755f';

  static String hashPassword(String password) {
    final bytes = utf8.encode('$_salt:$password');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPassword(String inputPassword) {
    final inputHash = hashPassword(inputPassword.trim());
    return inputHash == _storedPasswordHash;
  }
}