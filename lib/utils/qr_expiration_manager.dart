import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/data_model.dart';
import '../services/database_service.dart';

// =====================================================
// GÉNÉRATEUR QR AVEC EXPIRATION INTELLIGENTE
// =====================================================

class QRExpirationManager {
  static const String _secretKey = 'your-ultra-secret-key-2024';
  
  /// Génère un QR code avec expiration intelligente
  static String generateQRWithSmartExpiration({
    required String action,
    required String requestId,
    required String userAccount,
    required String amount,
    required String merchantId,
    DateTime? pickupDate, // Date fixée par le marchand
  }) {
    final now = DateTime.now();
    
    // Calculer la date d'expiration intelligente
    DateTime expirationTime;
    
    if (pickupDate != null) {
      // Si une date de pickup est fixée, le QR expire à cette date + 1 heure de marge
      expirationTime = pickupDate.add(Duration(hours: 1));
      
      // Sécurité : minimum 30 minutes d'avance
      final minExpiration = now.add(Duration(minutes: 30));
      if (expirationTime.isBefore(minExpiration)) {
        expirationTime = minExpiration;
      }
    } else {
      // Si aucune date fixée, expiration par défaut à 5 jours
      expirationTime = now.add(Duration(days: 5));
    }
    
    final timestamp = now.millisecondsSinceEpoch;
    
    // Format du QR amélioré avec expiration
    return '$action:$requestId:$userAccount:$amount:$merchantId:${expirationTime.millisecondsSinceEpoch}:$timestamp';
  }
  
  /// Vérifie si un QR code est expiré
  static bool isQRExpired(String qrCode) {
    try {
      final parts = qrCode.split(':');
      if (parts.length >= 6) {
        final expirationTimestamp = int.tryParse(parts[5]);
        if (expirationTimestamp != null) {
          final expirationTime = DateTime.fromMillisecondsSinceEpoch(expirationTimestamp);
          return DateTime.now().isAfter(expirationTime);
        }
      }
      return false;
    } catch (e) {
      return true; // En cas d'erreur, considérer comme expiré
    }
  }
  
  /// Extrait l'heure d'expiration d'un QR code
  static DateTime? getQRExpirationTime(String qrCode) {
    try {
      final parts = qrCode.split(':');
      if (parts.length >= 6) {
        final expirationTimestamp = int.tryParse(parts[5]);
        if (expirationTimestamp != null) {
          return DateTime.fromMillisecondsSinceEpoch(expirationTimestamp);
        }
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}

// =====================================================
// SERVICE DE SURVEILLANCE D'EXPIRATION
// =====================================================

class CashRequestExpirationService {
  static final CashRequestExpirationService _instance = CashRequestExpirationService._internal();
  factory CashRequestExpirationService() => _instance;
  CashRequestExpirationService._internal();
  
  Timer? _expirationTimer;
  final DatabaseService _databaseService = DatabaseService();
  bool _isRunning = false;
  
  /// Démarre la surveillance d'expiration
  void startExpirationWatcher() {
    if (_isRunning) return;
    
    _isRunning = true;
    print('🕐 Démarrage du service d\'expiration des demandes de cash');
    
    // Vérifier toutes les 10 minutes
    _expirationTimer = Timer.periodic(Duration(minutes: 10), (_) {
      _checkAndExpireRequests();
    });
    
    // Vérification immédiate
    _checkAndExpireRequests();
  }
  
  /// Arrête la surveillance
  void stopExpirationWatcher() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
    _isRunning = false;
    print('⏹️ Arrêt du service d\'expiration');
  }
  
  /// Vérifie et expire les demandes périmées
  Future<void> _checkAndExpireRequests() async {
    try {
      print('🔍 Vérification des demandes expirées...');
      
      // Récupérer toutes les demandes actives
      final activeRequests = await _databaseService.getCashRequests();
      final expiredRequests = <CashRequest>[];
      
      final now = DateTime.now();
      
      for (final request in activeRequests) {
        if (_shouldExpireRequest(request, now)) {
          expiredRequests.add(request);
        }
      }
      
      if (expiredRequests.isNotEmpty) {
        print('⚠️ Trouvé ${expiredRequests.length} demandes expirées');
        
        for (final request in expiredRequests) {
          await _expireRequest(request);
        }
      } else {
        print('✅ Aucune demande expirée trouvée');
      }
      
    } catch (e) {
      print('❌ Erreur lors de la vérification d\'expiration: $e');
    }
  }
  
  /// Détermine si une demande doit être expirée
  bool _shouldExpireRequest(CashRequest request, DateTime now) {
    // Ne concerne que les demandes avec QR actives
    if (!['validated', 'qr_generated'].contains(request.status)) {
      return false;
    }
    
    DateTime expirationDate;
    
    if (request.pickupDate != null) {
      // Si une date de pickup est fixée, expirer 1 heure après cette date
      expirationDate = request.pickupDate!.add(Duration(hours: 1));
    } else {
      // Sinon, expirer 5 jours après la création
      expirationDate = request.createdAt.add(Duration(days: 5));
    }
    
    return now.isAfter(expirationDate);
  }
  
  /// Expire une demande spécifique
  Future<void> _expireRequest(CashRequest request) async {
    try {
      print('❌ Expiration de la demande ${request.id}');
      
      // Mettre à jour le statut en "expired"
      await _databaseService.updateCashRequestStatus(
        request.id,
        'expired', cancellationReason: '',
      );
      
      // Créer une notification pour l'utilisateur
      await _databaseService.addNotification(AppNotification(
        id: Uuid().v4(),
        userAccount: request.userAccount,
        title: 'Demande expirée',
        message: request.pickupDate != null
            ? 'Votre demande de ${request.type == 'withdrawal' ? 'retrait' : 'dépôt'} de ${request.finalAmount.toStringAsFixed(0)} FCFA a expiré car la date de récupération est passée.'
            : 'Votre demande de ${request.type == 'withdrawal' ? 'retrait' : 'dépôt'} de ${request.finalAmount.toStringAsFixed(0)} FCFA a expiré après 5 jours.',
        type: 'warning',
        priority: 'high',
        relatedId: request.id,
        createdAt: DateTime.now(),
      ));
      
      print('✅ Demande ${request.id} expirée avec succès');
      
    } catch (e) {
      print('❌ Erreur lors de l\'expiration de ${request.id}: $e');
    }
  }
  
  bool get isRunning => _isRunning;
}

// =====================================================
// EXTENSION POUR LE MODÈLE CashRequest
// =====================================================

extension CashRequestExpiration on CashRequest {
  /// Calcule la date d'expiration de la demande
  DateTime get calculatedExpirationDate {
    if (pickupDate != null) {
      return pickupDate!.add(Duration(hours: 1));
    } else {
      return createdAt.add(Duration(days: 5));
    }
  }
  
  /// Vérifie si la demande est expirée
  bool get isExpired {
    return DateTime.now().isAfter(calculatedExpirationDate);
  }
  
  /// Temps restant avant expiration
  Duration? get timeUntilExpiration {
    final now = DateTime.now();
    final expiration = calculatedExpirationDate;
    return expiration.isAfter(now) ? expiration.difference(now) : null;
  }
  
  /// Description textuelle de l'expiration
  String get expirationDescription {
    final expiration = calculatedExpirationDate;
    
    if (pickupDate != null) {
      return 'Expire 1h après la récupération (${_formatDateTime(expiration)})';
    } else {
      return 'Expire 5 jours après création (${_formatDateTime(expiration)})';
    }
  }
  
  String _formatDateTime(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
  }
}