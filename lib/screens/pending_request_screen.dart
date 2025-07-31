import 'package:cash_management_app/providers/app_providers.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/data_model.dart';
import '../providers/auth_provider.dart';
import '../screens/merchant_validation_screen.dart';
import '../utils/app_theme.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class PendingRequestsScreen extends StatefulWidget {
  final User merchant;
  
  const PendingRequestsScreen({
    super.key,
    required this.merchant,
  });

  @override
  State<PendingRequestsScreen> createState() => _PendingRequestsScreenState();
}

class _PendingRequestsScreenState extends State<PendingRequestsScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          _selectedIndex = _tabController.index;
        });
      }
    });

    // 🔥 IMPORTANT: Initialiser les données et démarrer les listeners
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });

    // 👀 Observer les changements d'état de l'app
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    // 🔄 Recharger les données quand l'app redevient active
    if (state == AppLifecycleState.resumed) {
      print('📱 App resumed - rechargement des demandes...');
      _refreshAllRequests();
    }
  }

  void _initializeData() {
    final cashProvider = context.read<CashRequestsProvider>();
    final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
    final bankTransferProvider = context.read<BankTransferProvider>();

    // Charger et démarrer l'écoute en temps réel pour les demandes cash
    cashProvider.loadCashRequests(merchantAccount: widget.merchant.accountNumber);
    
    // 🔥 Démarrer le listener en temps réel (si la méthode existe)
    try {
      cashProvider.startWatching(
        merchantAccount: widget.merchant.accountNumber, 
        merchantId: widget.merchant.id ?? widget.merchant.accountNumber,
      );
      print('✅ Cash listener démarré');
    } catch (e) {
      print('⚠️ Impossible de démarrer le cash listener: $e');
    }

    // Charger les autres types de demandes
    thirdPartyProvider.loadThirdPartyPaymentRequests(
      merchantAccount: widget.merchant.accountNumber,
    );
    
    bankTransferProvider.loadBankTransferRequests(
      merchantAccount: widget.merchant.accountNumber,
    );

    print('🔔 Listeners démarrés pour les demandes en temps réel');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 🔄 Recharger les données si nécessaire quand on revient sur la page
  }

  // 🔄 Méthode appelée quand on revient sur cette page
  void _onPageResumed() {
    print('📱 Page des demandes reprise - rechargement...');
    _refreshAllRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    
    // 🛑 Arrêter les listeners pour éviter les fuites mémoire
    try {
      final cashProvider = context.read<CashRequestsProvider>();
      cashProvider.stopWatching();
      print('🛑 Cash listener arrêté');
    } catch (e) {
      print('⚠️ Impossible d\'arrêter le cash listener: $e');
    }
    
    // 🛑 Enlever l'observer
    WidgetsBinding.instance.removeObserver(this);
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isTablet),
      body: Column(
        children: [
          _buildHeader(isTablet),
          _buildTabBar(isTablet),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildCashRequestsTab(isTablet),
                _buildThirdPartyRequestsTab(isTablet),
                _buildBankTransferRequestsTab(isTablet),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isTablet) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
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
      title: Text(
        'Demandes en Attente',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: isTablet ? 20 : 18,
          color: AppColors.textPrimary,
        ),
      ),
      actions: [
        Container(
          margin: EdgeInsets.only(right: AppTheme.spacingMd),
          child: IconButton(
            icon: Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary.withOpacity(0.1), AppColors.success.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(Icons.refresh_rounded, color: AppColors.primary, size: 20),
            ),
            onPressed: _refreshAllRequests,
            tooltip: 'Actualiser',
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(bool isTablet) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gérez vos demandes',
            style: TextStyle(
              fontSize: isTablet ? 28 : 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacing2xs),
          Text(
            'Toutes les demandes nécessitant votre attention',
            style: TextStyle(
              fontSize: isTablet ? 16 : 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          _buildQuickStats(isTablet),
        ],
      ),
    );
  }

  Widget _buildQuickStats(bool isTablet) {
    return Consumer3<CashRequestsProvider, ThirdPartyPaymentProvider, BankTransferProvider>(
      builder: (context, cashProvider, thirdPartyProvider, bankTransferProvider, child) {
        final pendingCash = cashProvider.getPendingRequestsForMerchant(widget.merchant.accountNumber).length;
        final pendingThirdParty = thirdPartyProvider.paymentRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['pending', 'assigned'].contains(req.status)).length;
        final pendingBankTransfer = bankTransferProvider.transferRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['pending', 'assigned'].contains(req.status)).length;

        return Row(
          children: [
            _buildStatCard(
              'Cash',
              pendingCash,
              AppColors.warning,
              Icons.money_rounded,
              isTablet,
            ),
            SizedBox(width: AppTheme.spacingMd),
            _buildStatCard(
              'Paiements',
              pendingThirdParty,
              AppColors.amber,
              Icons.payment_rounded,
              isTablet,
            ),
            SizedBox(width: AppTheme.spacingMd),
            _buildStatCard(
              'Virements',
              pendingBankTransfer,
              AppColors.sky,
              Icons.account_balance_rounded,
              isTablet,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String label, int count, Color color, IconData icon, bool isTablet) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(isTablet ? AppTheme.spacingMd : AppTheme.spacingSm),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: isTablet ? 24 : 20),
            SizedBox(height: AppTheme.spacingXs),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: isTablet ? 20 : 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: isTablet ? 12 : 10,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar(bool isTablet) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppTheme.spacingLg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        boxShadow: AppTheme.shadowSm,
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          gradient: LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: isTablet ? 14 : 12,
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: isTablet ? 14 : 12,
        ),
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.money_rounded, size: isTablet ? 18 : 16),
                if (isTablet) ...[
                  SizedBox(width: 6),
                  Text('Cash'),
                ],
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.payment_rounded, size: isTablet ? 18 : 16),
                if (isTablet) ...[
                  SizedBox(width: 6),
                  Text('Paiements'),
                ],
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_balance_rounded, size: isTablet ? 18 : 16),
                if (isTablet) ...[
                  SizedBox(width: 6),
                  Text('Virements'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCashRequestsTab(bool isTablet) {
    return Consumer<CashRequestsProvider>(
      builder: (context, provider, child) {
        final requests = provider.getPendingRequestsForMerchant(widget.merchant.accountNumber);
        
        return _buildRequestsList(
          requests: requests,
          isLoading: provider.isLoading,
          errorMessage: provider.errorMessage,
          emptyMessage: 'Aucune demande cash en attente',
          emptyIcon: Icons.check_circle_outline_rounded,
          itemBuilder: (request) => _buildCashRequestCard(request, isTablet),
          isTablet: isTablet,
        );
      },
    );
  }

  Widget _buildThirdPartyRequestsTab(bool isTablet) {
    return Consumer<ThirdPartyPaymentProvider>(
      builder: (context, provider, child) {
        final requests = provider.paymentRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        return _buildRequestsList(
          requests: requests,
          isLoading: provider.isLoading,
          errorMessage: provider.errorMessage,
          emptyMessage: 'Aucune demande de paiement tiers en attente',
          emptyIcon: Icons.payment_outlined,
          itemBuilder: (request) => _buildThirdPartyRequestCard(request, isTablet),
          isTablet: isTablet,
        );
      },
    );
  }

  Widget _buildBankTransferRequestsTab(bool isTablet) {
    return Consumer<BankTransferProvider>(
      builder: (context, provider, child) {
        final requests = provider.transferRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['pending', 'assigned'].contains(req.status))
            .toList();
        
        return _buildRequestsList(
          requests: requests,
          isLoading: provider.isLoading,
          errorMessage: provider.errorMessage,
          emptyMessage: 'Aucune demande de virement en attente',
          emptyIcon: Icons.account_balance_outlined,
          itemBuilder: (request) => _buildBankTransferRequestCard(request, isTablet),
          isTablet: isTablet,
        );
      },
    );
  }

  Widget _buildRequestsList<T>({
    required List<T> requests,
    required bool isLoading,
    required String? errorMessage,
    required String emptyMessage,
    required IconData emptyIcon,
    required Widget Function(T) itemBuilder,
    required bool isTablet,
  }) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Chargement des demandes...',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.error),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Erreur de chargement',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacingSm),
            Text(
              errorMessage,
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingLg),
            AnimatedButton(
              text: 'Réessayer',
              onPressed: _refreshAllRequests,
              backgroundColor: AppColors.primary,
            ),
          ],
        ),
      );
    }

    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(emptyIcon, size: 64, color: AppColors.success),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              emptyMessage,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingSm),
            Text(
              'Toutes les demandes ont été traitées',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      itemCount: requests.length,
      separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
      itemBuilder: (context, index) => itemBuilder(requests[index]),
    );
  }

  Widget _buildCashRequestCard(CashRequest request, bool isTablet) {
    final isWithdrawal = request.type == 'withdrawal';
    
    return GlassCard(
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
                  size: isTablet ? 28 : 24,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isWithdrawal ? 'Retrait' : 'Dépôt'} Cash',
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${request.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.w600,
                        color: isWithdrawal ? AppColors.accent : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSm,
                  vertical: AppTheme.spacingXs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  _getTimeAgo(request.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.warning,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingMd),
          
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Column(
              children: [
                _buildDetailRow('Client:', request.userAccount),
                _buildDetailRow('Créé le:', _formatDateTime(request.createdAt)),
                if (request.canExceedBalance)
                  _buildDetailRow('Dépassement:', 'Autorisé', 
                    valueColor: AppColors.warning,
                    valueIcon: Icons.warning_rounded
                  ),
              ],
            ),
          ),

          SizedBox(height: AppTheme.spacingLg),
          
          if (isWithdrawal) ...[
            AnimatedButton(
              text: '🔐 Traiter la Demande',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MerchantValidationScreen(
                    request: request,
                    merchant: widget.merchant,
                  ),
                ),
              ),
              backgroundColor: AppColors.primary,
              width: double.infinity,
              height: isTablet ? 52 : 48,
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: 'Valider',
                    onPressed: () => _validateDepositRequest(request),
                    backgroundColor: AppColors.success,
                    height: isTablet ? 52 : 48,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: AnimatedButton(
                    text: 'Refuser',
                    onPressed: () => _rejectDepositRequest(request),
                    backgroundColor: AppColors.error,
                    height: isTablet ? 52 : 48,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThirdPartyRequestCard(ThirdPartyPaymentRequest request, bool isTablet) {
    return GlassCard(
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
                child: Icon(Icons.payment_rounded, color: AppColors.amber, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paiement Tiers',
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${request.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.amber,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSm,
                  vertical: AppTheme.spacingXs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  _getTimeAgo(request.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.info,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingMd),
          
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Column(
              children: [
                _buildDetailRow('Bénéficiaire:', request.beneficiaryName),
                _buildDetailRow('Description:', request.description),
                if (request.reference != null)
                  _buildDetailRow('Référence:', request.reference!),
                _buildDetailRow('Client:', request.userAccount),
              ],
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
                  height: isTablet ? 52 : 48,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: AnimatedButton(
                  text: 'Rejeter',
                  onPressed: () => _processThirdPartyRequest(request, 'rejected'),
                  backgroundColor: AppColors.error,
                  height: isTablet ? 52 : 48,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBankTransferRequestCard(BankTransferRequest request, bool isTablet) {
    return GlassCard(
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
                child: Icon(Icons.account_balance_rounded, color: AppColors.sky, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Virement Bancaire',
                      style: TextStyle(
                        fontSize: isTablet ? 18 : 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${request.totalAmount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.sky,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingSm,
                  vertical: AppTheme.spacingXs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  _getTimeAgo(request.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.info,
                  ),
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingMd),
          
          Container(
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
                _buildDetailRow('Client:', request.userAccount),
              ],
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
                  height: isTablet ? 52 : 48,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: AnimatedButton(
                  text: 'Rejeter',
                  onPressed: () => _processBankTransferRequest(request, 'rejected'),
                  backgroundColor: AppColors.error,
                  height: isTablet ? 52 : 48,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor, IconData? valueIcon}) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (valueIcon != null) ...[
                  Icon(valueIcon, color: valueColor ?? AppColors.textPrimary, size: 16),
                  SizedBox(width: AppTheme.spacing2xs),
                ],
                Flexible(
                  child: Text(
                    value,
                    style: TextStyle(
                      fontSize: 14,
                      color: valueColor ?? AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _refreshAllRequests() async {
    final cashProvider = context.read<CashRequestsProvider>();
    final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
    final bankTransferProvider = context.read<BankTransferProvider>();

    try {
      // 🔄 Recharger toutes les données
      await Future.wait([
        cashProvider.loadCashRequests(merchantAccount: widget.merchant.accountNumber),
        thirdPartyProvider.loadThirdPartyPaymentRequests(merchantAccount: widget.merchant.accountNumber),
        bankTransferProvider.loadBankTransferRequests(merchantAccount: widget.merchant.accountNumber),
      ]);

      // Redémarrer le listener pour les demandes cash en temps réel (si la méthode existe)
      try {
        cashProvider.startWatching(
          merchantAccount: widget.merchant.accountNumber, 
          merchantId: widget.merchant.id ?? widget.merchant.accountNumber,
        );
        print('✅ Cash listener redémarré');
      } catch (e) {
        print('⚠️ Impossible de redémarrer le cash listener: $e');
      }
      
      _showInfoSnackBar('Demandes mises à jour');
      print('🔄 Toutes les demandes rechargées avec listeners');
    } catch (e) {
      print('❌ Erreur lors du rechargement: $e');
      _showErrorSnackBar('Erreur lors de la mise à jour');
    }
  }

  void _validateDepositRequest(CashRequest request) async {
    final cashProvider = context.read<CashRequestsProvider>();
    final authProvider = context.read<AuthProvider>();
    
    final success = await cashProvider.updateCashRequestStatus(
      request.id,
      'completed',
      cancellationReason: '',
    );

    if (success) {
      await authProvider.refreshUser();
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
}