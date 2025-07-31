import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/providers/transaction_providers.dart';
import 'package:cash_management_app/screens/bank_transfert_screen.dart';
import 'package:cash_management_app/screens/payement_request_screen.dart';
import 'package:cash_management_app/screens/profile_screen.dart';
import 'package:cash_management_app/screens/qr_code_display_screen.dart';
import 'package:cash_management_app/screens/transaction_history_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_providers.dart';
import '../screens/cash_request_screen.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class UserDashboard extends StatefulWidget {
  final User user;

  const UserDashboard({super.key, required this.user});

  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard>
    with TickerProviderStateMixin {
  late AnimationController _balanceController;
  late Animation<double> _balanceAnimation;

  @override
  void initState() {
    super.initState();
    _balanceController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    _balanceAnimation = Tween<double>(
      begin: 0.0,
      end: widget.user.balance,
    ).animate(CurvedAnimation(
      parent: _balanceController,
      curve: Curves.easeOutCubic,
    ));
    
    _balanceController.forward();

    // Initialiser les providers et commencer l'écoute en temps réel
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProviders();
    });
  }

  void _initializeProviders() {
    final cashRequestsProvider = context.read<CashRequestsProvider>();
    final transactionsProvider = context.read<TransactionsProvider>();
    final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
    final bankTransferProvider = context.read<BankTransferProvider>();
    final authProvider = context.read<AuthProvider>();

    // Commencer l'écoute en temps réel pour les demandes cash (utiliser userAccount au lieu de merchantId)
    cashRequestsProvider.startWatching(userAccount: widget.user.accountNumber, merchantId: '');
    transactionsProvider.startWatching(widget.user.accountNumber);

    // Charger les données initiales
    cashRequestsProvider.loadCashRequests(userAccount: widget.user.accountNumber);
    transactionsProvider.loadTransactions(widget.user.accountNumber);
    
    // Charger les demandes de paiements tiers et virements bancaires de l'utilisateur
    thirdPartyProvider.loadThirdPartyPaymentRequests(userAccount: widget.user.accountNumber);
    bankTransferProvider.loadBankTransferRequests(userAccount: widget.user.accountNumber);

    // Écouter les changements d'utilisateur en temps réel
    authProvider.refreshUser();
  }
  

  @override
  void dispose() {
    _balanceController.dispose();
    // Arrêter l'écoute en temps réel
    context.read<CashRequestsProvider>().stopWatching();
    context.read<TransactionsProvider>().stopWatching();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isTablet),
      drawer: _buildDrawer(context),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppTheme.spacingLg),
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildWelcomeHeader(isTablet),
              SizedBox(height: AppTheme.spacingXl),
              _buildBalanceCard(isTablet),
              SizedBox(height: AppTheme.spacingXl),
              _buildQRReadyRequestsCard(isTablet),
              SizedBox(height: AppTheme.spacingLg),
              _buildPendingRequestsCard(isTablet), // Nouvelle section pour les demandes en cours
              SizedBox(height: AppTheme.spacingLg),
              _buildQuickActions(isTablet),
              SizedBox(height: AppTheme.spacingXl),
              _buildAccountInfo(isTablet),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _refreshData() async {
    final cashRequestsProvider = context.read<CashRequestsProvider>();
    final transactionsProvider = context.read<TransactionsProvider>();
    final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
    final bankTransferProvider = context.read<BankTransferProvider>();
    final authProvider = context.read<AuthProvider>();

    await Future.wait([
      cashRequestsProvider.loadCashRequests(userAccount: widget.user.accountNumber),
      transactionsProvider.loadTransactions(widget.user.accountNumber),
      thirdPartyProvider.loadThirdPartyPaymentRequests(userAccount: widget.user.accountNumber),
      bankTransferProvider.loadBankTransferRequests(userAccount: widget.user.accountNumber),
      authProvider.refreshUser(),
    ]);
  }

  PreferredSizeWidget _buildAppBar(bool isTablet) {
  return AppBar(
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
    title: ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: [AppColors.primary, AppColors.secondary],
      ).createShader(bounds),
      child: Text(
        'Cash Management',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: isTablet ? 24 : 20,
          color: Colors.white,
        ),
      ),
    ),
    actions: [
      Container(
        margin: EdgeInsets.only(right: AppTheme.spacingMd),
        // ⭐ REMPLACER CE Consumer3 PROBLÉMATIQUE :
        child: Builder(
          builder: (context) {
            // Vérifier la disponibilité des providers
            try {
              final cashProvider = context.watch<CashRequestsProvider>();
              final thirdPartyProvider = context.watch<ThirdPartyPaymentProvider>();
              final bankTransferProvider = context.watch<BankTransferProvider>();
              
              final readyRequests = cashProvider.getReadyRequestsForUser(widget.user.accountNumber);
              final pendingThirdParty = thirdPartyProvider.paymentRequests
                  .where((req) => req.userAccount == widget.user.accountNumber && 
                                 ['pending', 'assigned', 'processing'].contains(req.status))
                  .length;
              final pendingBankTransfer = bankTransferProvider.transferRequests
                  .where((req) => req.userAccount == widget.user.accountNumber && 
                                 ['pending', 'assigned', 'processing'].contains(req.status))
                  .length;
              
              final totalNotifications = readyRequests.length + pendingThirdParty + pendingBankTransfer;
              
              return IconButton(
                icon: Stack(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingXs),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.1),
                            AppColors.secondary.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(Icons.notifications_rounded, color: AppColors.primary, size: 20),
                    ),
                    if (totalNotifications > 0)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          padding: EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          constraints: BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$totalNotifications',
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
                onPressed: () => _showNotifications(),
              );
            } catch (e) {
              // ⭐ SI LES PROVIDERS NE SONT PAS DISPONIBLES, AFFICHER UNE VERSION SIMPLIFIÉE
              print('Erreur providers dans AppBar: $e');
              return IconButton(
                icon: Container(
                  padding: EdgeInsets.all(AppTheme.spacingXs),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.1),
                        AppColors.secondary.withOpacity(0.1),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(Icons.notifications_outlined, color: AppColors.primary, size: 20),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Services en cours de chargement...'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              );
            }
          },
        ),
      ),
    ],
  );
}

  Widget _buildWelcomeHeader(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour, ${currentUser.name.split(' ').first} 👋',
              style: TextStyle(
                fontSize: isTablet ? 28 : 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacing2xs),
            Text(
              'Gérez votre cash en toute simplicité',
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBalanceCard(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isTablet ? AppTheme.spacingXl : AppTheme.spacingLg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: currentUser.balance >= 0 
                ? [AppColors.primary, AppColors.primaryDark]
                : [AppColors.error, AppColors.error.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            boxShadow: [
              BoxShadow(
                color: (currentUser.balance >= 0 ? AppColors.primary : AppColors.error).withOpacity(0.3),
                blurRadius: 25,
                offset: Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: isTablet ? 28 : 24,
                      color: Colors.white,
                    ),
                  ),
                  Spacer(),
                  if (currentUser.balance < 0)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        'DÉBITEUR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => authProvider.refreshUser(),
                    child: Icon(
                      Icons.refresh_rounded,
                      color: Colors.white.withOpacity(0.7),
                      size: 20,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingLg),
              Text(
                currentUser.balance >= 0 ? 'Solde disponible' : 'Solde débiteur',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: isTablet ? 16 : 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                '${currentUser.balance.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isTablet ? 32 : 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQRReadyRequestsCard(bool isTablet) {
    return Consumer<CashRequestsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return SizedBox.shrink();
        }

        final readyRequests = provider.getReadyRequestsForUser(widget.user.accountNumber);

        if (readyRequests.isEmpty) {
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
                        colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.qr_code_rounded, color: AppColors.success, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'QR Codes Prêts',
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
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                    child: Text(
                      '${readyRequests.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Vous avez ${readyRequests.length} QR code(s) prêt(s) pour vos transactions. Présentez-les au merchant pour finaliser.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: AppTheme.spacingLg),
              ...readyRequests.map((request) => _buildReadyRequestTile(request)),
            ],
          ),
        );
      },
    );
  }

  // Nouvelle section pour afficher les demandes en cours
  Widget _buildPendingRequestsCard(bool isTablet) {
  // ⭐ REMPLACER Consumer2 par cette version sécurisée :
  return Builder(
    builder: (context) {
      try {
        final thirdPartyProvider = context.watch<ThirdPartyPaymentProvider>();
        final bankTransferProvider = context.watch<BankTransferProvider>();
        
        final pendingThirdParty = thirdPartyProvider.paymentRequests
            .where((req) => req.userAccount == widget.user.accountNumber && 
                           ['pending', 'assigned', 'processing'].contains(req.status))
            .toList();
        
        final pendingBankTransfer = bankTransferProvider.transferRequests
            .where((req) => req.userAccount == widget.user.accountNumber && 
                           ['pending', 'assigned', 'processing'].contains(req.status))
            .toList();
        
        final totalPending = pendingThirdParty.length + pendingBankTransfer.length;
        
        if (totalPending == 0) {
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
                        colors: [AppColors.warning.withOpacity(0.2), AppColors.warning.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.pending_actions_rounded, color: AppColors.warning, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Demandes en cours',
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
                      color: AppColors.warning,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                    child: Text(
                      '$totalPending',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Vous avez des demandes en cours de traitement.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: AppTheme.spacingLg),
              
              // Afficher quelques demandes en cours
              ...pendingThirdParty.take(2).map((request) => _buildPendingThirdPartyTile(request)),
              ...pendingBankTransfer.take(2).map((request) => _buildPendingBankTransferTile(request)),
              
              if (totalPending > 4) ...[
                SizedBox(height: AppTheme.spacingSm),
                Text(
                  '+${totalPending - 4} autres demandes en cours',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              
              SizedBox(height: AppTheme.spacingMd),
              AnimatedButton(
                text: 'Voir l\'historique complet',
                icon: Icons.history_rounded,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TransactionHistoryScreen(user: widget.user),
                  ),
                ),
                backgroundColor: AppColors.warning,
                width: double.infinity,
              ),
            ],
          ),
        );
      } catch (e) {
        // ⭐ SI LES PROVIDERS NE SONT PAS DISPONIBLES
        print('Erreur providers dans _buildPendingRequestsCard: $e');
        return Container(
          padding: EdgeInsets.all(AppTheme.spacingLg),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.hourglass_empty, color: Colors.orange[600]),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Text(
                  'Services de paiement en cours de chargement...',
                  style: TextStyle(
                    color: Colors.orange[700],
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    },
  );
}

  Widget _buildReadyRequestTile(CashRequest request) {
    final isWithdrawal = request.type == 'withdrawal';
    
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.success.withOpacity(0.2)),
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
              size: 16,
            ),
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.finalAmount.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Chez ${request.merchantName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (request.status == 'qr_generated')
                  Text(
                    '⚠️ Transaction non finalisée',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          AnimatedButton(
            text: 'Voir QR',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QRDisplayScreen(
                  request: request,
                  user: widget.user,
                ),
              ),
            ),
            backgroundColor: AppColors.success,
            height: 32,
          ),
        ],
      ),
    );
  }

  Widget _buildPendingThirdPartyTile(ThirdPartyPaymentRequest request) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.amber.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.amber.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingXs),
            decoration: BoxDecoration(
              color: AppColors.amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(Icons.payment_rounded, color: AppColors.amber, size: 16),
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paiement à ${request.beneficiaryName}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${request.amount.toStringAsFixed(0)} FCFA - ${_getStatusText(request.status)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
            decoration: BoxDecoration(
              color: _getStatusColor(request.status),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Text(
              _getStatusText(request.status),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingBankTransferTile(BankTransferRequest request) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.sky.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.sky.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingXs),
            decoration: BoxDecoration(
              color: AppColors.sky.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Icon(Icons.account_balance_rounded, color: AppColors.sky, size: 16),
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Virement vers ${request.bankName}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${request.totalAmount.toStringAsFixed(0)} FCFA - ${_getStatusText(request.status)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
            decoration: BoxDecoration(
              color: _getStatusColor(request.status),
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            ),
            child: Text(
              _getStatusText(request.status),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isTablet) {
    final actions = [
      {
        'title': 'Dépôt',
        'subtitle': 'Déposer du cash',
        'icon': Icons.add_circle_outline_rounded,
        'color': AppColors.success,
        'onTap': () => _requestCashDeposit(),
      },
      {
        'title': 'Retrait',
        'subtitle': 'Retirer du cash',
        'icon': Icons.remove_circle_outline_rounded,
        'color': AppColors.accent,
        'onTap': () => _requestCashWithdrawal(),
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

  Widget _buildAccountInfo(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingXs),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.sky.withOpacity(0.2), AppColors.sky.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.account_circle_rounded, color: AppColors.sky, size: isTablet ? 24 : 20),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Informations du compte',
                    style: TextStyle(
                      fontSize: isTablet ? 20 : 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingLg),
              Container(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Numéro de compte:',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          currentUser.accountNumber,
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppTheme.spacingXs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Zone:',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          currentUser.location,
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    if (currentUser.bankName != null) ...[
                      SizedBox(height: AppTheme.spacingXs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Banque:',
                            style: TextStyle(
                              fontSize: isTablet ? 14 : 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            currentUser.bankName!,
                            style: TextStyle(
                              fontSize: isTablet ? 14 : 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: AppTheme.spacingXs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Profil:',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              currentUser.profileCompleted ? Icons.check_circle : Icons.warning,
                              color: currentUser.profileCompleted ? AppColors.success : AppColors.warning,
                              size: 16,
                            ),
                            SizedBox(width: AppTheme.spacing2xs),
                            Text(
                              currentUser.profileCompleted ? 'Complété' : 'À compléter',
                              style: TextStyle(
                                fontSize: isTablet ? 14 : 12,
                                fontWeight: FontWeight.w600,
                                color: currentUser.profileCompleted ? AppColors.success : AppColors.warning,
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Widget _buildDrawer(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    
    return Drawer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingLg),
                child: Consumer<AuthProvider>(
                  builder: (context, authProvider, child) {
                    final currentUser = authProvider.currentUser ?? widget.user;
                    
                    return Column(
                      children: [
                        Container(
                          width: isSmallScreen ? 60 : 70,
                          height: isSmallScreen ? 60 : 70,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                            boxShadow: AppTheme.shadowMd,
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: isSmallScreen ? 30 : 35,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(height: AppTheme.spacingSm),
                        Text(
                          currentUser.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: AppTheme.spacing2xs),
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
                            currentUser.accountNumber,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 11 : 12,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'monospace',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppTheme.radius2xl),
                      topRight: Radius.circular(AppTheme.radius2xl),
                    ),
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: AppTheme.spacingMd),
                      _buildDrawerItem(
                        Icons.payment_rounded,
                        'Demande de paiement',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ThirdPartyPaymentScreen(user: widget.user)),
                          );
                        },
                        AppColors.amber,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.account_balance_rounded,
                        'Demande de virement',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => BankTransferScreen(user: widget.user)),
                          );
                        },
                        AppColors.sky,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.history_rounded,
                        'Historique',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => TransactionHistoryScreen(user: widget.user)),
                          );
                        },
                        AppColors.emerald,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.person_rounded,
                        'Profil',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ProfileScreen(user: widget.user)),
                          );
                        },
                        AppColors.rose,
                        isSmallScreen,
                      ),
                      Spacer(),
                      _buildDrawerItem(
                        Icons.logout_rounded,
                        'Se déconnecter',
                        () async {
                          Navigator.pop(context);
                          await context.read<AuthProvider>().signOut();
                        },
                        AppColors.error,
                        isSmallScreen,
                      ),
                      SizedBox(height: AppTheme.spacingMd),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap, Color color, [bool isSmallScreen = false]) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMd,
        vertical: AppTheme.spacing2xs,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: isSmallScreen ? AppTheme.spacing2xs : AppTheme.spacingXs,
        ),
        leading: Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            icon,
            color: color,
            size: isSmallScreen ? 18 : 20,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: isSmallScreen ? 13 : 14,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        minVerticalPadding: isSmallScreen ? AppTheme.spacing2xs : AppTheme.spacingXs,
      ),
    );
  }

  void _requestCashDeposit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CashRequestScreen(
          user: widget.user,
          requestType: 'deposit',
        ),
      ),
    );
  }

  void _requestCashWithdrawal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CashRequestScreen(
          user: widget.user,
          requestType: 'withdrawal',
        ),
      ),
    );
  }

  void _showNotifications() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications_rounded, color: AppColors.primary),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              
              Flexible(
                child: Consumer3<CashRequestsProvider, ThirdPartyPaymentProvider, BankTransferProvider>(
                  builder: (context, cashProvider, thirdPartyProvider, bankTransferProvider, child) {
                    final readyRequests = cashProvider.getReadyRequestsForUser(widget.user.accountNumber);
                    final pendingThirdParty = thirdPartyProvider.paymentRequests
                        .where((req) => req.userAccount == widget.user.accountNumber && 
                                       ['pending', 'assigned', 'processing'].contains(req.status))
                        .toList();
                    final pendingBankTransfer = bankTransferProvider.transferRequests
                        .where((req) => req.userAccount == widget.user.accountNumber && 
                                       ['pending', 'assigned', 'processing'].contains(req.status))
                        .toList();
                    
                    final hasNotifications = readyRequests.isNotEmpty || 
                                            pendingThirdParty.isNotEmpty || 
                                            pendingBankTransfer.isNotEmpty;
                    
                    if (!hasNotifications) {
                      return Text(
                        'Aucune nouvelle notification',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      );
                    }
                    
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          // QR Codes prêts
                          if (readyRequests.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppTheme.spacingMd),
                              decoration: BoxDecoration(
                                color: AppColors.success.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(color: AppColors.success.withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.qr_code_rounded, color: AppColors.success, size: 20),
                                      SizedBox(width: AppTheme.spacingSm),
                                      Text(
                                        'QR Codes Prêts (${readyRequests.length})',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: AppTheme.spacingXs),
                                  Text(
                                    'Vous avez des QR codes prêts pour finaliser vos transactions.',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: AppTheme.spacingSm),
                          ],
                          
                          // Paiements tiers en cours
                          if (pendingThirdParty.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppTheme.spacingMd),
                              decoration: BoxDecoration(
                                color: AppColors.amber.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(color: AppColors.amber.withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.payment_rounded, color: AppColors.amber, size: 20),
                                      SizedBox(width: AppTheme.spacingSm),
                                      Text(
                                        'Paiements Tiers (${pendingThirdParty.length})',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.amber,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: AppTheme.spacingXs),
                                  Text(
                                    'Vos demandes de paiements tiers sont en cours de traitement.',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: AppTheme.spacingSm),
                          ],
                          
                          // Virements bancaires en cours
                          if (pendingBankTransfer.isNotEmpty) ...[
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(AppTheme.spacingMd),
                              decoration: BoxDecoration(
                                color: AppColors.sky.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                border: Border.all(color: AppColors.sky.withOpacity(0.3)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.account_balance_rounded, color: AppColors.sky, size: 20),
                                      SizedBox(width: AppTheme.spacingSm),
                                      Text(
                                        'Virements Bancaires (${pendingBankTransfer.length})',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.sky,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: AppTheme.spacingXs),
                                  Text(
                                    'Vos demandes de virements bancaires sont en cours de traitement.',
                                    style: TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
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
                ),
              ),
              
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

  // Méthodes utilitaires pour les statuts
  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'assigned':
        return AppColors.info;
      case 'processing':
        return AppColors.primary;
      case 'completed':
        return AppColors.success;
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getStatusText(String status) {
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
}