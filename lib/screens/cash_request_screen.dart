import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/screens/transaction_history_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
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
  bool _allowExceedBalance = false;
  bool isDeposit = false;
 bool _canExceedBalance = false;

// Et cette méthode pour la gérer si vous avez une case à cocher
void _toggleExceedBalance(bool? value) {
  setState(() {
    _canExceedBalance = value ?? false;
  });
}

  

 


  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDeposit = widget.requestType == 'deposit';
    final isWithdrawal = widget.requestType == 'withdrawal';
    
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
            Consumer<CashRequestsProvider>(
              builder: (context, provider, child) {
                return AnimatedButton(
                  text: isDeposit ? 'Générer QR Code' : 'Envoyer la demande',
                  onPressed: _amountController.text.isNotEmpty && !_isLoading && !provider.isLoading 
                    ? _processRequest 
                    : null,
                  isLoading: _isLoading || provider.isLoading,
                  backgroundColor: isDeposit ? AppColors.success : AppColors.accent,
                  width: double.infinity,
                );
              },
            ),
          ],
        ),
      ),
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
              ? 'Votre QR code sera généré immédiatement. La transaction sera validée quand le merchant le scannera.'
              : 'Le système trouvera automatiquement le merchant avec les liquidités nécessaires',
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
            ),
            keyboardType: TextInputType.number,
            onChanged: (value) => setState(() {}),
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
            value: _allowExceedBalance,
            onChanged: (value) => setState(() => _allowExceedBalance = value ?? false),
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
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Retirer plus que votre solde actuel (crédit)',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.warning_rounded, color: AppColors.warning, size: 20),
        ],
      ),
    );
  }

  Future<void> _processRequest() async {
   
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
    if (isDeposit) {
      await _processDepositRequestRobust(amount);
    } else {
      await _processWithdrawalRequestRobust(amount);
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

 Future<void> _processDepositRequestRobust(double amount) async {
  try {
    print('💰 === DEMANDE DE DÉPÔT: $amount FCFA ===');
    
    // ÉTAPE 1: Recherche intelligente multi-niveaux
    User? selectedMerchant = await _findMerchantWithFallback(amount, 'deposit');

    // ÉTAPE 2: Vérifications finales
    if (selectedMerchant == null) {
      _showCriticalErrorMessage('deposit', amount);
      return;
    }

    // ÉTAPE 3: Validation finale du marchand
    if (!_validateMerchantForDeposit(selectedMerchant, amount)) {
      print('⚠️ Marchand sélectionné ne peut finalement pas traiter la demande');
      _showErrorSnackBar('Le marchand sélectionné ne peut pas traiter cette demande actuellement');
      return;
    }

    print('🎯 Marchand final pour dépôt: ${selectedMerchant.name}');
    print('   💰 Solde marchand: ${selectedMerchant.balance.toStringAsFixed(0)} FCFA');
    if (selectedMerchant.distanceFromUser != null) {
      print('   📍 Distance: ${selectedMerchant.distanceDescription}');
    }

    // ÉTAPE 4: Créer la demande
    await _createDepositRequest(amount, selectedMerchant);

  } catch (e) {
    print('❌ Erreur critique dépôt: $e');
    _showErrorSnackBar('Erreur lors du traitement de votre demande de dépôt');
    rethrow;
  }
}

Future<void> _processWithdrawalRequestRobust(double amount) async {
  try {
    print('💸 === DEMANDE DE RETRAIT: $amount FCFA ===');

    // ÉTAPE 1: Validation du solde utilisateur
    if (!_canExceedBalance && amount > widget.user.balance) {
      _showErrorSnackBar(
        'Solde insuffisant.\n'
        'Solde actuel: ${widget.user.balance.toStringAsFixed(0)} FCFA\n'
        'Montant demandé: ${amount.toStringAsFixed(0)} FCFA'
      );
      return;
    }

    // ÉTAPE 2: Recherche intelligente multi-niveaux
    User? selectedMerchant = await _findMerchantWithFallback(amount, 'withdrawal');

    // ÉTAPE 3: Vérifications finales
    if (selectedMerchant == null) {
      _showCriticalErrorMessage('withdrawal', amount);
      return;
    }

    // ÉTAPE 4: Validation finale du marchand
    if (!_validateMerchantForWithdrawal(selectedMerchant, amount)) {
      print('⚠️ Marchand sélectionné n\'a plus les liquidités suffisantes');
      _showErrorSnackBar('Le marchand sélectionné n\'a plus suffisamment de liquidités');
      return;
    }

    print('🎯 Marchand final pour retrait: ${selectedMerchant.name}');
    print('   💰 Solde marchand: ${selectedMerchant.balance.toStringAsFixed(0)} FCFA');
    print('   💸 Montant demandé: ${amount.toStringAsFixed(0)} FCFA');

    // ÉTAPE 5: Créer la demande
    await _createWithdrawalRequest(amount, selectedMerchant);

  } catch (e) {
    print('❌ Erreur critique retrait: $e');
    _showErrorSnackBar('Erreur lors du traitement de votre demande de retrait');
    rethrow;
  }
}

// Version minimale de _createWithdrawalRequest
Future<void> _createWithdrawalRequest(double amount, User merchant) async {
  try {
    print('💸 Création demande de retrait: $amount FCFA vers ${merchant.name}');
    
    final requestId = _uuid.v4();
    
    final request = CashRequest(
      id: requestId,
      userAccount: widget.user.accountNumber,
      type: 'withdrawal',
      amount: amount,
      merchantId: merchant.accountNumber,
      merchantName: merchant.name,
      merchantLocation: merchant.location,
      merchantLatitude: merchant.latitude,
      merchantLongitude: merchant.longitude,
      status: 'matched', // Statut initial pour les retraits
      canExceedBalance: _canExceedBalance,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      
      // Métadonnées pour analytics
      metadata: {
        'selection_method': merchant.selectionMethod ?? 'unknown',
        'distance_km': merchant.distanceFromUser,
        'suitability_score': merchant.tempScore,
        'merchant_balance': merchant.balance,
        'user_balance': widget.user.balance,
        'can_exceed_balance': _canExceedBalance,
        'selection_timestamp': DateTime.now().toIso8601String(),
      },
    );

    // Enregistrer la demande
    final success = await context.read<CashRequestsProvider>().addCashRequest(request);
    
    if (success) {
      // Enregistrer analytics
      await _recordMerchantSelectionAnalytics(request, merchant);

      // Message de succès personnalisé
      _showWithdrawalSuccessMessage(merchant, amount);
      
      // Fermer l'écran
      if (mounted) {
        Navigator.pop(context);
      }
    } else {
      _showErrorSnackBar('Erreur lors de la création de la demande de retrait');
    }

  } catch (e) {
    print('❌ Erreur _createWithdrawalRequest: $e');
    _showErrorSnackBar('Erreur lors de la création: ${e.toString()}');
  }
}

// 2. Méthode pour créer une demande de dépôt (mise à jour)
Future<void> _createDepositRequest(double amount, User merchant) async {
  try {
    print('💰 Création demande de dépôt: $amount FCFA vers ${merchant.name}');
    
    final requestId = _uuid.v4();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final qrCode = 'CASH_DEPOSIT:$requestId:${widget.user.accountNumber}:$amount:$timestamp';
    
    final request = CashRequest(
      id: requestId,
      userAccount: widget.user.accountNumber,
      type: 'deposit',
      amount: amount,
      merchantId: merchant.accountNumber,
      merchantName: merchant.name,
      merchantLocation: merchant.location,
      merchantLatitude: merchant.latitude,
      merchantLongitude: merchant.longitude,
      status: 'qr_generated', // QR généré immédiatement pour les dépôts
      qrCode: qrCode,
      canExceedBalance: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      
      // Métadonnées pour analytics
      metadata: {
        'selection_method': merchant.selectionMethod ?? 'unknown',
        'distance_km': merchant.distanceFromUser,
        'suitability_score': merchant.tempScore,
        'merchant_balance': merchant.balance,
        'qr_generation_timestamp': DateTime.now().toIso8601String(),
        'selection_timestamp': DateTime.now().toIso8601String(),
      },
    );

    // Enregistrer la demande
    final success = await context.read<CashRequestsProvider>().addCashRequest(request);
    
    if (success) {
      // Enregistrer analytics
      await _recordMerchantSelectionAnalytics(request, merchant);

      // Naviguer vers l'écran QR Code
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => QRCodeDisplayScreen(
              request: request,
              user: widget.user,
            ),
          ),
        );
      }
    } else {
      _showErrorSnackBar('Erreur lors de la création de la demande de dépôt');
    }

  } catch (e) {
    print('❌ Erreur _createDepositRequest: $e');
    _showErrorSnackBar('Erreur lors de la création: ${e.toString()}');
  }
}


// 4. Message de succès pour les retraits
void _showWithdrawalSuccessMessage(User merchant, double amount) {
  final String message = _getWithdrawalSuccessMessage(merchant);
  final String subtitle = 'Demande de ${amount.toStringAsFixed(0)} FCFA envoyée à ${merchant.name}';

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
                  message,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: 38),
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ),
          if (merchant.distanceFromUser != null) ...[
            SizedBox(height: 2),
            Padding(
              padding: EdgeInsets.only(left: 38),
              child: Text(
                'Distance: ${merchant.distanceDescription}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ),
          ],
        ],
      ),
      backgroundColor: Colors.green.shade600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.all(16),
      elevation: 8,
      duration: Duration(seconds: 6),
    ),
  );
}

String _getWithdrawalSuccessMessage(User merchant) {
  switch (merchant.selectionMethod) {
    case 'GPS':
      if (merchant.distanceFromUser != null && merchant.distanceFromUser! <= 5) {
        return '🎯 Demande envoyée au marchand le plus proche';
      } else {
        return '✅ Demande envoyée au meilleur marchand de votre région';
      }
    case 'location':
      return '📍 Demande envoyée à un marchand de votre zone';
    case 'global':
      return '🌍 Demande envoyée à un marchand fiable du réseau';
    default:
      return '✅ Demande de retrait envoyée';
  }
}

// 5. Messages d'erreur améliorés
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

void _showSuccessSnackBar(String message) {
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
            child: Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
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
      backgroundColor: Colors.green.shade600,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.all(16),
      elevation: 8,
      duration: Duration(seconds: 4),
    ),
  );
}

Future<User?> _findMerchantWithFallback(double amount, String requestType) async {
  print('🔍 === RECHERCHE MARCHAND MULTI-NIVEAUX ===');
  User? merchant;

  // NIVEAU 1: Recherche GPS si coordonnées disponibles
  if (widget.user.latitude != null && widget.user.longitude != null) {
    print('📍 NIVEAU 1: Recherche GPS...');
    merchant = await _searchByGPSCoordinates(amount, requestType);
    if (merchant != null) {
      print('✅ Trouvé via GPS: ${merchant.name}');
      merchant.selectionMethod = 'GPS';
      return merchant;
    }
    print('❌ Aucun résultat GPS');
  } else {
    print('⚠️ Pas de coordonnées GPS disponibles');
  }

  // NIVEAU 2: Recherche par localisation (table location)
  print('🏘️ NIVEAU 2: Recherche par localisation...');
  merchant = await _searchByLocationTable(amount, requestType);
  if (merchant != null) {
    print('✅ Trouvé via localisation: ${merchant.name}');
    merchant.selectionMethod = 'location';
    return merchant;
  }
  print('❌ Aucun résultat par localisation');

  // NIVEAU 3: Recherche globale sans contrainte géographique
  print('🌍 NIVEAU 3: Recherche globale...');
  merchant = await _searchGloballyCapable(amount, requestType);
  if (merchant != null) {
    print('✅ Trouvé globalement: ${merchant.name}');
    merchant.selectionMethod = 'global';
    return merchant;
  }
  print('❌ Aucun marchand capable trouvé dans tout le système');

  return null;
}

// =====================================================
// RECHERCHE PAR COORDONNÉES GPS
// =====================================================

Future<User?> _searchByGPSCoordinates(double amount, String requestType) async {
  try {
    // Essayer d'abord avec un petit rayon
    for (double radius in [5.0, 15.0, 30.0, 50.0]) {
      print('   🔍 Rayon: ${radius}km');
      
      final response = await _databaseService.client.rpc(
        'get_recommended_merchants_for_amount',
        params: {
          'user_latitude': widget.user.latitude,
          'user_longitude': widget.user.longitude,
          'request_amount': amount,
          'max_distance_km': radius,
        },
      );

      if (response.isNotEmpty) {
        final bestResult = response.first;
        final merchantData = bestResult['merchant_data'] as Map<String, dynamic>;
        final distance = (bestResult['distance_km'] as num?)?.toDouble();
        final score = (bestResult['suitability_score'] as num?)?.toDouble();

        final merchant = User.fromJson(merchantData);
        merchant.distanceFromUser = distance;
        merchant.tempScore = score;

        // Validation supplémentaire selon le type
        if (requestType == 'deposit' && _validateMerchantForDeposit(merchant, amount)) {
          return merchant;
        } else if (requestType == 'withdrawal' && _validateMerchantForWithdrawal(merchant, amount)) {
          return merchant;
        }
      }
    }
    return null;
  } catch (e) {
    print('❌ Erreur recherche GPS: $e');
    return null;
  }
}

// =====================================================
// RECHERCHE PAR TABLE LOCATION
// =====================================================

Future<User?> _searchByLocationTable(double amount, String requestType) async {
  try {
    final userLocation = widget.user.location.trim();
    if (userLocation.isEmpty) {
      print('⚠️ Localisation utilisateur vide');
      return null;
    }

    // Générer différentes variantes de recherche
    final searchVariants = _generateLocationSearchVariants(userLocation);
    
    for (final variant in searchVariants) {
      print('   🔍 Recherche: "$variant"');
      
      final merchants = await _searchMerchantsByLocationPattern(variant, amount);
      final filteredMerchants = requestType == 'deposit' 
          ? merchants.where((m) => _validateMerchantForDeposit(m, amount)).toList()
          : merchants.where((m) => _validateMerchantForWithdrawal(m, amount)).toList();

      if (filteredMerchants.isNotEmpty) {
        return _selectBestMerchantByLocation(filteredMerchants, amount, userLocation);
      }
    }

    return null;
  } catch (e) {
    print('❌ Erreur recherche par localisation: $e');
    return null;
  }
}

Future<List<User>> _searchMerchantsByLocationPattern(String pattern, double amount) async {
  try {
    final response = await _databaseService.client
        .from('users')
        .select()
        .eq('is_trusted_company', true)
        .eq('is_active', true)
        .ilike('location', '%$pattern%')
        .gte('balance', amount * 0.1)
        .order('balance', ascending: false)
        .limit(20);

    return response.map((row) => User.fromJson(row)).toList();
  } catch (e) {
    print('❌ Erreur pattern search: $e');
    return [];
  }
}

List<String> _generateLocationSearchVariants(String location) {
  final variants = <String>[];
  final clean = location.toLowerCase().trim();
  
  // Recherche exacte
  variants.add(clean);
  
  // Mots individuels (minimum 3 caractères)
  final words = clean.split(RegExp(r'[\s,.-]+'))
      .where((word) => word.length >= 3)
      .toList();
  variants.addAll(words);
  
  // Combinaisons de mots
  if (words.length > 1) {
    for (int i = 0; i < words.length - 1; i++) {
      variants.add('${words[i]} ${words[i + 1]}');
    }
  }
  
  // Supprimer doublons en gardant l'ordre
  return variants.toSet().toList();
}

User _selectBestMerchantByLocation(List<User> merchants, double amount, String userLocation) {
  if (merchants.length == 1) return merchants.first;

  final userLoc = userLocation.toLowerCase();
  
  for (var merchant in merchants) {
    double score = 0;
    final merchantLoc = merchant.location.toLowerCase();

    // Score de correspondance géographique
    if (merchantLoc == userLoc) {
      score += 50; // Correspondance exacte
    } else if (merchantLoc.contains(userLoc) || userLoc.contains(merchantLoc)) {
      score += 35; // Correspondance partielle
    } else {
      // Mots communs
      final userWords = userLoc.split(RegExp(r'[\s,.-]+'));
      final merchantWords = merchantLoc.split(RegExp(r'[\s,.-]+'));
      int commonWords = 0;
      for (final uw in userWords) {
        for (final mw in merchantWords) {
          if (uw.length >= 3 && mw.length >= 3 && uw == mw) {
            commonWords++;
          }
        }
      }
      score += commonWords * 10;
    }

    // Score de capacité financière
    final balanceRatio = merchant.balance / amount;
    if (balanceRatio >= 10) score += 30;
    else if (balanceRatio >= 5) score += 25;
    else if (balanceRatio >= 2) score += 20;
    else score += 10;

    // Score d'activité
    if (merchant.lastLoginAt != null) {
      final hoursSince = DateTime.now().difference(merchant.lastLoginAt!).inHours;
      if (hoursSince <= 6) score += 20;
      else if (hoursSince <= 24) score += 15;
      else if (hoursSince <= 72) score += 10;
      else score += 5;
    }

    merchant.tempScore = score;
  }

  merchants.sort((a, b) => (b.tempScore ?? 0).compareTo(a.tempScore ?? 0));
  return merchants.first;
}

// =====================================================
// RECHERCHE GLOBALE SANS CONTRAINTE
// =====================================================

Future<User?> _searchGloballyCapable(double amount, String requestType) async {
  try {
    final minBalance = requestType == 'deposit' ? amount * 0.2 : amount * 1.1;
    
    print('   💰 Solde minimum requis: ${minBalance.toStringAsFixed(0)} FCFA');
    
    final response = await _databaseService.client
        .from('users')
        .select()
        .eq('is_trusted_company', true)
        .eq('is_active', true)
        .gte('balance', minBalance)
        .order('balance', ascending: false)
        .limit(100); // Top 100 des plus riches

    final allMerchants = response.map((row) => User.fromJson(row)).toList();
    print('   📊 ${allMerchants.length} marchands trouvés avec solde suffisant');

    // Filtration finale selon le type
    final capableMerchants = requestType == 'deposit'
        ? allMerchants.where((m) => _validateMerchantForDeposit(m, amount)).toList()
        : allMerchants.where((m) => _validateMerchantForWithdrawal(m, amount)).toList();

    if (capableMerchants.isEmpty) return null;

    print('   ✅ ${capableMerchants.length} marchands capables après filtration');

    // Sélection du meilleur (plus riche et plus actif)
    return _selectBestMerchantGlobal(capableMerchants, amount);

  } catch (e) {
    print('❌ Erreur recherche globale: $e');
    return null;
  }
}

User _selectBestMerchantGlobal(List<User> merchants, double amount) {
  if (merchants.length == 1) return merchants.first;

  for (var merchant in merchants) {
    double score = 0;

    // Score de richesse (principal critère)
    final balanceRatio = merchant.balance / amount;
    if (balanceRatio >= 50) score += 60;
    else if (balanceRatio >= 20) score += 50;
    else if (balanceRatio >= 10) score += 40;
    else if (balanceRatio >= 5) score += 30;
    else score += 20;

    // Score d'activité récente
    if (merchant.lastLoginAt != null) {
      final hoursSince = DateTime.now().difference(merchant.lastLoginAt!).inHours;
      if (hoursSince <= 1) score += 25;
      else if (hoursSince <= 6) score += 20;
      else if (hoursSince <= 24) score += 15;
      else if (hoursSince <= 72) score += 10;
      else score += 5;
    }

    // Bonus pour les très gros marchands (stabilité)
    if (merchant.balance > 500000) score += 15;
    if (merchant.balance > 1000000) score += 10;

    merchant.tempScore = score;
  }

  merchants.sort((a, b) => (b.tempScore ?? 0).compareTo(a.tempScore ?? 0));
  return merchants.first;
}

// =====================================================
// VALIDATIONS FINALES
// =====================================================

bool _validateMerchantForDeposit(User merchant, double amount) {
  if (!merchant.isTrustedCompany || !merchant.isActive) return false;
  return merchant.balance >= amount * 0.15; // 15% minimum pour sécurité
}

bool _validateMerchantForWithdrawal(User merchant, double amount) {
  if (!merchant.isTrustedCompany || !merchant.isActive) return false;
  return merchant.balance >= amount * 1.05; // 105% minimum pour sécurité
}

// =====================================================
// GESTION DES ERREURS CRITIQUES
// =====================================================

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
                // Vous pouvez ajouter ici une logique pour contacter le support
              },
              child: Text('Contacter le support'),
            ),
        ],
      );
    },
  );
}


/// Enregistre des analytics sur la sélection de marchand
Future<void> _recordMerchantSelectionAnalytics(CashRequest request, User merchant) async {
  try {
    // Vous pouvez enregistrer ces données pour améliorer l'algorithme
    final analytics = {
      'request_id': request.id,
      'user_account': request.userAccount,
      'merchant_account': merchant.accountNumber,
      'selection_method': request.metadata?['selection_method'],
      'amount': request.amount,
      'distance_km': merchant.distanceFromUser,
      'suitability_score': merchant.tempScore,
      'user_location': widget.user.location,
      'user_latitude': widget.user.latitude,
      'user_longitude': widget.user.longitude,
      'merchant_location': merchant.location,
      'merchant_balance_at_selection': merchant.balance,
      'selection_timestamp': DateTime.now().toIso8601String(),
    };

    // Vous pouvez envoyer ces données à une table d'analytics
    await _databaseService.client.from('merchant_selection_analytics').insert(analytics);
    print('📊 Analytics de sélection enregistrées');

  } catch (e) {
    print('⚠️ Erreur analytics (non critique): $e');
    // Ne pas faire échouer l'opération principale pour ça
  }
}

/// Message de statut avancé pour informer l'utilisateur
void _showAdvancedStatusMessage(User merchant, double amount) {
  final String message;
  
  if (merchant.distanceFromUser != null && merchant.distanceFromUser! <= 2) {
    message = '🎯 Marchand optimal trouvé à proximité';
  } else if (merchant.distanceFromUser != null && merchant.distanceFromUser! <= 10) {
    message = '✅ Bon marchand trouvé dans votre zone';
  } else if (merchant.distanceFromUser != null && merchant.distanceFromUser! <= 25) {
    message = '📍 Marchand assigné dans la région';
  } else {
    message = '🌍 Marchand national assigné à votre demande';
  }

  final subtitle = merchant.distanceFromUser != null 
      ? '${merchant.name} • ${merchant.distanceDescription}'
      : merchant.name;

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
                  message,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Padding(
            padding: EdgeInsets.only(left: 38),
            child: Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.9),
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

  Future<void> _processWithdrawalRequest(double amount) async {
    try {
      // Système de matching pour les retraits
      final selectedMerchant = await _databaseService.findBestMerchantForWithdrawal(widget.user.location, amount);

      if (selectedMerchant == null) {
        _showErrorSnackBar('Aucun merchant disponible dans votre zone');
        return;
      }

      final request = CashRequest(
        id: _uuid.v4(),
        userAccount: widget.user.accountNumber,
        type: 'withdrawal',
        amount: amount,
        merchantId: selectedMerchant.accountNumber,
        merchantName: selectedMerchant.name,
        merchantLocation: selectedMerchant.location,
        merchantLatitude: selectedMerchant.latitude,
        merchantLongitude: selectedMerchant.longitude,
        status: 'matched',
        canExceedBalance: _allowExceedBalance,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(), metadata: {},
      );

      final success = await context.read<CashRequestsProvider>().addCashRequest(request);
      
      if (success) {
        // Afficher les informations du merchant trouvé
        _showMatchedMerchant(selectedMerchant, amount, request.id);
      } else {
        _showErrorSnackBar('Erreur lors de la création de la demande');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur: ${e.toString()}');
    }
  }

  void _showMatchedMerchant(User merchant, double amount, String requestId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 400,
            maxHeight: 600,
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: EdgeInsets.all(AppTheme.spacingXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icône de succès
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: AppColors.success.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 64,
                      color: AppColors.success,
                    ),
                  ),
                  
                  SizedBox(height: AppTheme.spacingLg),
                  
                  Text(
                    'Merchant trouvé !',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  
                  SizedBox(height: AppTheme.spacingMd),
                  
                  // Informations du merchant
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppTheme.spacingLg),
                    margin: EdgeInsets.symmetric(vertical: AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      border: Border.all(
                        color: AppColors.primary.withOpacity(0.1),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          merchant.name,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        SizedBox(height: AppTheme.spacingXs),
                        
                        Text(
                          merchant.location,
                          style: TextStyle(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        SizedBox(height: AppTheme.spacingMd),
                        
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppTheme.spacingMd,
                            vertical: AppTheme.spacingXs,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                          ),
                          child: Text(
                            'Montant: ${amount.toStringAsFixed(0)} FCFA',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: AppTheme.spacingLg),
                  
                  // Message d'information
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      'Votre demande a été envoyée au merchant. Vous recevrez un QR code une fois la transaction validée.',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  
                  SizedBox(height: AppTheme.spacingXl),
                  
                  // Boutons d'action
                  Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: AnimatedButton(
                          text: 'Voir Historique',
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => TransactionHistoryScreen(user: widget.user),
                              ),
                            );
                          },
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                      
                      SizedBox(height: AppTheme.spacingMd),
                      
                      SizedBox(
                        width: double.infinity,
                        child: AnimatedButton(
                          text: 'Fermer',
                          onPressed: () {
                            Navigator.pop(context);
                            Navigator.pop(context);
                          },
                          backgroundColor: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

}