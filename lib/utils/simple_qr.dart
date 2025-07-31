import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';

// ==================== GÉNÉRATEUR QR SIMPLE ====================
class SimpleQRGenerator {
  static String generateSimpleQR({
    required String requestId,
    required String action,
    required String userAccount,
    required String amount,
    required String merchantId,
    int validityMinutes = 15,
  }) {
    try {
      final expirationTime = DateTime.now().add(Duration(minutes: validityMinutes));
      
      // Structure TRÈS simple - juste du JSON
      final data = {
        'requestId': requestId,
        'action': action,        // 'withdrawal' ou 'deposit'
        'userAccount': userAccount,
        'amount': amount,
        'merchantId': merchantId,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'expires': expirationTime.millisecondsSinceEpoch,
        'version': '1.0-simple',
      };
      
      if (kDebugMode) {
        print('🔧 Génération QR SIMPLE');
        print('📋 RequestID: $requestId');
        print('💰 Montant: $amount');
        print('👤 User: $userAccount');
        print('🏪 Merchant: $merchantId');
      }
      
      // Juste encoder en JSON puis Base64 - PAS de chiffrement
      final jsonString = jsonEncode(data);
      final qrCode = base64Encode(utf8.encode(jsonString));
      
      if (kDebugMode) {
        print('✅ QR simple généré - Longueur: ${qrCode.length}');
      }
      
      return qrCode;
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur génération QR simple: $e');
      }
      rethrow;
    }
  }
}

// ==================== VALIDATEUR QR SIMPLE ====================
class SimpleQRValidator {
  static Future<SimpleQRResult> validateSimpleQR(String qrData) async {
    try {
      if (kDebugMode) {
        print('🔍 Validation QR SIMPLE - Longueur: ${qrData.length}');
      }
      
      // Décoder Base64 puis JSON - simple !
      final decoded = utf8.decode(base64Decode(qrData));
      final data = jsonDecode(decoded) as Map<String, dynamic>;
      
      if (kDebugMode) {
        print('📦 Données décodées: ${data.keys.join(', ')}');
      }
      
      // Vérifications de base
      final validationResult = _validateBasicFields(data);
      if (!validationResult.isValid) {
        return validationResult;
      }
      
      // Vérifier expiration
      final expirationResult = _checkExpiration(data);
      if (!expirationResult.isValid) {
        return expirationResult;
      }
      
      if (kDebugMode) {
        print('✅ QR simple validé avec succès');
        print('📊 RequestID: ${data['requestId']}');
      }
      
      return SimpleQRResult.success(
        data: data,
        message: 'QR code validé (mode simple)',
      );
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur validation QR simple: $e');
      }
      
      return SimpleQRResult.error('Format QR invalide: $e');
    }
  }
  
  static SimpleQRResult _validateBasicFields(Map<String, dynamic> data) {
    // Champs obligatoires
    final requiredFields = ['requestId', 'action', 'userAccount', 'amount', 'merchantId'];
    
    for (final field in requiredFields) {
      if (!data.containsKey(field) || data[field] == null || data[field].toString().isEmpty) {
        return SimpleQRResult.error('Champ manquant: $field');
      }
    }
    
    // Vérifier l'action
    final action = data['action'] as String;
    if (!['withdrawal', 'deposit'].contains(action)) {
      return SimpleQRResult.error('Action invalide: $action');
    }
    
    // Vérifier le montant
    final amountStr = data['amount'] as String;
    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      return SimpleQRResult.error('Montant invalide: $amountStr');
    }
    
    // Vérifier la version
    final version = data['version'] as String?;
    if (version != '1.0-simple') {
      return SimpleQRResult.error('Version non supportée: $version');
    }
    
    return SimpleQRResult.success(data: data);
  }
  
  static SimpleQRResult _checkExpiration(Map<String, dynamic> data) {
    final expires = data['expires'] as int?;
    if (expires == null) {
      return SimpleQRResult.success(data: data);
    }
    
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now > expires) {
      final expiredMinutes = ((now - expires) / 60000).round();
      return SimpleQRResult.error('QR code expiré depuis $expiredMinutes minute(s)');
    }
    
    final remainingMinutes = ((expires - now) / 60000).round();
    if (kDebugMode) {
      print('⏰ QR expire dans $remainingMinutes minutes');
    }
    
    return SimpleQRResult.success(data: data);
  }
}

// ==================== MODÈLE DE RÉSULTAT SIMPLE ====================
class SimpleQRResult {
  final bool isValid;
  final Map<String, dynamic> data;
  final String? error;
  final String? message;

  const SimpleQRResult._({
    required this.isValid,
    this.data = const {},
    this.error,
    this.message,
  });

  factory SimpleQRResult.success({
    required Map<String, dynamic> data,
    String? message,
  }) {
    return SimpleQRResult._(
      isValid: true,
      data: data,
      message: message,
    );
  }

  factory SimpleQRResult.error(String error) {
    return SimpleQRResult._(
      isValid: false,
      error: error,
    );
  }
}

// ==================== EXEMPLE D'UTILISATION ====================
class QRTestUtils {
  static void testSimpleQR() async {
    if (kDebugMode) {
      print('🧪 Test du système QR simple');
    }
    
    // Test génération
    final qrCode = SimpleQRGenerator.generateSimpleQR(
      requestId: 'test-12345',
      action: 'withdrawal',
      userAccount: 'user-account-123',
      amount: '5000',
      merchantId: 'merchant-456',
    );
    
    print('📋 QR généré: ${qrCode.substring(0, 50)}...');
    
    // Test validation
    final result = await SimpleQRValidator.validateSimpleQR(qrCode);
    
    if (result.isValid) {
      print('✅ Test réussi !');
      print('📊 Données: ${result.data}');
    } else {
      print('❌ Test échoué: ${result.error}');
    }
  }
}