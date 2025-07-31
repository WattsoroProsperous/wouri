import 'dart:async';
import 'dart:convert';
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// =====================================================
// SERVICE D'EXPIRATION DES DEMANDES CASH
// =====================================================

class CashRequestExpirationService {
  static final CashRequestExpirationService _instance = CashRequestExpirationService._internal();
  factory CashRequestExpirationService() => _instance;
  CashRequestExpirationService._internal();

  Timer? _expirationTimer;
  bool _isWatching = false;

  void startExpirationWatcher() {
    if (_isWatching) return;
    
    _isWatching = true;
    _expirationTimer?.cancel();
    
    // Vérifier les expirations toutes les minutes
    _expirationTimer = Timer.periodic(Duration(minutes: 1), (timer) {
      _checkExpiredRequests();
    });
    
    print('🕐 Service d\'expiration des demandes démarré');
  }

  void stopExpirationWatcher() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
    _isWatching = false;
    print('⏹️ Service d\'expiration des demandes arrêté');
  }

  void _checkExpiredRequests() {
    // Cette méthode sera appelée par le provider pour vérifier les expirations
    // La logique sera implémentée dans le provider qui a accès au context
    print('🔍 Vérification des demandes expirées...');
  }

  void dispose() {
    stopExpirationWatcher();
  }
}

// =====================================================
// EXTENSION DU CASH REQUESTS PROVIDER POUR GESTION EXPIRATION
// =====================================================

extension CashRequestExpirationExtension on CashRequestsProvider {
  get _cashRequests => cashRequests;

  
  void checkAndExpireRequests() {
    final now = DateTime.now();
    bool hasExpiredRequests = false;
    
    for (final request in _cashRequests) {
      // Vérifier l'expiration des QR codes
      if (request.status == 'qr_generated' && 
          request.qrExpiresAt != null && 
          now.isAfter(request.qrExpiresAt!)) {
        
        print('⏰ QR Code expiré pour la demande ${request.id}');
        
        // Marquer comme expiré et régénérer un nouveau QR
        updateCashRequestStatus(
          request.id,
          'matched', // Retour au statut matched pour permettre nouvelle génération
          qrCode: null, cancellationReason: '', // Supprimer l'ancien QR
        );
        
        hasExpiredRequests = true;
      }
      
      // Vérifier l'expiration des demandes en attente (24h)
      if ((request.status == 'pending' || request.status == 'matched') &&
          now.difference(request.createdAt).inHours > 24) {
        
        print('⏰ Demande expirée après 24h: ${request.id}');
        
        updateCashRequestStatus(
          request.id,
          'cancelled',
          cancellationReason: 'Expiration automatique après 24h',
        );
        
        hasExpiredRequests = true;
      }
    }
    
    if (hasExpiredRequests) {
      notifyListeners();
    }
  }
}

// =====================================================
// WIDGET DE NOTIFICATION D'EXPIRATION
// =====================================================

class ExpirationNotificationWidget extends StatefulWidget {
  final CashRequest request;
  final VoidCallback? onRefresh;

  const ExpirationNotificationWidget({
    super.key,
    required this.request,
    this.onRefresh,
  });

  @override
  _ExpirationNotificationWidgetState createState() => _ExpirationNotificationWidgetState();
}

class _ExpirationNotificationWidgetState extends State<ExpirationNotificationWidget> {
  Timer? _countdownTimer;
  Duration? _timeRemaining;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdown() {
    _updateTimeRemaining();
    
    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      _updateTimeRemaining();
      
      if (_timeRemaining == null || _timeRemaining!.isNegative) {
        timer.cancel();
        if (widget.onRefresh != null) {
          widget.onRefresh!();
        }
      }
    });
  }

  void _updateTimeRemaining() {
    if (widget.request.qrExpiresAt != null) {
      final now = DateTime.now();
      final remaining = widget.request.qrExpiresAt!.difference(now);
      
      setState(() {
        _timeRemaining = remaining.isNegative ? Duration.zero : remaining;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_timeRemaining == null) {
      return SizedBox.shrink();
    }

    final isExpired = _timeRemaining!.isNegative || _timeRemaining == Duration.zero;
    final isExpiringSoon = _timeRemaining!.inMinutes < 5;

    if (isExpired) {
      return Container(
        margin: EdgeInsets.all(16),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'QR Code expiré. Appuyez sur rafraîchir pour en générer un nouveau.',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (widget.onRefresh != null)
              IconButton(
                icon: Icon(Icons.refresh, color: Colors.red, size: 20),
                onPressed: widget.onRefresh,
                tooltip: 'Rafraîchir',
              ),
          ],
        ),
      );
    }

    if (isExpiringSoon) {
      return Container(
        margin: EdgeInsets.all(16),
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber, color: Colors.orange, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'QR Code expire dans ${_formatDuration(_timeRemaining!)}',
                style: TextStyle(
                  color: Colors.orange,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox.shrink();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

// =====================================================
// HELPER FUNCTIONS POUR LA GESTION DES EXPIRATIONS
// =====================================================

class ExpirationHelper {
  
  /// Calcule le temps restant avant expiration d'un QR code
  static Duration? getQRTimeRemaining(CashRequest request) {
    if (request.qrExpiresAt == null) return null;
    
    final now = DateTime.now();
    final remaining = request.qrExpiresAt!.difference(now);
    
    return remaining.isNegative ? Duration.zero : remaining;
  }
  
  /// Vérifie si un QR code est expiré
  static bool isQRExpired(CashRequest request) {
    if (request.qrExpiresAt == null) return false;
    return DateTime.now().isAfter(request.qrExpiresAt!);
  }
  
  /// Vérifie si un QR code expire bientôt (moins de 5 minutes)
  static bool isQRExpiringSoon(CashRequest request) {
    final remaining = getQRTimeRemaining(request);
    if (remaining == null) return false;
    return remaining.inMinutes < 5 && remaining > Duration.zero;
  }
  
  /// Vérifie si une demande est expirée (plus de 24h)
  static bool isRequestExpired(CashRequest request) {
    final now = DateTime.now();
    return now.difference(request.createdAt).inHours > 24;
  }
  
  /// Calcule le délai d'expiration standard pour un QR code (15 minutes)
  static DateTime calculateQRExpiration() {
    return DateTime.now().add(Duration(minutes: 15));
  }
  
  /// Format d'affichage pour un délai d'expiration
  static String formatExpirationTime(DateTime expirationTime) {
    final remaining = expirationTime.difference(DateTime.now());
    
    if (remaining.isNegative) {
      return 'Expiré';
    }
    
    if (remaining.inHours > 0) {
      return '${remaining.inHours}h ${remaining.inMinutes % 60}m';
    } else if (remaining.inMinutes > 0) {
      return '${remaining.inMinutes}m ${remaining.inSeconds % 60}s';
    } else {
      return '${remaining.inSeconds}s';
    }
  }
  
  /// Génère les métadonnées d'expiration pour un QR code
  static Map<String, dynamic> generateExpirationMetadata() {
    final now = DateTime.now();
    final expiration = calculateQRExpiration();
    
    return {
      'generated_at': now.toIso8601String(),
      'expires_at': expiration.toIso8601String(),
      'validity_minutes': 15,
      'auto_refresh_minutes': 10,
    };
  }
}

// =====================================================
// WIDGET D'AFFICHAGE DU STATUT D'EXPIRATION
// =====================================================

class ExpirationStatusIndicator extends StatelessWidget {
  final CashRequest request;
  final bool showCountdown;

  const ExpirationStatusIndicator({
    super.key,
    required this.request,
    this.showCountdown = true,
  });

  @override
  Widget build(BuildContext context) {
    final isExpired = ExpirationHelper.isQRExpired(request);
    final isExpiringSoon = ExpirationHelper.isQRExpiringSoon(request);
    final timeRemaining = ExpirationHelper.getQRTimeRemaining(request);

    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (isExpired) {
      statusColor = Colors.red;
      statusIcon = Icons.error_outline;
      statusText = 'Expiré';
    } else if (isExpiringSoon) {
      statusColor = Colors.orange;
      statusIcon = Icons.warning_amber;
      statusText = 'Expire bientôt';
    } else {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle_outline;
      statusText = 'Actif';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(statusIcon, color: statusColor, size: 16),
        SizedBox(width: 4),
        Text(
          statusText,
          style: TextStyle(
            color: statusColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (showCountdown && timeRemaining != null && !isExpired) ...[
          SizedBox(width: 8),
          Text(
            ExpirationHelper.formatExpirationTime(request.qrExpiresAt!),
            style: TextStyle(
              color: statusColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}

// =====================================================
// MIXIN POUR LES WIDGETS QUI GÈRENT L'EXPIRATION
// =====================================================

mixin ExpirationMixin<T extends StatefulWidget> on State<T> {
  Timer? _expirationTimer;
  
  void startExpirationWatcher(CashRequest request, VoidCallback onExpired) {
    _stopExpirationWatcher();
    
    if (request.qrExpiresAt == null) return;
    
    final timeUntilExpiration = request.qrExpiresAt!.difference(DateTime.now());
    
    if (timeUntilExpiration.isNegative) {
      // Déjà expiré
      onExpired();
      return;
    }
    
    // Programmer l'expiration
    _expirationTimer = Timer(timeUntilExpiration, () {
      if (mounted) {
        onExpired();
      }
    });
    
    print('⏰ Surveillance d\'expiration programmée pour ${ExpirationHelper.formatExpirationTime(request.qrExpiresAt!)}');
  }
  
  void _stopExpirationWatcher() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
  }
  
  @override
  void dispose() {
    _stopExpirationWatcher();
    super.dispose();
  }
}