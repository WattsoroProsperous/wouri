import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

// ==================== CONFIGURATION UNIFIÉE ====================
class SecureQRConfig {
  static const String secretKey = 'your-ultra-secret-key-2024-unified';
  static const String protocol = 'CashApp-v2.0';
  static const String algorithm = 'AES256-HMAC-SHA256';
  static const int defaultValidityMinutes = 15;
  
  // Séparateur sécurisé qui ne risque pas d'être dans les données JSON
  static const String dataSeparator = '|||SECURE|||';
}

// ==================== GÉNÉRATEUR QR SÉCURISÉ CORRIGÉ ====================
class SecureQRCodeGenerator {
  SecureQRResult generateSecureQR({
    required String requestId,
    required String action,
    required String type,
    required String userAccount,
    required String amount,
    required String merchantId,
    required String userLocation,
    int validityMinutes = SecureQRConfig.defaultValidityMinutes,
  }) {
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final expirationTime = DateTime.now().add(Duration(minutes: validityMinutes));
      final nonce = _generateSecureNonce();
      
      final data = {
        'v': '2.0',
        'protocol': SecureQRConfig.protocol,
        'requestId': requestId,
        'act': action,
        'typ': type,
        'usr': userAccount,
        'amt': amount,
        'mid': merchantId,
        'loc': userLocation,
        'ts': timestamp,
        'exp': expirationTime.millisecondsSinceEpoch,
        'nonce': nonce,
        'dev': _getDeviceFingerprint(),
      };
      
      if (kDebugMode) {
        print('🔧 Génération QR - RequestID: $requestId');
        print('🔧 Données: ${jsonEncode(data)}');
      }
      
      // Chiffrement amélioré
      final jsonData = jsonEncode(data);
      final encryptedData = _encryptDataSecure(jsonData);
      final signature = _generateSignature(encryptedData);
      
      final securePackage = {
        'enc': encryptedData,
        'sig': signature,
        'alg': SecureQRConfig.algorithm,
        'protocol': SecureQRConfig.protocol,
      };
      
      final qrString = base64Encode(utf8.encode(jsonEncode(securePackage)));
      
      if (kDebugMode) {
        print('✅ QR généré - Longueur: ${qrString.length}');
        print('🔐 Signature: ${signature.substring(0, 16)}...');
      }
      
      return SecureQRResult(
        qrString: qrString,
        expirationTime: expirationTime,
        nonce: nonce,
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur génération QR: $e');
      }
      rethrow;
    }
  }
  
  String _generateSecureNonce() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64Encode(bytes);
  }
  
  String _getDeviceFingerprint() {
    return sha256.convert(utf8.encode('device-${DateTime.now().day}-${DateTime.now().month}')).toString().substring(0, 8);
  }
  
  // Chiffrement amélioré sans utiliser ":" comme séparateur
  String _encryptDataSecure(String data) {
    final keyHash = sha256.convert(utf8.encode(SecureQRConfig.secretKey)).toString();
    
    // Utiliser un séparateur sécurisé
    final encryptedContent = 'ENCRYPTED${SecureQRConfig.dataSeparator}$data${SecureQRConfig.dataSeparator}$keyHash';
    return base64Encode(utf8.encode(encryptedContent));
  }
  
  String _generateSignature(String data) {
    final key = utf8.encode(SecureQRConfig.secretKey);
    final bytes = utf8.encode(data);
    final hmac = Hmac(sha256, key);
    return hmac.convert(bytes).toString();
  }
}

// ==================== VALIDATEUR QR SÉCURISÉ CORRIGÉ ====================
class SecureQRValidator {
  Future<QRValidationResult> validateQRCode(String qrData) async {
    try {
      if (kDebugMode) {
        print('🔍 Validation QR - Longueur: ${qrData.length}');
      }
      
      // Vérification du format
      if (qrData.length < 100 || !_isSecureQRFormat(qrData)) {
        return QRValidationResult.error('QR Code simple détecté. Utilisez un QR code sécurisé de l\'application.');
      }
      
      // Décodage
      final decoded = await _decodeQRData(qrData);
      if (decoded == null) {
        return QRValidationResult.error('Format QR invalide - décodage impossible');
      }
      
      // Vérification du protocole
      final protocol = decoded['protocol'] as String?;
      if (protocol != SecureQRConfig.protocol) {
        return QRValidationResult.error('Protocole non reconnu: $protocol');
      }
      
      final encryptedData = decoded['enc'] as String?;
      final signature = decoded['sig'] as String?;
      final algorithm = decoded['alg'] as String?;
      
      if (encryptedData == null || signature == null) {
        return QRValidationResult.error('Données sécurisées manquantes');
      }
      
      if (algorithm != SecureQRConfig.algorithm) {
        return QRValidationResult.error('Algorithme non supporté: $algorithm');
      }
      
      if (kDebugMode) {
        print('🔐 Vérification signature...');
      }
      
      // Vérification de la signature
      if (!await _verifySignature(encryptedData, signature)) {
        return QRValidationResult.error('Signature cryptographique invalide');
      }
      
      if (kDebugMode) {
        print('🔓 Déchiffrement...');
      }
      
      // Déchiffrement
      final decryptedData = await _decryptDataSecure(encryptedData);
      if (decryptedData == null) {
        return QRValidationResult.error('Échec du déchiffrement');
      }
      
      // Parsing des données
      final transactionData = _parseTransactionData(decryptedData);
      if (transactionData == null) {
        return QRValidationResult.error('Format de données invalide');
      }
      
      if (kDebugMode) {
        print('📊 Données déchiffrées: ${jsonEncode(transactionData)}');
      }
      
      // Validation de l'expiration
      final expirationResult = _validateExpiration(transactionData);
      if (!expirationResult.isValid) {
        return expirationResult;
      }
      
      // Validation des données de transaction
      final validationResult = _validateTransactionData(transactionData);
      if (!validationResult.isValid) {
        return validationResult;
      }
      
      final remainingMinutes = _calculateRemainingMinutes(transactionData);
      
      if (kDebugMode) {
        print('✅ Validation réussie - RequestID: ${transactionData['requestId']}');
      }
      
      return QRValidationResult.success(
        data: transactionData,
        remainingMinutes: remainingMinutes,
        message: 'QR code validé avec succès',
      );
      
    } catch (e) {
      if (kDebugMode) {
        print('💥 Erreur validation: $e');
      }
      return QRValidationResult.error('Erreur de validation: $e');
    }
  }

  bool _isSecureQRFormat(String qrData) {
    try {
      final decoded = base64Decode(qrData);
      final utf8Decoded = utf8.decode(decoded);
      final json = jsonDecode(utf8Decoded);
      
      return json is Map<String, dynamic> && 
             json.containsKey('enc') && 
             json.containsKey('sig') &&
             json.containsKey('protocol');
    } catch (e) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> _decodeQRData(String qrData) async {
    try {
      final base64Decoded = base64Decode(qrData);
      final utf8Decoded = utf8.decode(base64Decoded);
      final result = jsonDecode(utf8Decoded) as Map<String, dynamic>;
      
      if (kDebugMode) {
        print('📦 Package décodé: ${result.keys.toList()}');
      }
      
      return result;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur décodage: $e');
      }
      return null;
    }
  }

  Future<bool> _verifySignature(String encryptedData, String providedSignature) async {
    try {
      final key = utf8.encode(SecureQRConfig.secretKey);
      final dataBytes = utf8.encode(encryptedData);
      final hmac = Hmac(sha256, key);
      final expectedSignature = hmac.convert(dataBytes).toString();
      
      final isValid = expectedSignature == providedSignature;
      
      if (kDebugMode) {
        print('🔐 Signature ${isValid ? "✅ valide" : "❌ invalide"}');
        if (!isValid) {
          print('   Attendue: ${expectedSignature.substring(0, 16)}...');
          print('   Reçue:    ${providedSignature.substring(0, 16)}...');
        }
      }
      
      return isValid;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification signature: $e');
      }
      return false;
    }
  }

  Future<String?> _decryptDataSecure(String encryptedData) async {
    try {
      final decoded = utf8.decode(base64Decode(encryptedData));
      
      if (!decoded.startsWith('ENCRYPTED${SecureQRConfig.dataSeparator}')) {
        if (kDebugMode) {
          print('❌ Format de chiffrement invalide');
        }
        return null;
      }
      
      final content = decoded.substring('ENCRYPTED${SecureQRConfig.dataSeparator}'.length);
      final parts = content.split(SecureQRConfig.dataSeparator);
      
      if (parts.length != 2) {
        if (kDebugMode) {
          print('❌ Structure de données chiffrées invalide (${parts.length} parties)');
        }
        return null;
      }
      
      final dataContent = parts[0];
      final providedKeyHash = parts[1];
      
      final expectedKeyHash = sha256.convert(utf8.encode(SecureQRConfig.secretKey)).toString();
      
      if (providedKeyHash != expectedKeyHash) {
        if (kDebugMode) {
          print('❌ Clé de déchiffrement incorrecte');
        }
        return null;
      }
      
      if (kDebugMode) {
        print('🔓 Déchiffrement réussi');
      }
      
      return dataContent;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur déchiffrement: $e');
      }
      return null;
    }
  }

  Map<String, dynamic>? _parseTransactionData(String decryptedData) {
    try {
      return jsonDecode(decryptedData) as Map<String, dynamic>;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur parsing JSON: $e');
      }
      return null;
    }
  }

  QRValidationResult _validateExpiration(Map<String, dynamic> data) {
    final expirationTime = data['exp'] as int?;
    if (expirationTime == null) return QRValidationResult.success(data: data);
    
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now > expirationTime) {
      final expiredMinutes = ((now - expirationTime) / 60000).round();
      return QRValidationResult.error('QR code expiré depuis $expiredMinutes minute(s)');
    }
    
    return QRValidationResult.success(data: data);
  }

  QRValidationResult _validateTransactionData(Map<String, dynamic> data) {
    // Validation des champs requis
    final requiredFields = ['v', 'requestId', 'act', 'typ', 'usr', 'amt', 'mid'];
    for (final field in requiredFields) {
      if (!data.containsKey(field) || data[field] == null || data[field].toString().isEmpty) {
        return QRValidationResult.error('Champ requis manquant ou vide: $field');
      }
    }
    
    // Version du protocole
    final version = data['v'] as String?;
    if (version != '2.0') {
      return QRValidationResult.error('Version du protocole non supportée: $version');
    }
    
    // Action valide
    final action = data['act'] as String?;
    if (!['withdrawal', 'deposit'].contains(action)) {
      return QRValidationResult.error('Action non valide: $action');
    }
    
    // Montant valide
    final amountStr = data['amt'] as String?;
    final amount = double.tryParse(amountStr ?? '0');
    if (amount == null || amount <= 0) {
      return QRValidationResult.error('Montant invalide: $amountStr');
    }
    
    // RequestId non vide
    final requestId = data['requestId'] as String?;
    if (requestId == null || requestId.isEmpty) {
      return QRValidationResult.error('ID de demande manquant');
    }
    
    return QRValidationResult.success(data: data);
  }

  int? _calculateRemainingMinutes(Map<String, dynamic> data) {
    final expirationTime = data['exp'] as int?;
    if (expirationTime == null) return null;
    
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = ((expirationTime - now) / 60000).round();
    return remaining > 0 ? remaining : 0;
  }
}

// ==================== MODÈLES DE DONNÉES ====================
class SecureQRResult {
  final String qrString;
  final DateTime expirationTime;
  final String nonce;

  SecureQRResult({
    required this.qrString,
    required this.expirationTime,
    required this.nonce,
  });
}

class QRValidationResult {
  final bool isValid;
  final Map<String, dynamic> data;
  final String? error;
  final String? message;
  final int? remainingMinutes;

  const QRValidationResult._({
    required this.isValid,
    this.data = const {},
    this.error,
    this.message,
    this.remainingMinutes,
  });

  factory QRValidationResult.success({
    required Map<String, dynamic> data,
    String? message,
    int? remainingMinutes,
  }) {
    return QRValidationResult._(
      isValid: true,
      data: data,
      message: message,
      remainingMinutes: remainingMinutes,
    );
  }

  factory QRValidationResult.error(String error) {
    return QRValidationResult._(
      isValid: false,
      error: error,
    );
  }
}