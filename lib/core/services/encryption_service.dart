import 'dart:convert';
import 'dart:math';

import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Service responsible for managing the AES-256 master key securely
/// and encrypting/decrypting sensitive vault data.
class EncryptionService {
  EncryptionService._();
  static final EncryptionService instance = EncryptionService._();

  static const _keyName = 'lexlonnn_vault_master_key';
  final _secureStorage = const FlutterSecureStorage();

  encrypt.Key? _key;
  encrypt.Encrypter? _encrypter;

  /// Ensure the encryption key is loaded or generated.
  Future<void> initialize() async {
    if (_encrypter != null) return;

    String? base64Key = await _secureStorage.read(key: _keyName);
    
    if (base64Key == null) {
      // Generate a new 256-bit AES key (32 bytes)
      final random = Random.secure();
      final keyBytes = List<int>.generate(32, (_) => random.nextInt(256));
      base64Key = base64Encode(keyBytes);
      await _secureStorage.write(key: _keyName, value: base64Key);
    }

    _key = encrypt.Key.fromBase64(base64Key);
    _encrypter = encrypt.Encrypter(encrypt.AES(_key!));
  }

  /// Encrypt a plaintext string using AES-256.
  /// Returns a string formatted as "base64IV:base64CipherText".
  String encryptData(String plainText) {
    if (_encrypter == null) throw Exception('EncryptionService not initialized');
    if (plainText.isEmpty) return plainText;
    
    // Generate a unique Initialization Vector per encryption
    final iv = encrypt.IV.fromSecureRandom(16);
    final encrypted = _encrypter!.encrypt(plainText, iv: iv);
    
    return '${iv.base64}:${encrypted.base64}';
  }

  /// Decrypt a ciphertext string formatted as "base64IV:base64CipherText".
  String decryptData(String encryptedText) {
    if (_encrypter == null) throw Exception('EncryptionService not initialized');
    if (encryptedText.isEmpty) return encryptedText;
    
    try {
      final parts = encryptedText.split(':');
      if (parts.length != 2) return encryptedText; // Not in expected format
      
      final iv = encrypt.IV.fromBase64(parts[0]);
      final encrypted = encrypt.Encrypted.fromBase64(parts[1]);
      
      return _encrypter!.decrypt(encrypted, iv: iv);
    } catch (e) {
      return 'Error: Decryption failed';
    }
  }
}
