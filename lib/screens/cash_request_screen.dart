import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/utils/simple_qr.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../providers/app_providers.dart';
import '../screens/qr_code_display_screen.dart';
import '../services/database_service.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class CashRequestScreen extends StatefulWidget {
  final User user;
  final String requestType; // 'deposit' or 'withdrawal'

  const CashRequestScreen({
    super.key,
    required this.user,
    required this.requestType,
  });

  @override
  _CashRequestScreenState createState() => _CashRequestScreenState();
}

class _CashRequestScreenState extends State<CashRequestScreen> {
  final _amountController = TextEditingController();
  final DatabaseService _databaseService = DatabaseService();
  final Uuid _uuid = const Uuid();
  bool _isLoading = false;
  bool _canExceedBalance = false;
  
  // ⭐ AJOUT: Variable pour suivre l'état des providers
  bool _providersAvailable = true;

  @override
  void initState() {
    super.initState();
    // ⭐ AJOUT: Vérifier la disponibilité des providers au démarrage
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkProvidersAvailability();
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  // ⭐ NOUVELLE MÉTHODE: Vérification des providers
  void _checkProvidersAvailability() {
    try {
      context.read<CashRequestsProvider>();
      context.read<AuthProvider>();
      setState(() {
        _providersAvailable = true;
      });
    } catch (e) {
      print('⚠️ Providers non disponibles dans CashRequestScreen: $e');
      setState(() {
        _providersAvailable = false;
      });
      _showProviderErrorDialog();
    }
  }

  // ⭐ NOUVELLE MÉTHODE: Dialog d'erreur pour providers manquants
  void _showProviderErrorDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.orange),
            SizedBox(width: 8),
            Text('Service indisponible'),
          ],
        ),
        content: Text(
          'Les services de l\'application sont en cours d\'initialisation. '
          'Veuillez fermer cet écran et réessayer dans quelques instants.'
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop(); // Fermer dialog
              Navigator.of(context).pop(); // Fermer screen
            },
            child: Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDeposit = widget.requestType == 'deposit';
    final isWithdrawal = widget.requestType == 'withdrawal';
    
    // ⭐ AJOUT: Afficher un écran de chargement si les providers ne sont pas disponibles
    if (!_providersAvailable) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('Service indisponible'),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Initialisation des services...',
                style: TextStyle(fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                'Veuillez patienter quelques instants',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Retour'),
              ),
            ],
          ),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isDeposit ? 'Demande de Dépôt' : 'Demande de Retrait'),
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(AppTheme.spacingXs),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: AppTheme.shadowSm,
            ),
            child: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            _buildHeaderCard(isDeposit),
            SizedBox(height: AppTheme.spacingXl),
            _buildBalanceCard(),
            SizedBox(height: AppTheme.spacingLg),
            _buildAmountSection(),
            if (isWithdrawal) ...[
              SizedBox(height: AppTheme.spacingLg),
              _buildExceedBalanceOption(),
            ],
            SizedBox(height: AppTheme.spacingXl),
            // ⭐ CORRECTION: Consumer sécurisé
            _buildActionButton(isDeposit),
          ],
        ),
      ),
    );
  }

  // ⭐ NOUVEAU WIDGET: Bouton d'action sécurisé
  Widget _buildActionButton(bool isDeposit) {
    return Builder(
      builder: (context) {
        try {
          return Consumer<CashRequestsProvider>(
            builder: (context, provider, child) {
              return AnimatedButton(
                text: isDeposit ? 'Générer QR Code' : 'Envoyer la demande',
                onPressed: _amountController.text.isNotEmpty && 
                          !_isLoading && 
                          !provider.isLoading &&
                          _providersAvailable
                  ? _processRequest 
                  : null,
                isLoading: _isLoading || provider.isLoading,
                backgroundColor: isDeposit ? AppColors.success : AppColors.accent,
                width: double.infinity,
              );
            },
          );
        } catch (e) {
          print('❌ Erreur Consumer CashRequestsProvider: $e');
          return AnimatedButton(
            text: 'Service indisponible',
            onPressed: null,
            backgroundColor: Colors.grey,
            width: double.infinity,
          );
        }
      },
    );
  }

  Widget _buildHeaderCard(bool isDeposit) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppTheme.spacingXl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDeposit 
            ? [AppColors.success, AppColors.success.withOpacity(0.8)]
            : [AppColors.accent, AppColors.accent.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.shadowXl,
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(
              isDeposit ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded,
              size: 48,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            isDeposit ? 'Dépôt de Cash' : 'Retrait de Cash',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            isDeposit 
              ? 'Votre QR code sera généré immédiatement. La transaction sera validée quand le marchand le scannera.'
              : 'Le système trouvera automatiquement le marchand avec les liquidités nécessaires',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
    // ⭐ CORRECTION: Consumer sécurisé pour AuthProvider
    return Builder(
      builder: (context) {
        try {
          return Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              final currentUser = authProvider.currentUser ?? widget.user;
              
              return GlassCard(
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingSm),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 24),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Votre solde actuel',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            '${currentUser.balance.toStringAsFixed(0)} FCFA',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: currentUser.balance < 0 ? AppColors.error : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (currentUser.balance < 0)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                        decoration: BoxDecoration(
                          color: AppColors.error.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Text(
                          'Débiteur',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        } catch (e) {
          print('❌ Erreur Consumer AuthProvider: $e');
          // ⭐ FALLBACK: Utiliser les données du widget.user si AuthProvider indisponible
          return GlassCard(
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingSm),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(Icons.account_balance_wallet_rounded, color: AppColors.primary, size: 24),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Votre solde actuel',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${widget.user.balance.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: widget.user.balance < 0 ? AppColors.error : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.orange[100],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Icon(Icons.refresh, color: Colors.orange, size: 12),
                ),
              ],
            ),
          );
        }
      },
    );
  }

  Widget _buildAmountSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Montant',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Montant (FCFA)',
              prefixIcon: Icon(Icons.money_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
              // ⭐ AJOUT: Indication si les services ne sont pas disponibles
              suffixIcon: !_providersAvailable 
                ? Icon(Icons.warning, color: Colors.orange, size: 20)
                : null,
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) => setState(() {}),
            // ⭐ AJOUT: Désactiver si providers indisponibles
            enabled: _providersAvailable,
          ),
          if (!_providersAvailable)
            Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Services en cours d\'initialisation...',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.orange[600],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExceedBalanceOption() {
    return GlassCard(
      backgroundColor: AppColors.warning.withOpacity(0.05),
      child: Row(
        children: [
          Checkbox(
            value: _canExceedBalance,
            onChanged: _providersAvailable 
              ? (value) => setState(() => _canExceedBalance = value ?? false)
              : null, // ⭐ AJOUT: Désactiver si providers indisponibles
            activeColor: AppColors.warning,
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Autoriser le dépassement de solde',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: _providersAvailable ? AppColors.textPrimary : Colors.grey,
                  ),
                ),
                Text(
                  'Retirer plus que votre solde actuel (crédit)',
                  style: TextStyle(
                    fontSize: 12,
                    color: _providersAvailable ? AppColors.textSecondary : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.warning_rounded, 
            color: _providersAvailable ? AppColors.warning : Colors.grey, 
            size: 20
          ),
        ],
      ),
    );
  }

  Future<void> _processRequest() async {
    // ⭐ AJOUT: Vérification finale des providers
    if (!_providersAvailable) {
      _showErrorSnackBar('Services indisponibles. Veuillez réessayer plus tard.');
      return;
    }

    if (_amountController.text.isEmpty) {
      _showErrorSnackBar('Veuillez saisir un montant');
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      _showErrorSnackBar('Montant invalide');
      return;
    }

    // Validation du montant maximum
    if (amount > 1000000) {
      _showErrorSnackBar('Montant trop élevé. Maximum: 1,000,000 FCFA');
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (widget.requestType == 'deposit') {
        await _processDepositRequestOptimized(amount);
      } else {
        await _processWithdrawalRequestOptimized(amount);
      }
    } catch (e) {
      print('❌ Erreur _processRequest: $e');
      _showErrorSnackBar('Erreur: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// ⭐ NOUVELLE LOGIQUE DÉPÔT: QR généré immédiatement
  Future<void> _processDepositRequestOptimized(double amount) async {
    try {
      print('💰 === DEMANDE DE DÉPÔT OPTIMISÉE: $amount FCFA ===');
      
      // ÉTAPE 1: Recherche intelligente d'un marchand
      User? selectedMerchant = await _findBestMerchantForDeposit(amount);

      if (selectedMerchant == null) {
        _showCriticalErrorMessage('deposit', amount);
        return;
      }

      print('🎯 Marchand sélectionné pour dépôt: ${selectedMerchant.name}');

      // ÉTAPE 2: Créer la demande avec QR généré immédiatement
      await _createDepositRequestWithQR(amount, selectedMerchant);

    } catch (e) {
      print('❌ Erreur critique dépôt: $e');
      _showErrorSnackBar('Erreur lors du traitement de votre demande de dépôt');
      rethrow;
    }
  }

  /// ⭐ NOUVELLE LOGIQUE RETRAIT: Assignation puis QR par marchand
  Future<void> _processWithdrawalRequestOptimized(double amount) async {
    try {
      print('💸 === DEMANDE DE RETRAIT OPTIMISÉE: $amount FCFA ===');

      // ÉTAPE 1: Validation du solde utilisateur
      if (!_canExceedBalance && amount > widget.user.balance) {
        _showErrorSnackBar(
          'Solde insuffisant.\n'
          'Solde actuel: ${widget.user.balance.toStringAsFixed(0)} FCFA\n'
          'Montant demandé: ${amount.toStringAsFixed(0)} FCFA'
        );
        return;
      }

      // ÉTAPE 2: Recherche intelligente d'un marchand
      User? selectedMerchant = await _findBestMerchantForWithdrawal(amount);

      if (selectedMerchant == null) {
        _showCriticalErrorMessage('withdrawal', amount);
        return;
      }

      print('🎯 Marchand sélectionné pour retrait: ${selectedMerchant.name}');

      // ÉTAPE 3: Créer la demande en statut 'matched'
      await _createWithdrawalRequestMatched(amount, selectedMerchant);

    } catch (e) {
      print('❌ Erreur critique retrait: $e');
      _showErrorSnackBar('Erreur lors du traitement de votre demande de retrait');
      rethrow;
    }
  }

  /// ⭐ RECHERCHE MARCHAND POUR DÉPÔT
  Future<User?> _findBestMerchantForDeposit(double amount) async {
    try {
      return await _databaseService.findBestMerchantForRequest(
        widget.user.location,
        amount,
        'deposit',
      );
    } catch (e) {
      print('❌ Erreur recherche marchand dépôt: $e');
      return null;
    }
  }

  /// ⭐ RECHERCHE MARCHAND POUR RETRAIT
  Future<User?> _findBestMerchantForWithdrawal(double amount) async {
    try {
      return await _databaseService.findBestMerchantForRequest(
        widget.user.location,
        amount,
        'withdrawal',
      );
    } catch (e) {
      print('❌ Erreur recherche marchand retrait: $e');
      return null;
    }
  }

  /// ⭐ CRÉATION DEMANDE DÉPÔT AVEC QR IMMÉDIAT
 Future<void> _createDepositRequestWithQR(double amount, User merchant) async {
  try {
    debugPrint('💰 Création demande de dépôt avec QR: $amount FCFA vers ${merchant.name}');
    
    final requestId = _uuid.v4();
    
    // ⭐ CORRECTION: Utiliser SimpleQRGenerator au lieu de SecureQRCodeGenerator
    final qrCode = SimpleQRGenerator.generateSimpleQR(
      requestId: requestId,
      action: 'deposit',
      userAccount: widget.user.accountNumber,
      amount: amount.toStringAsFixed(0),
      merchantId: merchant.accountNumber,
      validityMinutes: 30,
    );

    // ⭐ CORRECTION: Calculer la date d'expiration
    final expirationTime = DateTime.now().add(Duration(minutes: 30));

    // Créer la demande avec status 'qr_generated'
    final request = CashRequest(
      id: requestId,
      userAccount: widget.user.accountNumber,
      type: 'deposit',
      amount: amount,
      merchantAccount: merchant.accountNumber,
      merchantName: merchant.name,
      merchantLocation: merchant.location,
      merchantLatitude: merchant.latitude,
      merchantLongitude: merchant.longitude,
      status: 'qr_generated',
      qrCode: qrCode, // ⭐ QR au format Simple
      qrGeneratedAt: DateTime.now(),
      qrExpiresAt: expirationTime, // ⭐ AJOUT: Date d'expiration
      canBeCancelled: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // Enregistrer et naviguer
    bool success = false;
    try {
      success = await context.read<CashRequestsProvider>().addCashRequest(request);
    } catch (e) {
      print('❌ Erreur provider CashRequestsProvider: $e');
      _showErrorSnackBar('Service temporairement indisponible');
      return;
    }
    
    if (success) {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QRDisplayScreen(
              request: request,
              user: widget.user,
            ),
          ),
        );
      }
    } else {
      _showErrorSnackBar('Erreur lors de la création de la demande');
    }

  } catch (e) {
    debugPrint('❌ Erreur _createDepositRequestWithQR: $e');
    _showErrorSnackBar('Erreur lors de la création: ${e.toString()}');
  }
}

  /// ⭐ CRÉATION DEMANDE RETRAIT EN STATUT 'MATCHED'
  Future<void> _createWithdrawalRequestMatched(double amount, User merchant) async {
    try {
      debugPrint('💸 Création demande de retrait matched: $amount FCFA vers ${merchant.name}');
      
      final requestId = _uuid.v4();
      
      final request = CashRequest(
        id: requestId,
        userAccount: widget.user.accountNumber,
        type: 'withdrawal',
        amount: amount,
        merchantAccount: merchant.accountNumber,
        merchantName: merchant.name,
        merchantLocation: merchant.location,
        merchantLatitude: merchant.latitude,
        merchantLongitude: merchant.longitude,
        status: 'matched', // ⭐ En attente de génération QR par marchand
        canExceedBalance: _canExceedBalance,
        canBeCancelled: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Enregistrer la demande - ⭐ CORRECTION: Gestion d'erreur provider
      bool success = false;
      try {
        success = await context.read<CashRequestsProvider>().addCashRequest(request);
      } catch (e) {
        print('❌ Erreur provider CashRequestsProvider: $e');
        _showErrorSnackBar('Service temporairement indisponible');
        return;
      }
      
      if (success) {
        // Message de succès
        _showWithdrawalMatchedMessage(merchant, amount);
        
        // Fermer l'écran
        if (mounted) {
          Navigator.pop(context);
        }
      } else {
        _showErrorSnackBar('Erreur lors de la création de la demande de retrait');
      }

    } catch (e) {
      debugPrint('❌ Erreur _createWithdrawalRequestMatched: $e');
      _showErrorSnackBar('Erreur lors de la création: ${e.toString()}');
    }
  }

  /// ⭐ MESSAGE DE SUCCÈS RETRAIT
  void _showWithdrawalMatchedMessage(User merchant, double amount) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(Icons.check_circle, color: Colors.white, size: 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Demande de retrait envoyée !',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4),
            Padding(
              padding: EdgeInsets.only(left: 38),
              child: Text(
                'Montant: ${amount.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withOpacity(0.9),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.only(left: 38),
              child: Text(
                'Marchand: ${merchant.name}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.all(16),
        elevation: 8,
        duration: Duration(seconds: 5),
      ),
    );
  }

  /// ⭐ MESSAGES D'ERREUR
  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.error_outline, color: Colors.white, size: 20),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                message, 
                style: TextStyle(fontWeight: FontWeight.w500)
              )
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.all(16),
        elevation: 8,
        duration: Duration(seconds: 4),
      ),
    );
  }

  /// ⭐ GESTION DES ERREURS CRITIQUES
  void _showCriticalErrorMessage(String requestType, double amount) {
    final String action = requestType == 'deposit' ? 'dépôt' : 'retrait';
    final String specificMessage = requestType == 'deposit'
        ? 'Aucun marchand ne peut actuellement accepter votre dépôt de ${amount.toStringAsFixed(0)} FCFA.'
        : 'Aucun marchand n\'a suffisamment de liquidités pour votre retrait de ${amount.toStringAsFixed(0)} FCFA.';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Text('Service temporairement indisponible'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(specificMessage),
              SizedBox(height: 16),
              Text(
                'Solutions possibles:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              if (requestType == 'deposit') ...[
                Text('• Réduire le montant du dépôt'),
                Text('• Réessayer dans quelques minutes'),
              ] else ...[
                Text('• Réduire le montant du retrait'),
                Text('• Réessayer plus tard'),
                Text('• Contacter le support'),
              ],
              Text('• Vérifier votre connexion internet'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Fermer'),
            ),
            if (requestType == 'withdrawal')
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  // Logic pour contacter le support
                },
                child: Text('Contacter le support'),
              ),
          ],
        );
      },
    );
  }
}
