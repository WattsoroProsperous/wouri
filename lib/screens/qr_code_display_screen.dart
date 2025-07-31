import 'dart:async';

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/app_providers.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRDisplayScreen extends StatefulWidget {
  final CashRequest request;

  const QRDisplayScreen({
    super.key,
    required this.request, 
    required User user,
  });

  @override
  _QRDisplayScreenState createState() => _QRDisplayScreenState();
}

class _QRDisplayScreenState extends State<QRDisplayScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _countdownController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _countdownAnimation;
  
  String? _secureQRData;
  Timer? _refreshTimer;
  Timer? _countdownTimer;
  DateTime? _expirationTime;
  int _remainingSeconds = 0;
  bool _isExpired = false;
  bool _isInitialized = false; // ⭐ AJOUT: Variable manquante
  final bool _isGeneratingQR = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    
    // ⭐ CORRECTION: Ne pas régénérer - utiliser le QR existant
    if (widget.request.qrCode != null && widget.request.qrCode!.isNotEmpty) {
      setState(() {
        _secureQRData = widget.request.qrCode;
        _expirationTime = widget.request.qrExpiresAt;
        _isInitialized = true;
        _errorMessage = null;
      });
      _startCountdown();
      
      if (kDebugMode) {
        print('✅ QR Code récupéré depuis la demande');
        print('📱 QR longueur: ${_secureQRData!.length}');
        print('⏰ Expiration: $_expirationTime');
      }
    } else {
      // Si pas de QR, afficher une erreur
      setState(() {
        _errorMessage = 'Aucun QR code généré par le marchand';
        _isInitialized = false;
      });
      
      if (kDebugMode) {
        print('❌ Aucun QR code trouvé dans la demande');
        print('📊 Statut de la demande: ${widget.request.status}');
      }
    }
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _countdownController = AnimationController(
      duration: const Duration(seconds: 60),
      vsync: this,
    );
    
    _countdownAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _countdownController,
      curve: Curves.linear,
    ));
  }

  // ⭐ SUPPRIMÉ: _generateSimpleQR() - Ne plus régénérer côté client

  void _scheduleRefresh() {
    _refreshTimer?.cancel();
    // ⭐ CORRECTION: Ne plus planifier de régénération automatique
    // Le QR doit être géré uniquement par le merchant
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_expirationTime != null) {
        final now = DateTime.now();
        final difference = _expirationTime!.difference(now);
        
        setState(() {
          _remainingSeconds = difference.inSeconds;
          _isExpired = _remainingSeconds <= 0;
        });
        
        if (_isExpired) {
          timer.cancel();
          _pulseController.stop();
          
          if (kDebugMode) {
            print('⏰ QR Code expiré');
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _countdownController.dispose();
    _refreshTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('QR Code - ${widget.request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'}'),
        actions: [
          // ⭐ CORRECTION: Pas de régénération côté client
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _showRefreshInfo(),
            tooltip: 'Information rafraîchissement',
          ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _showSecurityInfo(),
            tooltip: 'Informations de sécurité',
          ),
        ],
      ),
      body: Consumer<CashRequestsProvider>(
        builder: (context, cashProvider, child) {
          // Trouver la demande mise à jour
          final updatedRequest = cashProvider.cashRequests
              .firstWhere((req) => req.id == widget.request.id, 
                        orElse: () => widget.request);
          
          return SingleChildScrollView(
            padding: EdgeInsets.all(AppTheme.spacingLg),
            child: Column(
              children: [
                // Statut de sécurité
                _buildSecurityStatusCard(isTablet, updatedRequest),
                SizedBox(height: AppTheme.spacingXl),
                
                // QR Code principal
                _buildMainQRCard(isTablet, updatedRequest),
                SizedBox(height: AppTheme.spacingXl),
                
                // Informations de transaction
                _buildTransactionDetails(isTablet, updatedRequest),
                SizedBox(height: AppTheme.spacingXl),
                
                // Instructions de sécurité
                _buildSecurityInstructions(isTablet),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSecurityStatusCard(bool isTablet, CashRequest request) {
    Color statusColor;
    IconData statusIcon;
    String statusText;
    
    if (request.status == 'completed') {
      statusColor = AppColors.success;
      statusIcon = Icons.check_circle_outline;
      statusText = 'Transaction terminée';
    } else if (request.status == 'validated') {
      statusColor = AppColors.primary;
      statusIcon = Icons.timer_outlined;
      statusText = 'En cours de validation';
    } else if (_isExpired) {
      statusColor = AppColors.error;
      statusIcon = Icons.error_outline_rounded;
      statusText = 'Code expiré';
    } else if (_remainingSeconds < 300) {
      statusColor = AppColors.warning;
      statusIcon = Icons.warning_amber_rounded;
      statusText = 'Expire bientôt';
    } else if (_isInitialized && _secureQRData != null) {
      statusColor = AppColors.success;
      statusIcon = Icons.security_rounded;
      statusText = 'Code actif';
    } else {
      statusColor = AppColors.error;
      statusIcon = Icons.error_outline_rounded;
      statusText = 'Code non disponible';
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [statusColor.withOpacity(0.1), statusColor.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: statusColor.withOpacity(0.3), width: 2),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(statusIcon, color: statusColor, size: isTablet ? 32 : 28),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      statusText,
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                    if (!_isExpired && request.status != 'completed' && _isInitialized) ...[
                      SizedBox(height: AppTheme.spacing2xs),
                      Text(
                        'Expire dans ${_formatCountdown(_remainingSeconds)}',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (request.status == 'completed') ...[
                      SizedBox(height: AppTheme.spacing2xs),
                      Text(
                        'Transaction validée avec succès',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.success,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!_isExpired && request.status != 'completed' && _isInitialized)
                _buildCountdownCircle(),
            ],
          ),
          
          if (_isExpired && request.status != 'completed') ...[
            SizedBox(height: AppTheme.spacingMd),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.error, size: 20),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'QR code expiré. Contactez le marchand pour générer un nouveau code.',
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_errorMessage != null) ...[
            SizedBox(height: AppTheme.spacingMd),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: AppColors.error, size: 20),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCountdownCircle() {
    final progress = _remainingSeconds / (15 * 60); // 15 minutes total
    final color = progress > 0.5 ? AppColors.success :
                  progress > 0.2 ? AppColors.warning :
                  AppColors.error;

    return SizedBox(
      width: 50,
      height: 50,
      child: Stack(
        children: [
          CircularProgressIndicator(
            value: progress,
            strokeWidth: 4,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Center(
            child: Text(
              '${(_remainingSeconds / 60).ceil()}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainQRCard(bool isTablet, CashRequest request) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: (_isExpired || request.status == 'completed') ? 1.0 : _pulseAnimation.value,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppTheme.spacingXl),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: (_isExpired || request.status == 'completed') 
                  ? [AppColors.surface, AppColors.surface]
                  : [Colors.white, Colors.white.withOpacity(0.9)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radius2xl),
              boxShadow: (_isExpired || request.status == 'completed') 
                ? AppTheme.shadowSm
                : [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                  ],
            ),
            child: Column(
              children: [
                // En-tête du QR
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingSm),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(Icons.qr_code_2_rounded, color: AppColors.primary, size: isTablet ? 28 : 24),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Code QR de Transaction',
                            style: TextStyle(
                              fontSize: isTablet ? 20 : 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            _isInitialized ? 'Présentez ce code au marchand' : 'En attente de génération',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: _getStatusColor(request.status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        _getStatusText(request.status),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _getStatusColor(request.status),
                        ),
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: AppTheme.spacingXl),
                
                // QR Code
                if (_secureQRData != null && _isInitialized)
                  _buildQRCodeDisplay(isTablet, request)
                else
                  _buildNoQRCodeView(isTablet),
                
                SizedBox(height: AppTheme.spacingLg),
                
                // Actions QR
                if (!_isExpired && request.status != 'completed' && _secureQRData != null && _isInitialized) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildQRAction(Icons.copy_rounded, 'Copier', () => _copyQRData()),
                      _buildQRAction(Icons.share_rounded, 'Partager', () => _shareQR()),
                      _buildQRAction(Icons.save_alt_rounded, 'Sauver', () => _saveQR()),
                    ],
                  ),
                  SizedBox(height: AppTheme.spacingLg),
                ],
                
                // Montant de la transaction
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppTheme.spacingLg),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.request.type == 'withdrawal' 
                        ? [AppColors.accent, AppColors.accent.withOpacity(0.8)]
                        : [AppColors.success, AppColors.success.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.request.type == 'withdrawal' ? 'Montant à retirer' : 'Montant à déposer',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: isTablet ? 16 : 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: AppTheme.spacingXs),
                      Text(
                        '${widget.request.finalAmount.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 32 : 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      if (widget.request.adjustedAmount != null && 
                          widget.request.adjustedAmount != widget.request.amount) ...[
                        SizedBox(height: AppTheme.spacingXs),
                        Text(
                          'Montant ajusté par le marchand',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ⭐ CORRECTION: Vue quand pas de QR code
  Widget _buildNoQRCodeView(bool isTablet) {
    return Container(
      width: isTablet ? 280 : 240,
      height: isTablet ? 280 : 240,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.textTertiary.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.qr_code_rounded, // ⭐ CORRECTION: Icône existante
            color: AppColors.textSecondary, 
            size: 48
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'QR Code non disponible',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: AppTheme.spacingXs),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingMd),
            child: Text(
              'Le marchand doit d\'abord valider votre demande pour générer le QR code',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQRCodeDisplay(bool isTablet, CashRequest request) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: isTablet ? 280 : 240,
          height: isTablet ? 280 : 240,
          padding: EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            boxShadow: AppTheme.shadowMd,
          ),
          child: QrImageView(
            data: _secureQRData!,
            version: QrVersions.auto,
            size: isTablet ? 240 : 200,
            backgroundColor: Colors.white,
            foregroundColor: (_isExpired || request.status == 'completed') 
              ? AppColors.textSecondary 
              : AppColors.textPrimary,
            padding: EdgeInsets.all(AppTheme.spacingXs),
            errorCorrectionLevel: QrErrorCorrectLevel.H,
          ),
        ),
        
        // Overlay d'expiration ou de completion
        if (_isExpired || request.status == 'completed')
          Container(
            width: isTablet ? 280 : 240,
            height: isTablet ? 280 : 240,
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  request.status == 'completed' 
                    ? Icons.check_circle_outline 
                    : Icons.access_time_filled_rounded, 
                  color: Colors.white, 
                  size: isTablet ? 48 : 40
                ),
                SizedBox(height: AppTheme.spacingSm),
                Text(
                  request.status == 'completed' 
                    ? 'Transaction Terminée' 
                    : 'Code Expiré',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 18 : 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppTheme.spacingXs),
                Text(
                  request.status == 'completed' 
                    ? 'Validation réussie' 
                    : 'Contactez le marchand',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildQRAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: AppTheme.spacingXs,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: AppColors.primary.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 20),
            SizedBox(height: AppTheme.spacing2xs),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionDetails(bool isTablet, CashRequest request) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(AppTheme.spacingLg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            boxShadow: AppTheme.shadowSm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: AppColors.primary, size: isTablet ? 24 : 20),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Détails de la Transaction',
                    style: TextStyle(
                      fontSize: isTablet ? 18 : 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              
              _buildSecureDetailRow('👤 Utilisateur:', authProvider.currentUser?.name ?? 'N/A'),
              _buildSecureDetailRow('🏪 Marchand:', request.merchantName ?? 'En attente d\'assignation'),
              _buildSecureDetailRow('📍 Localisation:', request.merchantLocation ?? 'Non spécifiée'),
              _buildSecureDetailRow('🆔 Request ID:', '${request.id.substring(0, 8)}...'),
              _buildSecureDetailRow('📊 Statut:', _getStatusText(request.status)),
              if (_expirationTime != null)
                _buildSecureDetailRow('⏳ Expire à:', _formatDateTime(_expirationTime!)),
              if (request.pickupDate != null)
                _buildSecureDetailRow('📅 Récupération:', _formatDateTime(request.pickupDate!)),
              if (request.merchantNotes != null && request.merchantNotes!.isNotEmpty)
                _buildSecureDetailRow('📝 Instructions:', request.merchantNotes!),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSecureDetailRow(String label, String value) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityInstructions(bool isTablet) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withOpacity(0.1), AppColors.primary.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppColors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded, color: AppColors.primary, size: isTablet ? 24 : 20),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Instructions d\'utilisation',
                style: TextStyle(
                  fontSize: isTablet ? 18 : 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          
          _buildSecurityInstruction('📱', 'Présentez cet écran au marchand'),
          _buildSecurityInstruction('🔍', 'Le marchand scannera votre QR code'),
          _buildSecurityInstruction('⏰', 'Le code expire automatiquement pour votre sécurité'),
          _buildSecurityInstruction('🚫', 'Ne partagez jamais votre code avec des inconnus'),
          _buildSecurityInstruction('✅', 'Vérifiez toujours l\'identité du marchand'),
          _buildSecurityInstruction('🔒', 'Ce code est unique à cette transaction'),
        ],
      ),
    );
  }

  Widget _buildSecurityInstruction(String icon, String text) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppColors.success;
      case 'validated':
      case 'qr_generated':
        return AppColors.primary;
      case 'cancelled':
      case 'rejected':
        return AppColors.error;
      case 'pending':
      case 'matched':
        return AppColors.warning;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'pending':
        return 'EN ATTENTE';
      case 'matched':
        return 'ASSIGNÉ';
      case 'qr_generated':
        return 'QR GÉNÉRÉ';
      case 'validated':
        return 'VALIDÉ';
      case 'completed':
        return 'TERMINÉ';
      case 'cancelled':
        return 'ANNULÉ';
      case 'rejected':
        return 'REJETÉ';
      default:
        return status.toUpperCase();
    }
  }

  void _copyQRData() {
    if (_secureQRData != null && !_isExpired) {
      Clipboard.setData(ClipboardData(text: _secureQRData!));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              SizedBox(width: AppTheme.spacingSm),
              const Text('Code QR copié dans le presse-papiers'),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        ),
      );
    }
  }

  void _shareQR() {
    if (!_isExpired) {
      // Implémentation du partage
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Fonctionnalité de partage en cours de développement'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  void _saveQR() {
    if (!_isExpired) {
      // Implémentation de la sauvegarde
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Fonctionnalité de sauvegarde en cours de développement'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  // ⭐ NOUVEAU: Information sur le rafraîchissement
  void _showRefreshInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: AppColors.primary),
            SizedBox(width: AppTheme.spacingSm),
            const Text('Information'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Le QR code est généré uniquement par le marchand après validation de votre demande.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: AppTheme.spacingMd),
            const Text(
              'Si votre code a expiré ou n\'est pas disponible, contactez directement le marchand pour qu\'il génère un nouveau code.',
            ),
            SizedBox(height: AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(Icons.security_rounded, color: AppColors.primary, size: 16),
                  SizedBox(width: AppTheme.spacingXs),
                  Expanded(
                    child: Text(
                      'Cette mesure garantit la sécurité de vos transactions.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  void _showSecurityInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        title: Row(
          children: [
            Icon(Icons.security, color: AppColors.primary),
            SizedBox(width: AppTheme.spacingSm),
            const Text('Sécurité du QR Code'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Votre QR code utilise plusieurs couches de sécurité :',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: AppTheme.spacingMd),
            _buildSecurityFeature('🔐 Chiffrement sécurisé', 'Données protégées par chiffrement'),
            _buildSecurityFeature('⏰ Expiration automatique', 'Code invalide après expiration'),
            _buildSecurityFeature('🔢 Code unique', 'Impossible à réutiliser'),
            _buildSecurityFeature('🆔 Lié à la demande', 'Spécifique à votre transaction'),
            _buildSecurityFeature('👤 Validation marchand', 'Seul le bon marchand peut traiter'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityFeature(String title, String description) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
              fontSize: 14,
            ),
          ),
          SizedBox(height: AppTheme.spacing2xs),
          Text(
            description,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _formatCountdown(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes}m ${remainingSeconds}s';
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}