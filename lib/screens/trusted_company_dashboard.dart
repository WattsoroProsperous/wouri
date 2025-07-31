import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/providers/transaction_providers.dart';
import 'package:cash_management_app/screens/client_management_screen.dart';
import 'package:cash_management_app/screens/qr_code_scanner_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_providers.dart';
import '../screens/merchant_validation_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/transaction_history_screen.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class TrustedCompanyDashboard extends StatefulWidget {
  final User user;
  const TrustedCompanyDashboard({super.key, required this.user});
  
  @override
  State<TrustedCompanyDashboard> createState() => _TrustedCompanyDashboardState();
}

class _TrustedCompanyDashboardState extends State<TrustedCompanyDashboard>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
   DateTime _lastBalanceUpdate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(
      begin: 0.95,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Démarrer l'écoute des demandes en temps réel
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _initializeData() {
  // Charger les données initiales et démarrer l'écoute en temps réel
  final cashProvider = context.read<CashRequestsProvider>();
  final transactionsProvider = context.read<TransactionsProvider>();
  final merchantStatsProvider = context.read<MerchantStatsProvider>();
  final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
  final bankTransferProvider = context.read<BankTransferProvider>();
  final authProvider = context.read<AuthProvider>(); // ⭐ AJOUT

  // ⭐ CORRECTION: Rafraîchir le profil utilisateur au démarrage
authProvider.refreshUser().then((_) {
      if (mounted) {
        setState(() {
          _lastBalanceUpdate = DateTime.now();
        });
      }
    });

  cashProvider.loadCashRequests(merchantAccount: widget.user.accountNumber);
  cashProvider.startWatching(merchantAccount: widget.user.accountNumber, merchantId: '');

  transactionsProvider.loadTransactions(widget.user.accountNumber);
  transactionsProvider.startWatching(widget.user.accountNumber);

  thirdPartyProvider.loadThirdPartyPaymentRequests(merchantAccount: widget.user.accountNumber);
  bankTransferProvider.loadBankTransferRequests(merchantAccount: widget.user.accountNumber);

  merchantStatsProvider.loadStats(widget.user.accountNumber);
  merchantStatsProvider.startAutoRefresh(widget.user.accountNumber);
  
  


  // Charger les statistiques
  merchantStatsProvider.loadStats(widget.user.accountNumber);
  merchantStatsProvider.startAutoRefresh(widget.user.accountNumber);
  cashProvider.loadCashRequests(merchantAccount: widget.user.accountNumber);
    cashProvider.startWatching(merchantAccount: widget.user.accountNumber, merchantId: '');
  transactionsProvider.loadTransactions(widget.user.accountNumber);
    transactionsProvider.startWatching(widget.user.accountNumber);

  // ⭐ AJOUT: Écouter les changements de transactions pour rafraîchir le solde
  _setupTransactionListeners();
}

// ⭐ NOUVELLE MÉTHODE: Configuration des listeners
void _setupTransactionListeners() {
    final cashProvider = context.read<CashRequestsProvider>();
    final authProvider = context.read<AuthProvider>();
    
    cashProvider.addListener(() {
      final completedRequests = cashProvider.cashRequests
          .where((req) => req.status == 'completed' && 
                         req.merchantAccount == widget.user.accountNumber)
          .toList();
      
      if (completedRequests.isNotEmpty) {
        // ⭐ CORRECTION: Rafraîchir et tracker
        authProvider.refreshUser().then((_) {
          if (mounted) {
            setState(() {
              _lastBalanceUpdate = DateTime.now();
            });
          }
        });
      }
    });
  }

// Méthode pour afficher les détails d'une demande
void _showRequestDetails(dynamic request) {
  String title;
  Widget content;
  
  if (request is CashRequest) {
    title = '${request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} Cash';
    content = _buildCashRequestDetails(request);
  } else if (request is ThirdPartyPaymentRequest) {
    title = 'Paiement Tiers';
    content = _buildThirdPartyRequestDetails(request);
  } else if (request is BankTransferRequest) {
    title = 'Virement Bancaire';
    content = _buildBankTransferRequestDetails(request);
  } else {
    return;
  }

  showDialog(
    context: context,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
      child: Container(
        padding: EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacingMd),
            content,
            SizedBox(height: AppTheme.spacingLg),
            AnimatedButton(
              text: 'Fermer',
              onPressed: () => Navigator.pop(context),
              backgroundColor: AppColors.primary,
              width: double.infinity,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildCashRequestDetails(CashRequest request) {
  return Container(
    padding: EdgeInsets.all(AppTheme.spacingMd),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
    ),
    child: Column(
      children: [
        _buildDetailRow('Type:', request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'),
        _buildDetailRow('Montant:', '${request.amount.toStringAsFixed(0)} FCFA'),
        if (request.adjustedAmount != null)
          _buildDetailRow('Montant ajusté:', '${request.adjustedAmount!.toStringAsFixed(0)} FCFA'),
        _buildDetailRow('Client:', request.userAccount),
        _buildDetailRow('Statut:', _getCashRequestStatusText(request.status)),
        _buildDetailRow('Créé le:', _formatDateTime(request.createdAt)),
        if (request.qrGeneratedAt != null)
          _buildDetailRow('QR généré:', _formatDateTime(request.qrGeneratedAt!)),
        if (request.qrExpiresAt != null)
          _buildDetailRow('QR expire:', _formatDateTime(request.qrExpiresAt!)),
        if (request.merchantNotes?.isNotEmpty == true)
          _buildDetailRow('Notes:', request.merchantNotes!),
      ],
    ),
  );
}
String _getCashRequestStatusText(String status) {
  switch (status) {
    case 'completed':
      return 'Terminé';
    case 'validated':
      return 'Validé';
    case 'qr_generated':
      return 'QR généré';
    case 'matched':
      return 'Assigné';
    case 'pending':
      return 'En attente';
    case 'rejected':
      return 'Rejeté';
    case 'cancelled':
      return 'Annulé';
    case 'expired':
      return 'Expiré';
    default:
      return status;
  }
}

Widget _buildThirdPartyRequestDetails(ThirdPartyPaymentRequest request) {
  return Container(
    padding: EdgeInsets.all(AppTheme.spacingMd),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
    ),
    child: Column(
      children: [
        _buildDetailRow('Bénéficiaire:', request.beneficiaryName),
        _buildDetailRow('Montant:', '${request.amount.toStringAsFixed(0)} FCFA'),
        _buildDetailRow('Description:', request.description),
        if (request.reference != null)
          _buildDetailRow('Référence:', request.reference!),
        _buildDetailRow('Client:', request.userAccount),
        _buildDetailRow('Statut:', _getThirdPartyStatusText(request.status)),
        _buildDetailRow('Créé le:', _formatDateTime(request.createdAt)),
        if (request.processingDeadline != null)
          _buildDetailRow('Échéance:', _formatDateTime(request.processingDeadline!)),
        if (request.merchantNotes?.isNotEmpty == true)
          _buildDetailRow('Notes merchant:', request.merchantNotes!),
      ],
    ),
  );
}

Widget _buildBankTransferRequestDetails(BankTransferRequest request) {
  return Container(
    padding: EdgeInsets.all(AppTheme.spacingMd),
    decoration: BoxDecoration(
      color: AppColors.surfaceVariant,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
    ),
    child: Column(
      children: [
        _buildDetailRow('Banque:', request.bankName),
        _buildDetailRow('Compte:', '****${request.bankAccountNumber.substring(request.bankAccountNumber.length - 4)}'),
        _buildDetailRow('Bénéficiaire:', request.accountHolderName),
        _buildDetailRow('Montant:', '${request.amount.toStringAsFixed(0)} FCFA'),
        _buildDetailRow('Frais:', '${request.fees.toStringAsFixed(0)} FCFA'),
        _buildDetailRow('Total:', '${request.totalAmount.toStringAsFixed(0)} FCFA'),
        _buildDetailRow('Client:', request.userAccount),
        _buildDetailRow('Statut:', _getBankTransferStatusText(request.status)),
        _buildDetailRow('Créé le:', _formatDateTime(request.createdAt)),
        if (request.processingDeadline != null)
          _buildDetailRow('Échéance:', _formatDateTime(request.processingDeadline!)),
        if (request.bankReference != null)
          _buildDetailRow('Référence bancaire:', request.bankReference!),
        if (request.merchantNotes?.isNotEmpty == true)
          _buildDetailRow('Notes merchant:', request.merchantNotes!),
      ],
    ),
  );
}

// Méthodes de statut pour les nouvelles demandes
String _getThirdPartyStatusText(String status) {
  switch (status) {
    case 'pending':
      return 'En attente';
    case 'assigned':
      return 'Assigné';
    case 'processing':
      return 'En traitement';
    case 'completed':
      return 'Terminé';
    case 'rejected':
      return 'Rejeté';
    case 'cancelled':
      return 'Annulé';
    default:
      return status;
  }
}

String _getBankTransferStatusText(String status) {
  switch (status) {
    case 'pending':
      return 'En attente';
    case 'assigned':
      return 'Assigné';
    case 'processing':
      return 'En traitement';
    case 'completed':
      return 'Terminé';
    case 'rejected':
      return 'Rejeté';
    case 'cancelled':
      return 'Annulé';
    default:
      return status;
  }
}

void _showInfoSnackBar(String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(Icons.info_outline, color: Colors.white, size: 20),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: AppColors.info,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
      margin: EdgeInsets.all(AppTheme.spacingMd),
      duration: Duration(seconds: 3),
    ),
  );
}

// ⭐ NOUVELLE MÉTHODE: Gérer les transactions complétées
  void _onTransactionCompleted(CashRequest request) async {
    final authProvider = context.read<AuthProvider>();
    
    // Rafraîchir le solde utilisateur
    await authProvider.refreshUser();
    
    // ⭐ CORRECTION: Mettre à jour le timestamp
    if (mounted) {
      setState(() {
        _lastBalanceUpdate = DateTime.now();
      });
    }
    
    // Afficher notification avec impact sur cash float
    final isDeposit = request.type == 'deposit';
    final impact = isDeposit ? '+' : '-';
    final action = isDeposit ? 'Dépôt traité' : 'Retrait traité';
    
    _showSuccessSnackBar(
      '$action! Cash Float: $impact${request.finalAmount.toStringAsFixed(0)} FCFA'
    );
  }

// ==================== CORRECTION 4: Listener sur AuthProvider ====================

@override
void didChangeDependencies() {
  super.didChangeDependencies();
  
  // ⭐ AJOUT: Écouter les changements du AuthProvider
  final authProvider = context.watch<AuthProvider>();
  
  // Si le solde a changé, mettre à jour l'affichage
  if (authProvider.currentUser != null && 
      authProvider.currentUser!.balance != widget.user.balance) {
    
    // Le solde a changé, l'interface se mettra à jour automatiquement
    // grâce au Consumer2<MerchantStatsProvider, AuthProvider>
    
    if (kDebugMode) {
      print('💰 Cash Float mis à jour: ${authProvider.currentUser!.balance} FCFA');
    }
  }
}

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isTablet),
      drawer: _buildResponsiveDrawer(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            _buildWelcomeHeader(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildScannerSection(context, isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildPendingRequestsCard(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildAllPendingRequestsCard(isTablet), // Nouvelle section pour tous les types
            SizedBox(height: AppTheme.spacingXl),
            _buildStatsSection(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildQuickActions(isTablet),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isTablet) {
  return PreferredSize(
    preferredSize: Size.fromHeight(kToolbarHeight),
    child: Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: Builder(
            builder: (context) => IconButton(
              icon: Container(
                padding: EdgeInsets.all(AppTheme.spacingXs),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  boxShadow: AppTheme.shadowSm,
                ),
                child: Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 20),
              ),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShaderMask(
                shaderCallback: (bounds) => LinearGradient(
                  colors: [AppColors.primary, AppColors.amber],
                ).createShader(bounds),
                child: Text(
                  'Merchant Dashboard',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: isTablet ? 20 : 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            // ⭐ AJOUT: Bouton refresh rapide
            Container(
              margin: EdgeInsets.only(right: AppTheme.spacingXs),
              child: IconButton(
                icon: Container(
                  padding: EdgeInsets.all(AppTheme.spacingXs),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary.withOpacity(0.1), AppColors.success.withOpacity(0.1)],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: authProvider.isLoading 
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                        ),
                      )
                    : Icon(Icons.refresh_rounded, color: AppColors.primary, size: 16),
                ),
                onPressed: authProvider.isLoading ? null : () => _refreshCashFloat(),
                tooltip: 'Actualiser le cash float',
              ),
            ),
            
            // Notifications (existant)
            Consumer3<CashRequestsProvider, ThirdPartyPaymentProvider, BankTransferProvider>(
              builder: (context, cashProvider, thirdPartyProvider, bankTransferProvider, child) {
                final pendingCash = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber).length;
                final pendingThirdParty = thirdPartyProvider.paymentRequests
                    .where((req) => req.merchantAccount == widget.user.accountNumber && 
                                   ['pending', 'assigned'].contains(req.status)).length;
                final pendingBankTransfer = bankTransferProvider.transferRequests
                    .where((req) => req.merchantAccount == widget.user.accountNumber && 
                                   ['pending', 'assigned'].contains(req.status)).length;
                
                final totalPending = pendingCash + pendingThirdParty + pendingBankTransfer;
                
                return Container(
                  margin: EdgeInsets.only(right: AppTheme.spacingMd),
                  child: Stack(
                    children: [
                      IconButton(
                        icon: Container(
                          padding: EdgeInsets.all(AppTheme.spacingXs),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppColors.amber.withOpacity(0.1), AppColors.accent.withOpacity(0.1)],
                            ),
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: Icon(Icons.notifications_rounded, color: AppColors.amber, size: 20),
                        ),
                        onPressed: () => _showAllPendingRequests(),
                      ),
                      if (totalPending > 0)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            padding: EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.error,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            constraints: BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '$totalPending',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    ),
  );
}



  Widget _buildWelcomeHeader(bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bonjour, ${widget.user.name.split(' ').first} 👋',
          style: TextStyle(
            fontSize: isTablet ? 28 : 24,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: AppTheme.spacing2xs),
        Text(
          'Gérez votre activité merchant',
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildScannerSection(BuildContext context, bool isTablet) {
    return Consumer3<CashRequestsProvider, ThirdPartyPaymentProvider, BankTransferProvider>(
      builder: (context, cashProvider, thirdPartyProvider, bankTransferProvider, child) {
        final pendingCash = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber).length;
        final pendingThirdParty = thirdPartyProvider.paymentRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status)).length;
        final pendingBankTransfer = bankTransferProvider.transferRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status)).length;
        
        final totalPending = pendingCash + pendingThirdParty + pendingBankTransfer;
        
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: totalPending > 0 ? _pulseAnimation.value : 1.0,
              child: GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => QRScannerScreen()),
                ),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(isTablet ? AppTheme.spacing3xl : AppTheme.spacingXl),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.amber, AppColors.amber.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.amber.withOpacity(0.3),
                        blurRadius: 30,
                        offset: Offset(0, 15),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: isTablet ? 100 : 80,
                        height: isTablet ? 100 : 80,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radius2xl),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withOpacity(0.3),
                              blurRadius: 20,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          size: isTablet ? 50 : 40,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: AppTheme.spacingLg),
                      Text(
                        'Scanner QR Code Client',
                        style: TextStyle(
                          fontSize: isTablet ? 24 : 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: AppTheme.spacingXs),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingMd,
                          vertical: AppTheme.spacingXs,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                        ),
                        child: Text(
                          totalPending > 0 ? '$totalPending demande(s) en attente' : 'Touchez pour scanner',
                          style: TextStyle(
                            fontSize: isTablet ? 16 : 14,
                            color: Colors.white.withOpacity(0.9),
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPendingRequestsCard(bool isTablet) {
    return Consumer<CashRequestsProvider>(
      builder: (context, cashProvider, child) {
        final pendingRequests = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber);
        
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.warning.withOpacity(0.2), AppColors.warning.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.money_rounded, color: AppColors.warning, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Demandes Cash en attente',
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (pendingRequests.isNotEmpty)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      ),
                      child: Text(
                        '${pendingRequests.length}',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
              if (cashProvider.isLoading)
                Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  ),
                )
              else if (pendingRequests.isEmpty)
                Center(
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.success),
                      SizedBox(height: AppTheme.spacingSm),
                      Text(
                        'Aucune demande cash en attente',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    ...pendingRequests.take(3).map((request) => 
                      Container(
                        margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
                        child: _buildPendingRequestTile(request, isTablet),
                      ),
                    ),
                    if (pendingRequests.length > 3) ...[
                      SizedBox(height: AppTheme.spacingSm),
                      Text(
                        '+${pendingRequests.length - 3} autres demandes',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    SizedBox(height: AppTheme.spacingMd),
                    AnimatedButton(
                      text: 'Voir toutes les demandes cash (${pendingRequests.length})',
                      icon: Icons.visibility_rounded,
                      onPressed: () => _showPendingRequests(),
                      backgroundColor: AppColors.warning,
                      width: double.infinity,
                    ),
                  ],
                ),
              
              if (cashProvider.errorMessage != null) ...[
                SizedBox(height: AppTheme.spacingSm),
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingSm),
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
                          cashProvider.errorMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: AppColors.error, size: 16),
                        onPressed: () => cashProvider.clearError(),
                        padding: EdgeInsets.zero,
                        constraints: BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // Nouvelle section pour tous les types de demandes
  Widget _buildAllPendingRequestsCard(bool isTablet) {
    return Consumer2<ThirdPartyPaymentProvider, BankTransferProvider>(
      builder: (context, thirdPartyProvider, bankTransferProvider, child) {
        final pendingThirdParty = thirdPartyProvider.paymentRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        final pendingBankTransfer = bankTransferProvider.transferRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        final totalOtherPending = pendingThirdParty.length + pendingBankTransfer.length;
        
        if (totalOtherPending == 0) {
          return SizedBox.shrink();
        }
        
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.info.withOpacity(0.2), AppColors.info.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.pending_actions_rounded, color: AppColors.info, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Autres Demandes en attente',
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                    decoration: BoxDecoration(
                      color: AppColors.info,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                    child: Text(
                      '$totalOtherPending',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
              // Résumé par type
              Row(
                children: [
                  if (pendingThirdParty.isNotEmpty)
                    Expanded(
                      child: _buildPendingTypeCard(
                        'Paiements Tiers',
                        pendingThirdParty.length,
                        Icons.payment_rounded,
                        AppColors.amber,
                      ),
                    ),
                  if (pendingThirdParty.isNotEmpty && pendingBankTransfer.isNotEmpty)
                    SizedBox(width: AppTheme.spacingMd),
                  if (pendingBankTransfer.isNotEmpty)
                    Expanded(
                      child: _buildPendingTypeCard(
                        'Virements Bancaires',
                        pendingBankTransfer.length,
                        Icons.account_balance_rounded,
                        AppColors.sky,
                      ),
                    ),
                ],
              ),
              
              SizedBox(height: AppTheme.spacingMd),
              
              AnimatedButton(
                text: 'Gérer toutes les demandes ($totalOtherPending)',
                icon: Icons.settings_rounded,
                onPressed: () => _showAllPendingRequests(),
                backgroundColor: AppColors.info,
                width: double.infinity,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPendingTypeCard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestTile(CashRequest request, bool isTablet) {
    final isWithdrawal = request.type == 'withdrawal';
    return GestureDetector(
      onTap: () {
        if (isWithdrawal) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MerchantValidationScreen(
                request: request,
                merchant: widget.user,
              ),
            ),
          );
        } else {
          _showDepositValidationDialog(request);
        }
      },
      child: Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isWithdrawal ? AppColors.accent.withOpacity(0.3) : AppColors.success.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                color: (isWithdrawal ? AppColors.accent : AppColors.success).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Icon(
                isWithdrawal ? Icons.remove_circle_outline : Icons.add_circle_outline,
                color: isWithdrawal ? AppColors.accent : AppColors.success,
                size: 20,
              ),
            ),
            SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.amount.toStringAsFixed(0)} FCFA',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Il y a ${_getTimeAgo(request.createdAt)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(bool isTablet) {
    return Consumer2<MerchantStatsProvider, AuthProvider>(
      builder: (context, statsProvider, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        final currentBalance = currentUser.balance;
        
        return GlassCard(
          child: Column(
            children: [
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
                    child: Icon(Icons.analytics_rounded, color: AppColors.primary, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Cash Float Géré',
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (authProvider.isLoading || statsProvider.isLoading)
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    )
                  else
                    GestureDetector(
                      onTap: () => _refreshCashFloat(),
                      child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.refresh_rounded,
                          color: AppColors.primary,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: AppTheme.spacingLg),
              
              // Solde principal temps réel
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppTheme.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      currentBalance >= 0 ? AppColors.primary : AppColors.error,
                      currentBalance >= 0 ? AppColors.primaryDark : AppColors.error.withOpacity(0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: [
                    BoxShadow(
                      color: (currentBalance >= 0 ? AppColors.primary : AppColors.error).withOpacity(0.3),
                      blurRadius: 15,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Cash Float Total',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: isTablet ? 16 : 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(width: 8),
                        _buildBalanceChangeIndicator(currentBalance, isTablet),
                      ],
                    ),
                    SizedBox(height: AppTheme.spacingXs),
                    Text(
                      '${currentBalance.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTablet ? 32 : 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    if (currentBalance < 0) ...[
                      SizedBox(height: AppTheme.spacingXs),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingSm,
                          vertical: AppTheme.spacingXs,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Text(
                          'Solde négatif - Attention!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(height: AppTheme.spacingXs),
                    // ⭐ CORRECTION: Utiliser _lastBalanceUpdate au lieu de authProvider.lastUpdated
                    Text(
                      'Mis à jour: ${_formatTimeAgo(_lastBalanceUpdate)}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
              // Détail des mouvements cash
              _buildCashFlowDetails(isTablet, currentBalance),
              
              SizedBox(height: AppTheme.spacingLg),
              
              // Statistiques détaillées
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      'Demandes en cours',
                      statsProvider.pendingRequests.toString(),
                      AppColors.warning,
                      Icons.pending_actions_rounded,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: _buildStatItem(
                      'Traitées aujourd\'hui',
                      statsProvider.totalProcessed.toString(),
                      AppColors.success,
                      Icons.check_circle_outline_rounded,
                    ),
                  ),
                ],
              ),
              
              if (statsProvider.errorMessage != null) ...[
                SizedBox(height: AppTheme.spacingSm),
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingSm),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: AppColors.error, size: 16),
                      SizedBox(width: AppTheme.spacingSm),
                      Expanded(
                        child: Text(
                          'Erreur lors du chargement des statistiques',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.error,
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
      },
    );
  }

// ⭐ NOUVELLE MÉTHODE: Indicateur de variation de solde
Widget _buildBalanceChangeIndicator(double currentBalance, bool isTablet) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withOpacity(0.2),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          currentBalance >= 0 ? Icons.trending_up : Icons.trending_down,
          color: Colors.white,
          size: 12,
        ),
        SizedBox(width: 2),
        Text(
          'Live',
          style: TextStyle(
            color: Colors.white,
            fontSize: 8,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

// ⭐ NOUVELLE MÉTHODE: Détails des flux cash
Widget _buildCashFlowDetails(bool isTablet, double currentBalance) {
  return Consumer<TransactionsProvider>(
    builder: (context, transactionsProvider, child) {
      // Calculer les flux de cash récents (dernières 24h)
      final now = DateTime.now();
      final yesterday = now.subtract(Duration(days: 1));
      
      final recentTransactions = transactionsProvider.transactions
          .where((tx) => tx.createdAt.isAfter(yesterday))
          .toList();
      
      double depositsToday = 0;
      double withdrawalsToday = 0;
      
      for (final tx in recentTransactions) {
        if (tx.transactionType == 'cash_deposit' && tx.toAccount == widget.user.accountNumber) {
          depositsToday += tx.amount;
        } else if (tx.transactionType == 'cash_withdrawal' && tx.fromAccount == widget.user.accountNumber) {
          withdrawalsToday += tx.amount;
        }
      }
      
      return Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Column(
          children: [
            Text(
              'Mouvement Cash (24h)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacingMd),
            Row(
              children: [
                Expanded(
                  child: _buildCashFlowItem(
                    'Dépôts reçus',
                    depositsToday,
                    AppColors.success,
                    Icons.add_circle_outline,
                    isTablet,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: _buildCashFlowItem(
                    'Retraits payés',
                    withdrawalsToday,
                    AppColors.accent,
                    Icons.remove_circle_outline,
                    isTablet,
                  ),
                ),
              ],
            ),
            SizedBox(height: AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: (depositsToday - withdrawalsToday >= 0 ? AppColors.success : AppColors.warning).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Flux net 24h:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    '${(depositsToday - withdrawalsToday).toStringAsFixed(0)} FCFA',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: depositsToday - withdrawalsToday >= 0 ? AppColors.success : AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ⭐ NOUVELLE MÉTHODE: Item de flux cash
Widget _buildCashFlowItem(String label, double amount, Color color, IconData icon, bool isTablet) {
  return Container(
    padding: EdgeInsets.all(AppTheme.spacingMd),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      border: Border.all(color: color.withOpacity(0.3)),
    ),
    child: Column(
      children: [
        Icon(icon, color: color, size: isTablet ? 20 : 18),
        SizedBox(height: AppTheme.spacingXs),
        Text(
          amount.toStringAsFixed(0),
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: isTablet ? 10 : 9,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    ),
  );
}

// ⭐ CORRECTION: _refreshCashFloat avec tracking
  void _refreshCashFloat() async {
    final authProvider = context.read<AuthProvider>();
    final transactionsProvider = context.read<TransactionsProvider>();
    final merchantStatsProvider = context.read<MerchantStatsProvider>();
    
    try {
      // Rafraîchir toutes les données
      await Future.wait([
        authProvider.refreshUser(),
        transactionsProvider.loadTransactions(widget.user.accountNumber),
        merchantStatsProvider.loadStats(widget.user.accountNumber),
      ]);
      
      // ⭐ CORRECTION: Mettre à jour le timestamp
      if (mounted) {
        setState(() {
          _lastBalanceUpdate = DateTime.now();
        });
      }
      
      _showSuccessSnackBar('Cash Float mis à jour');
    } catch (e) {
      _showErrorSnackBar('Erreur lors de la mise à jour');
    }
  }

// ⭐ NOUVELLE MÉTHODE: Format temps écoulé
String _formatTimeAgo(DateTime dateTime) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);
  
  if (difference.inMinutes < 1) {
    return 'À l\'instant';
  } else if (difference.inMinutes < 60) {
    return 'Il y a ${difference.inMinutes} min';
  } else if (difference.inHours < 24) {
    return 'Il y a ${difference.inHours}h';
  } else {
    return 'Il y a ${difference.inDays}j';
  }
}

  Widget _buildStatItem(String label, String value, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          SizedBox(height: AppTheme.spacing2xs),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isTablet) {
    final actions = [
      {
        'title': 'Clients',
        'subtitle': 'Gérer les clients',
        'icon': Icons.people_rounded,
        'color': AppColors.lavender,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ClientsManagementScreen(merchant: widget.user),
          ),
        ),
      },
      {
        'title': 'Historique',
        'subtitle': 'Voir les transactions',
        'icon': Icons.history_rounded,
        'color': AppColors.emerald,
        'onTap': () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TransactionHistoryScreen(user: widget.user),
          ),
        ),
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Actions rapides',
          style: TextStyle(
            fontSize: isTablet ? 20 : 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        SizedBox(height: AppTheme.spacingMd),
        Row(
          children: actions.map((action) => 
            Expanded(
              child: Container(
                margin: EdgeInsets.only(right: actions.last == action ? 0 : AppTheme.spacingMd),
                child: _buildActionCard(action, isTablet),
              ),
            ),
          ).toList(),
        ),
      ],
    );
  }

  Widget _buildActionCard(Map<String, dynamic> action, bool isTablet) {
    return GlassCard(
      onTap: action['onTap'],
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  action['color'].withOpacity(0.2),
                  action['color'].withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(
              action['icon'],
              color: action['color'],
              size: isTablet ? 28 : 24,
            ),
          ),
          SizedBox(height: AppTheme.spacingSm),
          Text(
            action['title'],
            style: TextStyle(
              fontSize: isTablet ? 16 : 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacing2xs),
          Text(
            action['subtitle'],
            style: TextStyle(
              fontSize: isTablet ? 12 : 11,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveDrawer(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    final isVerySmallScreen = size.height < 600;
    
    return Drawer(
      width: size.width * 0.85,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.amber],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header avec informations merchant
              Container(
                padding: EdgeInsets.all(isVerySmallScreen ? AppTheme.spacingSm : AppTheme.spacingLg),
                child: Column(
                  children: [
                    Container(
                      width: isVerySmallScreen ? 50 : isSmallScreen ? 60 : 70,
                      height: isVerySmallScreen ? 50 : isSmallScreen ? 60 : 70,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        boxShadow: AppTheme.shadowMd,
                      ),
                      child: Icon(
                        Icons.business_rounded,
                        size: isVerySmallScreen ? 25 : isSmallScreen ? 30 : 35,
                        color: AppColors.primary,
                      ),
                    ),
                    SizedBox(height: isVerySmallScreen ? AppTheme.spacing2xs : AppTheme.spacingSm),
                    Text(
                      widget.user.name,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isVerySmallScreen ? 14 : isSmallScreen ? 16 : 18,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isVerySmallScreen) SizedBox(height: AppTheme.spacing2xs),
                    if (!isVerySmallScreen)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingXs,
                          vertical: AppTheme.spacing2xs,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Text(
                          'Merchant Certifié',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 10 : 12,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
              
              // Menu items
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppTheme.radius2xl),
                      topRight: Radius.circular(AppTheme.radius2xl),
                    ),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        SizedBox(height: isVerySmallScreen ? AppTheme.spacingXs : AppTheme.spacingMd),
                        _buildDrawerItem(
                          Icons.qr_code_scanner_rounded,
                          'Scanner QR',
                          () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(builder: (context) => QRScannerScreen()));
                          },
                          AppColors.accent,
                          isSmallScreen,
                        ),
                        _buildDrawerItem(
                          Icons.pending_actions_rounded,
                          'Demandes en attente',
                          () {
                            Navigator.pop(context);
                            _showAllPendingRequests();
                          },
                          AppColors.warning,
                          isSmallScreen,
                        ),
                        _buildDrawerItem(
                          Icons.people_rounded,
                          'Clients',
                          () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) => ClientsManagementScreen(merchant: widget.user)
                            ));
                          },
                          AppColors.lavender,
                          isSmallScreen,
                        ),
                        _buildDrawerItem(
                          Icons.history_rounded,
                          'Historique',
                          () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) => TransactionHistoryScreen(user: widget.user)
                            ));
                          },
                          AppColors.emerald,
                          isSmallScreen,
                        ),
                        _buildDrawerItem(
                          Icons.person_rounded,
                          'Profil',
                          () {
                            Navigator.pop(context);
                            Navigator.push(context, MaterialPageRoute(
                              builder: (context) => ProfileScreen(user: widget.user)
                            ));
                          },
                          AppColors.sky,
                          isSmallScreen,
                        ),
                        SizedBox(height: isVerySmallScreen ? AppTheme.spacingSm : AppTheme.spacingLg),
                        Consumer<AuthProvider>(
                          builder: (context, authProvider, child) {
                            return _buildDrawerItem(
                              Icons.logout_rounded,
                              'Se déconnecter',
                              authProvider.isLoading ? null : () async {
                                await authProvider.signOut();
                                if (context.mounted) {
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                    '/login',
                                    (route) => false,
                                  );
                                }
                              },
                              AppColors.textSecondary,
                              isSmallScreen,
                            );
                          },
                        ),
                        SizedBox(height: isVerySmallScreen ? AppTheme.spacingXs : AppTheme.spacingMd),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback? onTap, Color color, [bool isSmallScreen = false]) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMd,
        vertical: isSmallScreen ? 1.0 : AppTheme.spacing2xs,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: isSmallScreen ? 2.0 : AppTheme.spacingXs,
        ),
        leading: Container(
          padding: EdgeInsets.all(isSmallScreen ? 6.0 : AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            icon,
            color: color,
            size: isSmallScreen ? 16 : 20,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: isSmallScreen ? 12 : 14,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        minVerticalPadding: isSmallScreen ? 2.0 : AppTheme.spacingXs,
        visualDensity: isSmallScreen ? VisualDensity.compact : VisualDensity.standard,
      ),
    );
  }

  void _showPendingRequests() {
    final cashProvider = context.read<CashRequestsProvider>();
    final pendingRequests = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber);
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.95,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: EdgeInsets.all(AppTheme.spacingLg),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.money_rounded, color: AppColors.warning),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Demandes Cash en attente (${pendingRequests.length})',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: AppColors.textSecondary),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              if (pendingRequests.isEmpty)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox_rounded, size: 64, color: AppColors.textSecondary),
                        SizedBox(height: AppTheme.spacingMd),
                        Text(
                          'Aucune demande cash en attente',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Les nouvelles demandes apparaîtront ici',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: pendingRequests.length,
                    separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
                    itemBuilder: (context, index) {
                      final request = pendingRequests[index];
                      return _buildExpandedCashRequestTile(request);
                    },
                  ),
                ),
              SizedBox(height: AppTheme.spacingMd),
              AnimatedButton(
                text: 'Fermer',
                onPressed: () => Navigator.pop(context),
                backgroundColor: AppColors.primary,
                width: double.infinity,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Nouvelle méthode pour afficher TOUTES les demandes (cash + autres)
  void _showAllPendingRequests() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.95,
          height: MediaQuery.of(context).size.height * 0.8,
          padding: EdgeInsets.all(AppTheme.spacingLg),
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.pending_actions_rounded, color: AppColors.primary),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        'Toutes les Demandes en Attente',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.close_rounded, color: AppColors.textSecondary),
                    ),
                  ],
                ),
                SizedBox(height: AppTheme.spacingMd),
                TabBar(
                  tabs: [
                    Tab(text: 'Cash'),
                    Tab(text: 'Paiements Tiers'),
                    Tab(text: 'Virements'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildCashRequestsTab(),
                      _buildThirdPartyRequestsTab(),
                      _buildBankTransferRequestsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCashRequestsTab() {
    return Consumer<CashRequestsProvider>(
      builder: (context, provider, child) {
        final requests = provider.getPendingRequestsForMerchant(widget.user.accountNumber);
        
        if (requests.isEmpty) {
          return Center(
            child: Text('Aucune demande cash en attente'),
          );
        }
        
        return ListView.separated(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          itemCount: requests.length,
          separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
          itemBuilder: (context, index) => _buildExpandedCashRequestTile(requests[index]),
        );
      },
    );
  }

  Widget _buildThirdPartyRequestsTab() {
    return Consumer<ThirdPartyPaymentProvider>(
      builder: (context, provider, child) {
        final requests = provider.paymentRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        if (requests.isEmpty) {
          return Center(
            child: Text('Aucune demande de paiement tiers en attente'),
          );
        }
        
        return ListView.separated(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          itemCount: requests.length,
          separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
          itemBuilder: (context, index) => _buildThirdPartyRequestTile(requests[index]),
        );
      },
    );
  }

  Widget _buildBankTransferRequestsTab() {
    return Consumer<BankTransferProvider>(
      builder: (context, provider, child) {
        final requests = provider.transferRequests
            .where((req) => req.merchantAccount == widget.user.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        if (requests.isEmpty) {
          return Center(
            child: Text('Aucune demande de virement en attente'),
          );
        }
        
        return ListView.separated(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          itemCount: requests.length,
          separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
          itemBuilder: (context, index) => _buildBankTransferRequestTile(requests[index]),
        );
      },
    );
  }

  Widget _buildThirdPartyRequestTile(ThirdPartyPaymentRequest request) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.amber.withOpacity(0.3), width: 2),
        boxShadow: AppTheme.shadowMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  color: AppColors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.payment_rounded, color: AppColors.amber, size: 24),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paiement à ${request.beneficiaryName}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Montant: ${request.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Description: ${request.description}',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          if (request.reference != null)
            Text(
              'Référence: ${request.reference}',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontFamily: 'monospace',
              ),
            ),
          SizedBox(height: AppTheme.spacingLg),
          Row(
            children: [
              Expanded(
                child: AnimatedButton(
                  text: 'Traiter',
                  onPressed: () => _processThirdPartyRequest(request, 'processing'),
                  backgroundColor: AppColors.success,
                  height: 48,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: AnimatedButton(
                  text: 'Rejeter',
                  onPressed: () => _processThirdPartyRequest(request, 'rejected'),
                  backgroundColor: AppColors.error,
                  height: 48,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankTransferRequestTile(BankTransferRequest request) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppColors.sky.withOpacity(0.3), width: 2),
        boxShadow: AppTheme.shadowMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  color: AppColors.sky.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.account_balance_rounded, color: AppColors.sky, size: 24),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Virement vers ${request.bankName}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Montant: ${request.totalAmount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.sky,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Compte: ****${request.bankAccountNumber.substring(request.bankAccountNumber.length - 4)}',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontFamily: 'monospace',
            ),
          ),
          Text(
            'Bénéficiaire: ${request.accountHolderName}',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: AppTheme.spacingLg),
          Row(
            children: [
              Expanded(
                child: AnimatedButton(
                  text: 'Traiter',
                  onPressed: () => _processBankTransferRequest(request, 'processing'),
                  backgroundColor: AppColors.success,
                  height: 48,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: AnimatedButton(
                  text: 'Rejeter',
                  onPressed: () => _processBankTransferRequest(request, 'rejected'),
                  backgroundColor: AppColors.error,
                  height: 48,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpandedCashRequestTile(CashRequest request) {
    final isWithdrawal = request.type == 'withdrawal';
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(
          color: isWithdrawal ? AppColors.accent.withOpacity(0.3) : AppColors.success.withOpacity(0.3),
          width: 2,
        ),
        boxShadow: AppTheme.shadowMd,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  color: (isWithdrawal ? AppColors.accent : AppColors.success).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(
                  isWithdrawal ? Icons.remove_circle_outline : Icons.add_circle_outline,
                  color: isWithdrawal ? AppColors.accent : AppColors.success,
                  size: 24,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Client: ${request.userAccount}',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  'EN ATTENTE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warning,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingLg),
          
          // Informations détaillées
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Column(
              children: [
                _buildDetailRow('Demande créée:', _formatDateTime(request.createdAt)),
                if (request.canExceedBalance)
                  _buildDetailRow('Dépassement:', 'Autorisé', 
                    valueColor: AppColors.warning, 
                    valueIcon: Icons.warning_rounded
                  ),
              ],
            ),
          ),

          SizedBox(height: AppTheme.spacingLg),
          
          // Boutons d'action
          if (isWithdrawal) ...[
            AnimatedButton(
              text: '🔐 Traiter la Demande',
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MerchantValidationScreen(
                      request: request,
                      merchant: widget.user,
                    ),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              width: double.infinity,
              height: 48,
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: 'Valider',
                    onPressed: () => _validateDepositRequest(request),
                    backgroundColor: AppColors.success,
                    height: 48,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: AnimatedButton(
                    text: 'Refuser',
                    onPressed: () => _rejectDepositRequest(request),
                    backgroundColor: AppColors.error,
                    height: 48,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor, IconData? valueIcon}) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (valueIcon != null) ...[
                Icon(valueIcon, color: valueColor ?? AppColors.textPrimary, size: 16),
                SizedBox(width: AppTheme.spacing2xs),
              ],
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  color: valueColor ?? AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showDepositValidationDialog(CashRequest request) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(Icons.add_circle_outline, size: 48, color: AppColors.success),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Valider le Dépôt',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Montant: ${request.amount.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Confirmez-vous la réception du cash physique de ce client ?',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingXl),
              Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      text: 'Annuler',
                      onPressed: () => Navigator.pop(context),
                      backgroundColor: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: AnimatedButton(
                      text: 'Valider',
                      onPressed: () {
                        Navigator.pop(context);
                        _validateDepositRequest(request);
                      },
                      backgroundColor: AppColors.success,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ⭐ CORRECTION: _validateDepositRequest avec tracking
  void _validateDepositRequest(CashRequest request) async {
    final cashProvider = context.read<CashRequestsProvider>();
    final authProvider = context.read<AuthProvider>();
    
    final success = await cashProvider.updateCashRequestStatus(
      request.id,
      'completed',
      cancellationReason: '',
    );

    if (success) {
      // ⭐ CORRECTION: Rafraîchir et tracker
      await authProvider.refreshUser();
      
      if (mounted) {
        setState(() {
          _lastBalanceUpdate = DateTime.now();
        });
      }
      
      _showSuccessSnackBar(
        'Dépôt validé! Cash Float mis à jour: +${request.amount.toStringAsFixed(0)} FCFA'
      );
    } else {
      _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors de la validation');
    }
  }

void _rejectDepositRequest(CashRequest request) async {
    final cashProvider = context.read<CashRequestsProvider>();
    final success = await cashProvider.updateCashRequestStatus(request.id, 'rejected', cancellationReason: '');

    if (success) {
      _showErrorSnackBar('Demande de dépôt rejetée.');
    } else {
      _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors du rejet');
    }
  }

  void _processThirdPartyRequest(ThirdPartyPaymentRequest request, String newStatus) async {
    final provider = context.read<ThirdPartyPaymentProvider>();
    final success = await provider.updateThirdPartyPaymentStatus(
      request.id,
      newStatus,
      merchantNotes: newStatus == 'processing' ? 'Traitement en cours par le merchant' : 'Demande rejetée par le merchant',
    );

    if (success) {
      _showSuccessSnackBar(
        newStatus == 'processing' 
          ? 'Demande de paiement prise en charge'
          : 'Demande de paiement rejetée'
      );
    } else {
      _showErrorSnackBar(provider.errorMessage ?? 'Erreur lors du traitement');
    }
  }

  void _processBankTransferRequest(BankTransferRequest request, String newStatus) async {
    final provider = context.read<BankTransferProvider>();
    final success = await provider.updateBankTransferStatus(
      request.id,
      newStatus,
      merchantNotes: newStatus == 'processing' ? 'Traitement en cours par le merchant' : 'Demande rejetée par le merchant',
    );

    if (success) {
      _showSuccessSnackBar(
        newStatus == 'processing' 
          ? 'Demande de virement prise en charge'
          : 'Demande de virement rejetée'
      );
    } else {
      _showErrorSnackBar(provider.errorMessage ?? 'Erreur lors du traitement');
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final String day = dateTime.day.toString().padLeft(2, '0');
    final String month = dateTime.month.toString().padLeft(2, '0');
    final String year = dateTime.year.toString();
    final String hour = dateTime.hour.toString();
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  String _getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    if (difference.inMinutes < 1) {
      return 'à l\'instant';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else {
      return '${difference.inDays}j';
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            SizedBox(width: AppTheme.spacingSm),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: EdgeInsets.all(AppTheme.spacingMd),
        duration: Duration(seconds: 4),
      ),
    );
  }

  

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 20),
            SizedBox(width: AppTheme.spacingSm),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: EdgeInsets.all(AppTheme.spacingMd),
        duration: Duration(seconds: 3),
      ),
    );
  }
}