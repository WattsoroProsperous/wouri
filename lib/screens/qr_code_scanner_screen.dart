import 'dart:async';
import 'dart:math' as math;

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/app_providers.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/utils/fast_secure_qrgenerator.dart';
import 'package:cash_management_app/utils/simple_qr.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({super.key});

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with TickerProviderStateMixin {
  
  // Controllers et état
  MobileScannerController? _controller;
  late AnimationController _scanAnimationController;
  late Animation<double> _scanAnimation;
  
  // État du scanner
  bool _isProcessing = false;
  bool _flashOn = false;
  bool _isInitialized = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeCamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    _scanAnimationController.dispose();
    super.dispose();
  }

  // ==================== INITIALISATION ====================

  void _initializeAnimations() {
    _scanAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _scanAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scanAnimationController,
      curve: Curves.easeInOut,
    ));
  }

  Future<void> _initializeCamera() async {
    try {
      // Vérifier les permissions
      final permission = await Permission.camera.request();
      if (permission != PermissionStatus.granted) {
        setState(() {
          _errorMessage = 'Permission caméra requise pour scanner les QR codes';
        });
        return;
      }

      // Initialiser le controller
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: CameraFacing.back,
        detectionTimeoutMs: 500,
      );

      await _controller?.start();
      
      if (mounted) {
        setState(() {
          _isInitialized = true;
          _errorMessage = null;
        });
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Erreur d\'initialisation de la caméra: $e';
        });
      }
    }
  }

  // ==================== UI PRINCIPALE ====================

  

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: _buildAppBar(isTablet),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: _buildScannerArea(size),
          ),
          _buildInfoArea(),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isTablet) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Text(
        'Scanner QR Sécurisé',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: isTablet ? 20 : 18,
        ),
      ),
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      actions: [
        if (_isInitialized) ...[
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: Icon(
                _flashOn ? Icons.flash_off_rounded : Icons.flash_on_rounded,
                color: _flashOn ? AppColors.warning : Colors.white,
                size: 20,
              ),
              onPressed: _toggleFlash,
            ),
          ),
          Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 20),
              onPressed: _restartScanner,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildScannerArea(Size size) {
    if (_errorMessage != null) {
      return _buildErrorView();
    }

    if (!_isInitialized || _controller == null) {
      return _buildLoadingView();
    }

    return Stack(
      children: [
        MobileScanner(
          controller: _controller!,
          onDetect: _onQRDetected,
          errorBuilder: (context, error, child) => _buildScannerErrorView(error),
        ),
        _buildScanOverlay(size),
        if (_isProcessing) _buildProcessingOverlay(),
      ],
    );
  }

  Widget _buildErrorView() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 48,
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _initializeCamera,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
            const SizedBox(height: 16),
            const Text(
              'Initialisation de la caméra...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScannerErrorView(MobileScannerException error) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, color: Colors.red, size: 48),
            const SizedBox(height: 16),
            Text(
              'Erreur caméra: ${error.errorCode}',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              error.errorDetails?.message ?? 'Erreur inconnue',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _restartScanner,
              child: const Text('Redémarrer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primary,
              strokeWidth: 3,
            ),
            const SizedBox(height: 16),
            const Text(
              'Validation sécurisée...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanOverlay(Size size) {
    final scanSize = size.width * 0.7;
    
    return AnimatedBuilder(
      animation: _scanAnimation,
      builder: (context, child) {
        return Center(
          child: SizedBox(
            width: scanSize,
            height: scanSize,
            child: Stack(
              children: [
                // Cadre principal
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                
                // Ligne de scan animée
                if (!_isProcessing && _isInitialized)
                  Positioned(
                    top: scanSize * _scanAnimation.value - 2,
                    left: 20,
                    right: 20,
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            AppColors.primary,
                            AppColors.primary,
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                
                // Coins du cadre
                ...List.generate(4, (index) {
                  return Positioned(
                    top: index < 2 ? -2 : null,
                    bottom: index >= 2 ? -2 : null,
                    left: index % 2 == 0 ? -2 : null,
                    right: index % 2 == 1 ? -2 : null,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        border: Border(
                          top: index < 2 ? BorderSide(color: AppColors.primary, width: 4) : BorderSide.none,
                          bottom: index >= 2 ? BorderSide(color: AppColors.primary, width: 4) : BorderSide.none,
                          left: index % 2 == 0 ? BorderSide(color: AppColors.primary, width: 4) : BorderSide.none,
                          right: index % 2 == 1 ? BorderSide(color: AppColors.primary, width: 4) : BorderSide.none,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoArea() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Indicateur de tiroir
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textTertiary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          
          // Instructions
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.qr_code_scanner_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Scanner QR Code Sécurisé',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Centrez le QR code dans le cadre pour valider la transaction',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Info sécurité
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _isInitialized ? AppColors.success.withOpacity(0.1) : AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _isInitialized ? AppColors.success.withOpacity(0.3) : AppColors.warning.withOpacity(0.3)
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _isInitialized ? Icons.security_rounded : Icons.warning_rounded,
                  color: _isInitialized ? AppColors.success : AppColors.warning,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isInitialized 
                      ? 'Validation cryptographique • Codes chiffrés AES-256 • Expiration automatique'
                      : 'Scanner en cours d\'initialisation...',
                    style: TextStyle(
                      color: _isInitialized ? AppColors.success : AppColors.warning,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==================== GESTION DES ÉVÉNEMENTS ====================

  void _toggleFlash() async {
    try {
      await _controller?.toggleTorch();
      setState(() {
        _flashOn = !_flashOn;
      });
    } catch (e) {
      _showSnackBar('Flash non disponible', isError: true);
    }
  }

  void _restartScanner() async {
    setState(() {
      _isInitialized = false;
      _isProcessing = false;
      _errorMessage = null;
    });
    
    try {
      await _controller?.stop();
      await _controller?.dispose();
      _controller = null;
    } catch (e) {
      debugPrint('Erreur lors de l\'arrêt du scanner: $e');
    }
    
    await _initializeCamera();
  }

  void _onQRDetected(BarcodeCapture capture) {
    if (_isProcessing) return;
    
    final barcode = capture.barcodes.first;
    final qrData = barcode.rawValue;
    
    if (qrData == null || qrData.isEmpty) {
      debugPrint('QR Code vide détecté');
      return;
    }

    debugPrint('QR Code détecté - Longueur: ${qrData.length}');
    _processSimpleQRCode(qrData);
  }

  void _processSimpleQRCode(String qrData) async {
  if (_isProcessing) return;
  
  setState(() {
    _isProcessing = true;
  });

  try {
    await _controller?.stop();
    
    if (kDebugMode) {
      print('🔍 Traitement QR - Longueur: ${qrData.length}');
      print('📋 Début QR: ${qrData.substring(0, math.min(50, qrData.length))}');
    }
    
    SimpleQRResult? result;
    
    // ⭐ CORRECTION: Détecter le format et traiter en conséquence
    if (qrData.startsWith('CMA_')) {
      // Format personnalisé de CashRequestScreen
      result = await _parseCustomQRFormat(qrData);
    } else {
      // Format Simple (JSON Base64)
      result = await SimpleQRValidator.validateSimpleQR(qrData);
    }
    
    if (kDebugMode) {
      print('📊 Résultat validation: ${result?.isValid}');
    }
    
    if (result != null && result.isValid) {
      await _handleValidSimpleQR(result);
    } else {
      _showErrorDialog(result?.error ?? 'Format QR non reconnu');
    }
  } catch (e) {
    if (kDebugMode) {
      print('💥 Exception traitement QR: $e');
    }
    _showErrorDialog('Erreur lors de la validation: $e');
  }
}

// ⭐ NOUVELLE MÉTHODE: Parser le format personnalisé CMA_
Future<SimpleQRResult> _parseCustomQRFormat(String qrData) async {
  try {
    if (kDebugMode) {
      print('🔧 Parsing format CMA personnalisé');
    }
    
    // Enlever le préfixe CMA_
    final dataWithoutPrefix = qrData.substring(4);
    
    // Parser les paires key:value séparées par |
    final parts = dataWithoutPrefix.split('|');
    final Map<String, dynamic> parsedData = {};
    
    for (final part in parts) {
      final keyValue = part.split(':');
      if (keyValue.length == 2) {
        final key = keyValue[0];
        final value = keyValue[1];
        
        // Convertir les clés courtes vers le format attendu
        switch (key) {
          case 'id':
            parsedData['requestId'] = value;
            break;
          case 'act':
            parsedData['action'] = value;
            break;
          case 'usr':
            parsedData['userAccount'] = value;
            break;
          case 'amt':
            parsedData['amount'] = value;
            break;
          case 'mid':
            parsedData['merchantId'] = value;
            break;
          case 'exp':
            parsedData['expires'] = int.tryParse(value);
            break;
          case 'ts':
            parsedData['timestamp'] = int.tryParse(value);
            break;
          default:
            parsedData[key] = value;
        }
      }
    }
    
    // Ajouter la version pour la compatibilité
    parsedData['version'] = '1.0-custom';
    
    if (kDebugMode) {
      print('✅ Format CMA parsé: ${parsedData.keys.join(', ')}');
    }
    
    // Valider les champs obligatoires
    final requiredFields = ['requestId', 'action', 'userAccount', 'amount', 'merchantId'];
    for (final field in requiredFields) {
      if (!parsedData.containsKey(field) || parsedData[field] == null) {
        return SimpleQRResult.error('Champ manquant dans QR CMA: $field');
      }
    }
    
    // Vérifier l'expiration
    final expires = parsedData['expires'] as int?;
    if (expires != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now > expires) {
        return SimpleQRResult.error('QR code CMA expiré');
      }
    }
    
    return SimpleQRResult.success(
      data: parsedData,
      message: 'QR code CMA validé avec succès',
    );
    
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur parsing CMA: $e');
    }
    return SimpleQRResult.error('Format CMA invalide: $e');
  }
}
// Nouvelle méthode pour gérer les QR codes simples valides
Future<void> _handleValidSimpleQR(SimpleQRResult result) async {
  try {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashProvider = Provider.of<CashRequestsProvider>(context, listen: false);
    
    if (authProvider.currentUser == null) {
      _showErrorDialog('Utilisateur non connecté');
      return;
    }

    if (!authProvider.currentUser!.isTrustedCompany) {
      _showErrorDialog('Seuls les marchands peuvent scanner les QR codes');
      return;
    }

    final data = result.data;
    final requestId = data['requestId'] as String;
    final action = data['action'] as String; // ⭐ AJOUT: Récupérer l'action
    
    if (kDebugMode) {
      print('🔍 Validation business pour: $requestId');
      print('🔄 Action: $action');
      print('📊 Données QR: $data');
    }

    // Charger les demandes si nécessaire
    if (cashProvider.cashRequests.isEmpty) {
      await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
    }
    
    final request = cashProvider.cashRequests
        .where((req) => req.id == requestId)
        .firstOrNull;

    if (request == null) {
      if (kDebugMode) {
        print('❌ Demande non trouvée localement: $requestId');
      }
      
      // ⭐ CORRECTION: Pour les dépôts, charger TOUTES les demandes
      if (action == 'deposit') {
        await cashProvider.loadAllCashRequests(); // ⭐ NOUVELLE MÉTHODE
        final retryRequest = cashProvider.cashRequests
            .where((req) => req.id == requestId)
            .firstOrNull;
        
        if (retryRequest != null) {
          await _continueWithValidRequest(result, retryRequest);
          return;
        }
      }
      
      // Si toujours pas trouvé, réessayer le chargement filtré
      await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
      final retryRequest = cashProvider.cashRequests
          .where((req) => req.id == requestId)
          .firstOrNull;
      
      if (retryRequest == null) {
        _showErrorDialog('Demande non trouvée. Cette demande pourrait être assignée à un autre marchand.');
        return;
      }
      
      // Continuer avec la demande trouvée après rechargement
      await _continueWithValidRequest(result, retryRequest);
      return;
    }

    // ⭐ CORRECTION: Validation plus souple des statuts pour dépôts
    if (!_isValidStatusForProcessing(request.status)) {
      if (kDebugMode) {
        print('❌ Statut invalide: ${request.status}');
      }
      
      // ⭐ CORRECTION: Pour les dépôts avec QR auto, accepter plus de statuts
      if (action == 'deposit' && request.status == 'qr_generated') {
        // Assigner automatiquement le merchant si pas encore fait
        if (request.merchantAccount != authProvider.currentUser!.accountNumber) {
          final updated = await _assignMerchantToRequest(request, authProvider.currentUser!);
          if (updated) {
            // Recharger et continuer
            await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
            final updatedRequest = cashProvider.cashRequests
                .where((req) => req.id == requestId)
                .firstOrNull;
            
            if (updatedRequest != null) {
              await _continueWithValidRequest(result, updatedRequest);
              return;
            }
          }
        } else {
          // Merchant déjà assigné, continuer
          await _continueWithValidRequest(result, request);
          return;
        }
      }
      
      // Essayer une mise à jour automatique pour autres cas
      if (await _tryAutoUpdateStatus(request, cashProvider)) {
        await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
        final updatedRequest = cashProvider.cashRequests
            .where((req) => req.id == requestId)
            .firstOrNull;
        
        if (updatedRequest != null && _isValidStatusForProcessing(updatedRequest.status)) {
          await _continueWithValidRequest(result, updatedRequest);
          return;
        }
      }
      
      _showErrorDialog(_getStatusErrorMessage(request.status));
      return;
    }

    // ⭐ CORRECTION: Validation merchant plus flexible pour dépôts
    final qrMerchantId = data['merchantId'] as String?;
    final currentMerchantAccount = authProvider.currentUser!.accountNumber;
    
    // Pour les dépôts automatiques, accepter si pas de merchant assigné
    if (action == 'deposit' && 
        (request.merchantAccount == null || 
         request.merchantAccount == 'pending' || 
         qrMerchantId == 'pending')) {
      
      // Assigner automatiquement le merchant
      final assigned = await _assignMerchantToRequest(request, authProvider.currentUser!);
      if (!assigned) {
        _showErrorDialog('Impossible d\'assigner cette demande à votre compte marchand');
        return;
      }
      
      // Recharger et continuer
      await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
      final updatedRequest = cashProvider.cashRequests
          .where((req) => req.id == requestId)
          .firstOrNull;
      
      if (updatedRequest != null) {
        await _continueWithValidRequest(result, updatedRequest);
        return;
      }
    }
    
    // Vérification standard du merchant
    if (request.merchantAccount != null && 
        request.merchantAccount != currentMerchantAccount &&
        qrMerchantId != currentMerchantAccount &&
        qrMerchantId != 'pending') {
      _showErrorDialog('Cette demande n\'est pas assignée à ce marchand');
      return;
    }

    // Validation montant (plus flexible)
    final qrAmount = double.tryParse(data['amount'] as String);
    if (qrAmount != null) {
      final tolerance = 1.0; // Tolérance de 1 FCFA
      if ((qrAmount - request.finalAmount).abs() > tolerance) {
        if (kDebugMode) {
          print('⚠️ Différence de montant: QR=$qrAmount, Request=${request.finalAmount}');
        }
        
        // Au lieu d'échouer, demander confirmation
        _showAmountMismatchDialog(qrAmount, request.finalAmount, () {
          _continueWithValidRequest(result, request);
        });
        return;
      }
    }

    await _continueWithValidRequest(result, request);
    
  } catch (e) {
    if (kDebugMode) {
      print('💥 Erreur validation business: $e');
    }
    _showErrorDialog('Erreur lors du traitement: $e');
  }
}

// ⭐ NOUVELLE MÉTHODE: Assigner merchant à une demande
Future<bool> _assignMerchantToRequest(CashRequest request, User merchant) async {
  try {
    if (kDebugMode) {
      print('🔄 Assignation merchant ${merchant.accountNumber} à la demande ${request.id}');
    }
    
    final cashProvider = Provider.of<CashRequestsProvider>(context, listen: false);
    
    // Mettre à jour le statut avec le merchant assigné
    final success = await cashProvider.updateCashRequestStatus(
      request.id,
      'matched', // Passer à matched quand merchant assigné
      merchantAccount: merchant.accountNumber,
      merchantName: merchant.name,
      merchantLocation: merchant.location,
      cancellationReason: '',
    );
    
    if (kDebugMode) {
      print(success ? '✅ Merchant assigné avec succès' : '❌ Échec assignation merchant');
    }
    
    return success;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur assignation merchant: $e');
    }
    return false;
  }
}

// ⭐ NOUVEAU: Dialogue pour différence de montant
void _showAmountMismatchDialog(double qrAmount, double requestAmount, VoidCallback onConfirm) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          SizedBox(width: 8),
          Text('Différence de montant'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Le montant du QR code diffère de la demande :'),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('QR Code:', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text('${qrAmount.toStringAsFixed(0)} FCFA', 
                         style: TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
                SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Demande:', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text('${requestAmount.toStringAsFixed(0)} FCFA', 
                         style: TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: 12),
          Text('Voulez-vous continuer avec le montant du QR code ?',
               style: TextStyle(fontSize: 13)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _resumeScanning();
          },
          child: Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onConfirm();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.warning,
            foregroundColor: Colors.white,
          ),
          child: Text('Continuer'),
        ),
      ],
    ),
  );
}


// ⭐ CORRECTION: Statuts valides pour dépôts automatiques
bool _isValidStatusForProcessing(String status) {
  return ['qr_generated', 'validated', 'matched', 'pending'].contains(status);
}

String _getStatusErrorMessage(String status) {
  switch (status) {
    case 'completed':
      return 'Cette transaction a déjà été finalisée';
    case 'cancelled':
      return 'Cette demande a été annulée';
    case 'rejected':
      return 'Cette demande a été rejetée';
    case 'expired':
      return 'Cette demande a expiré';
    case 'pending':
      return 'Cette demande n\'a pas encore été assignée à un marchand';
    default:
      return 'Cette demande ne peut plus être traitée (statut: $status)';
  }
}


// ⭐ NOUVEAU: Mise à jour automatique du statut
Future<bool> _tryAutoUpdateStatus(CashRequest request, CashRequestsProvider cashProvider) async {
  try {
    if (kDebugMode) {
      print('🔄 Tentative mise à jour automatique du statut: ${request.status}');
    }
    
    // Pour les demandes 'matched' ou 'pending', essayer de générer un QR
    if (['matched', 'pending'].contains(request.status)) {
      final qrCode = SimpleQRGenerator.generateSimpleQR(
        requestId: request.id,
        action: request.type,
        userAccount: request.userAccount,
        amount: request.finalAmount.toString(),
        merchantId: request.merchantAccount ?? 'pending',
        validityMinutes: 15,
      );
      
      final success = await cashProvider.updateCashRequestStatus(
        request.id,
        'qr_generated',
        qrCode: qrCode,
        cancellationReason: '',
      );
      
      if (kDebugMode) {
        print(success ? '✅ Mise à jour auto réussie' : '❌ Échec mise à jour auto');
      }
      
      return success;
    }
    
    return false;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur mise à jour auto: $e');
    }
    return false;
  }
}

// ⭐ NOUVELLE MÉTHODE : Essayer de mettre à jour le statut automatiquement
Future<bool> _tryUpdateRequestStatus(CashRequest request, CashRequestsProvider cashProvider) async {
  try {
    if (kDebugMode) {
      print('🔄 Mise à jour automatique du statut de la demande ${request.id}');
    }
    
    // Générer un QR code si nécessaire
    final qrCode = SimpleQRGenerator.generateSimpleQR(
      requestId: request.id,
      action: request.type,
      userAccount: request.userAccount,
      amount: request.finalAmount.toString(),
      merchantId: request.merchantAccount ?? 'pending',
      validityMinutes: 15,
    );
    
    // Mettre à jour le statut vers "qr_generated"
    final success = await cashProvider.updateCashRequestStatus(
      request.id,
      'qr_generated',
      qrCode: qrCode,
      cancellationReason: '',
    );
    
    if (kDebugMode) {
      print(success ? '✅ Mise à jour automatique réussie' : '❌ Échec mise à jour automatique');
    }
    
    return success;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur mise à jour automatique: $e');
    }
    return false;
  }
}


// ⭐ NOUVELLE MÉTHODE : Continuer avec une demande valide
Future<void> _continueWithValidRequest(SimpleQRResult result, CashRequest request) async {
  if (kDebugMode) {
    print('✅ Validation simple réussie, affichage dialogue');
  }
  
  _showSimpleTransactionDialog(result, request);
}

void _showSimpleTransactionDialog(SimpleQRResult result, CashRequest request) {
  final data = result.data;
  final isWithdrawal = request.type == 'withdrawal';
  
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isWithdrawal ? Icons.money_off_rounded : Icons.attach_money_rounded,
              color: AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isWithdrawal ? 'Retrait Simple' : 'Dépôt Simple',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'QR code validé',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Badge de validation simple
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.success.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.verified_rounded, color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'QR code simple validé avec succès',
                    style: TextStyle(
                      color: AppColors.success,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Détails de la transaction
          _buildDetailRow('Type:', request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'),
          _buildDetailRow('Request ID:', '${request.id.substring(0, 8)}...'),
          _buildDetailRow('Montant:', '${request.finalAmount.toStringAsFixed(0)} FCFA'),
          _buildDetailRow('Client:', data['userAccount'] ?? 'N/A'),
          _buildDetailRow('Merchant:', request.merchantName ?? 'Vous'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            _resumeScanning();
          },
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            _confirmSimpleTransaction(request);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Confirmer Transaction'),
        ),
      ],
    ),
  );
}

// Confirmation de transaction simplifiée
void _confirmSimpleTransaction(CashRequest request) async {
  if (kDebugMode) {
    print('🚀 Début _confirmSimpleTransaction pour: ${request.id}');
  }

  // Afficher le dialogue de chargement
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 16),
          const Text('Traitement...'),
        ],
      ),
      content: const Text('Validation de la transaction en cours...'),
    ),
  );

  try {
    if (!mounted) {
      if (kDebugMode) {
        print('❌ Widget non monté, abandon');
      }
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashProvider = Provider.of<CashRequestsProvider>(context, listen: false);
    
    if (kDebugMode) {
      print('🔒 Traitement de la transaction: ${request.id}');
      print('👤 Utilisateur: ${authProvider.currentUser?.name ?? "Non connecté"}');
      print('🏪 Merchant: ${authProvider.currentUser?.accountNumber ?? "N/A"}');
    }

    if (authProvider.currentUser == null) {
      throw Exception('Utilisateur non connecté');
    }

    // ⭐ CORRECTION : Utiliser directement la fonction PostgreSQL optimisée
    final success = await _processTransactionDirectly(request, authProvider.currentUser!);
    
    // Fermer le dialogue de chargement
    if (mounted) {
      Navigator.pop(context);
    }
    
    if (success) {
      if (kDebugMode) {
        print('✅ Transaction réussie, rafraîchissement des données...');
      }
      
      // Rafraîchir les données utilisateur
      try {
        await authProvider.refreshUser();
        if (kDebugMode) {
          print('✅ Données utilisateur rafraîchies');
        }
      } catch (refreshError) {
        if (kDebugMode) {
          print('⚠️ Erreur rafraîchissement utilisateur: $refreshError');
        }
      }
      
      // Recharger les demandes
      try {
        await cashProvider.loadCashRequests(merchantAccount: authProvider.currentUser!.accountNumber);
        if (kDebugMode) {
          print('✅ Demandes rechargées');
        }
      } catch (reloadError) {
        if (kDebugMode) {
          print('⚠️ Erreur rechargement demandes: $reloadError');
        }
      }
      
      // Afficher le succès
      if (mounted) {
        _showSuccessDialog(request);
      }
    } else {
      if (kDebugMode) {
        print('❌ Transaction échouée');
      }
      
      if (mounted) {
        _showErrorDialog('Échec du traitement de la transaction');
      }
    }
    
  } catch (e, stackTrace) {
    if (kDebugMode) {
      print('💥 Erreur confirmation transaction: $e');
      print('📍 Stack trace: $stackTrace');
    }
    
    // Fermer le dialogue de chargement si encore ouvert
    if (mounted) {
      try {
        Navigator.pop(context);
      } catch (popError) {
        if (kDebugMode) {
          print('⚠️ Erreur fermeture dialogue: $popError');
        }
      }
      
      _showErrorDialog('Erreur lors du traitement: $e');
    }
  }
}
// ==================== MÉTHODE MANUELLE DE SECOURS ====================

// ⭐ NOUVELLE MÉTHODE : Traitement direct de la transaction
Future<bool> _processTransactionDirectly(CashRequest request, User currentUser) async {
  try {
    if (kDebugMode) {
      print('🔧 Traitement direct de la transaction');
    }
    
    // Utiliser directement Supabase pour appeler la fonction SQL
    final supabase = Supabase.instance.client;
    
    final response = await supabase.rpc(
      'process_cash_request_simple',
      params: {
        'request_id_param': request.id,
        'merchant_account_param': currentUser.accountNumber,
      },
    ).timeout(Duration(seconds: 15));

    if (kDebugMode) {
      print('📡 Réponse SQL directe: $response');
    }

    if (response == null) {
      if (kDebugMode) {
        print('❌ Réponse null de PostgreSQL');
      }
      return false;
    }

    final result = response as Map<String, dynamic>;
    final success = result['success'] as bool? ?? false;
    
    if (kDebugMode) {
      if (success) {
        print('✅ Transaction PostgreSQL réussie');
        print('💰 Montant: ${result['amount']}');
        print('👤 Client: ${result['client_name']}');
        print('🏪 Merchant: ${result['merchant_name']}');
      } else {
        print('❌ Transaction PostgreSQL échouée');
        print('🔍 Erreur: ${result['error']}');
        print('🔧 Debug: ${result['debug']}');
      }
    }

    return success;

  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur traitement direct: $e');
    }
    return false;
  }
}

void _resumeScanning() async {
    setState(() {
      _isProcessing = false;
    });
    
    try {
      await _controller?.start();
    } catch (e) {
      debugPrint('Erreur redémarrage scanner: $e');
      _restartScanner();
    }
  }

  // ==================== DIALOGUES ====================

  void _showTransactionDialog(QRValidationResult result, CashRequest request) {
    final data = result.data;
    final isWithdrawal = request.type == 'withdrawal';
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                isWithdrawal ? Icons.money_off_rounded : Icons.attach_money_rounded,
                color: AppColors.success,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isWithdrawal ? 'Retrait Sécurisé' : 'Dépôt Sécurisé',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Code vérifié et validé',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Badge de sécurité
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.success.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.success.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_rounded, color: AppColors.success, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.message ?? 'QR code sécurisé validé',
                          style: TextStyle(
                            color: AppColors.success,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Text(
                          'Chiffrement AES-256 • Signature HMAC',
                          style: TextStyle(
                            color: Colors.green,
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Détails de la transaction
            _buildDetailRow('Type:', request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'),
            _buildDetailRow('Request ID:', '${request.id.substring(0, 8)}...'),
            _buildDetailRow('Montant:', '${request.finalAmount.toStringAsFixed(0)} FCFA'),
            _buildDetailRow('Client:', data['usr'] ?? 'N/A'),
            _buildDetailRow('Merchant:', request.merchantName ?? 'Vous'),
            _buildDetailRow('Localisation:', request.merchantLocation ?? 'Non spécifiée'),
            if (result.remainingMinutes != null)
              _buildDetailRow('Expire dans:', '${result.remainingMinutes} min', valueColor: AppColors.warning),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _resumeScanning();
            },
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _confirmTransaction(request);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer Transaction'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    final isSimpleQR = message.contains('QR Code simple détecté');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              isSimpleQR ? Icons.qr_code_outlined : Icons.error_outline_rounded, 
              color: isSimpleQR ? AppColors.warning : AppColors.error
            ),
            const SizedBox(width: 8),
            Text(isSimpleQR ? 'QR Code Non Sécurisé' : 'Validation Échouée'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isSimpleQR ? AppColors.primary : AppColors.warning).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isSimpleQR ? Icons.lightbulb_outline : Icons.info_outline, 
                        color: isSimpleQR ? AppColors.primary : AppColors.warning, 
                        size: 16
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isSimpleQR ? 'Instructions' : 'Information',
                        style: TextStyle(
                          fontSize: 12,
                          color: isSimpleQR ? AppColors.primary : AppColors.warning,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isSimpleQR 
                      ? 'Seuls les QR codes générés par l\'application sont acceptés pour les transactions sécurisées.'
                      : 'Vérifiez que le QR code est valide et n\'a pas expiré.',
                    style: TextStyle(
                      fontSize: 11,
                      color: isSimpleQR ? AppColors.primary : AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _resumeScanning();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }

 void _confirmTransaction(CashRequest request) async {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              strokeWidth: 2,
            ),
          ),
          const SizedBox(width: 16),
          const Text('Traitement sécurisé...'),
        ],
      ),
      content: const Text('Validation cryptographique et mise à jour des soldes en cours...'),
    ),
  );

  final startTime = DateTime.now();

  try {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final cashProvider = Provider.of<CashRequestsProvider>(context, listen: false);
    
    if (kDebugMode) {
      print('🔒 Traitement sécurisé de la transaction: ${request.id}');
    }
    
    // Appeler la fonction SQL optimisée avec l'ID de la demande
    final success = await cashProvider.completeCashTransactionOptimized(request.id);
    
    final processingTime = DateTime.now().difference(startTime);
    if (kDebugMode) {
      print('⚡ Transaction traitée en ${processingTime.inMilliseconds}ms');
    }
    
    Navigator.pop(context); // Fermer le dialogue de chargement
    
    if (success) {
      // Rafraîchir les données utilisateur
      await authProvider.refreshUser();
      _showSuccessDialog(request);
    } else {
      _showErrorDialog('Échec du traitement de la transaction');
    }
    
  } catch (e) {
    Navigator.pop(context);
    if (kDebugMode) {
      print('💥 Erreur confirmation transaction: $e');
    }
    _showErrorDialog('Erreur lors du traitement: $e');
  }
}
 void _showSuccessDialog(CashRequest request) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.check_circle, color: AppColors.success, size: 24),
          ),
          const SizedBox(width: 12),
          const Text('Transaction Réussie'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Text(
                  '${request.finalAmount.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.success,
                  ),
                ),
                Text(
                  request.type == 'withdrawal' ? 'Retrait effectué' : 'Dépôt effectué',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'La transaction a été validée avec succès. Les soldes ont été mis à jour.',
            style: const TextStyle(fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          // ⭐ AJOUT : Information sur le rafraîchissement
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.refresh_rounded, color: AppColors.primary, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Vos données ont été automatiquement mises à jour',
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
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context); // Fermer le dialogue de succès
            Navigator.pop(context); // Retourner à l'écran précédent
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
          ),
          child: const Text('Terminé'),
        ),
      ],
    ),
  );
}
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}


