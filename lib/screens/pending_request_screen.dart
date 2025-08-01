// ignore_for_file: unused_element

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
                           ['assigned', 'processing'].contains(req.status)).length;
        
        final pendingBankTransfer = bankTransferProvider.transferRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['assigned', 'processing'].contains(req.status)).length;

        // Calculer les alertes urgentes (demandes en cours depuis plus de 2 jours)
        final urgentRequests = _getUrgentRequestsCount(thirdPartyProvider, bankTransferProvider);

        return Column(
          children: [
            Row(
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
            ),
            
            if (urgentRequests > 0) ...[
              SizedBox(height: AppTheme.spacingMd),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.error.withOpacity(0.1), AppColors.warning.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppColors.error.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingXs),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.warning_rounded, color: AppColors.error, size: 20),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🚨 $urgentRequests demande${urgentRequests > 1 ? 's' : ''} urgente${urgentRequests > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: isTablet ? 16 : 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                          Text(
                            'Délai de traitement bientôt dépassé',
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
              ),
            ],
          ],
        );
      },
    );
  }

  int _getUrgentRequestsCount(ThirdPartyPaymentProvider thirdPartyProvider, BankTransferProvider bankTransferProvider) {
    final now = DateTime.now();
    int urgentCount = 0;

    // Vérifier les paiements tiers en cours depuis plus de 2 jours
    for (final request in thirdPartyProvider.paymentRequests) {
      if (request.merchantAccount == widget.merchant.accountNumber && 
          request.status == 'processing' &&
          request.debitedAt != null) {
        final daysSinceDebit = now.difference(request.debitedAt!).inDays;
        if (daysSinceDebit >= 2) {
          urgentCount++;
        }
      }
    }

    // Vérifier les virements en cours depuis plus de 2 jours
    for (final request in bankTransferProvider.transferRequests) {
      if (request.merchantAccount == widget.merchant.accountNumber && 
          request.status == 'processing' &&
          request.debitedAt != null) {
        final daysSinceDebit = now.difference(request.debitedAt!).inDays;
        if (daysSinceDebit >= 2) {
          urgentCount++;
        }
      }
    }

    return urgentCount;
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

  Widget _buildThirdPartyRequestCard(ThirdPartyPaymentRequest request, bool isTablet) {
    final canProcess = request.status == 'assigned';
    final isProcessing = request.status == 'processing';
    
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
                  color: _getStatusColor(request.status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  _getStatusText(request.status),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _getStatusColor(request.status),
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
                _buildDetailRow('Créé le:', _formatDateTime(request.createdAt)),
                if (request.paymentType != null)
                  _buildDetailRow('Type:', _getPaymentTypeLabel(request.paymentType!)),
              ],
            ),
          ),

          if (request.merchantNotes != null && request.merchantNotes!.isNotEmpty) ...[
            SizedBox(height: AppTheme.spacingMd),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Row(
                children: [
                  Icon(Icons.note_rounded, color: AppColors.info, size: 16),
                  SizedBox(width: AppTheme.spacingXs),
                  Expanded(
                    child: Text(
                      'Notes: ${request.merchantNotes}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          SizedBox(height: AppTheme.spacingLg),
          
          if (canProcess) ...[
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: '🔄 Commencer le traitement',
                    onPressed: () => _processThirdPartyRequest(request, 'processing'),
                    backgroundColor: AppColors.success,
                    height: isTablet ? 52 : 48,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: AnimatedButton(
                    text: '❌ Rejeter',
                    onPressed: () => _showRejectionDialog(request, 'third_party'),
                    backgroundColor: AppColors.error,
                    height: isTablet ? 52 : 48,
                  ),
                ),
              ],
            ),
          ] else if (isProcessing) ...[
            Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AnimatedButton(
                        text: '✅ Marquer comme terminé',
                        onPressed: () => _processThirdPartyRequest(request, 'completed'),
                        backgroundColor: AppColors.success,
                        height: isTablet ? 52 : 48,
                      ),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: AnimatedButton(
                        text: '🔙 Annuler le traitement',
                        onPressed: () => _showCancellationDialog(request, 'third_party'),
                        backgroundColor: AppColors.warning,
                        height: isTablet ? 52 : 48,
                      ),
                    ),
                  ],
                ),
                if (request.processingDeadline != null) ...[
                  SizedBox(height: AppTheme.spacingSm),
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_rounded, color: AppColors.warning, size: 16),
                        SizedBox(width: AppTheme.spacingXs),
                        Expanded(
                          child: Text(
                            'À terminer avant: ${_formatDateTime(request.processingDeadline!)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.warning,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBankTransferRequestCard(BankTransferRequest request, bool isTablet) {
  final canProcess = request.status == 'assigned';
  final isProcessing = request.status == 'processing';
  
  return GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ... (header et détails restent identiques) ...
        
        SizedBox(height: AppTheme.spacingLg),
        
        if (canProcess) ...[
          Row(
            children: [
              Expanded(
                child: AnimatedButton(
                  text: '🔄 Commencer le traitement',
                  onPressed: () => _processBankTransferRequest(request, 'processing'),
                  backgroundColor: AppColors.success,
                  height: isTablet ? 52 : 48,
                ),
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: AnimatedButton(
                  text: '❌ Rejeter',
                  onPressed: () => _showRejectionDialog(request, 'bank_transfer'),
                  backgroundColor: AppColors.error,
                  height: isTablet ? 52 : 48,
                ),
              ),
            ],
          ),
        ] else if (isProcessing) ...[
          Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      text: '✅ Marquer comme terminé',
                      onPressed: () => _showBankTransferCompletionDialog(request), // ⭐ NOUVEAU DIALOG
                      backgroundColor: AppColors.success,
                      height: isTablet ? 52 : 48,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: AnimatedButton(
                      text: '🔙 Annuler le traitement',
                      onPressed: () => _showCancellationDialog(request, 'bank_transfer'),
                      backgroundColor: AppColors.warning,
                      height: isTablet ? 52 : 48,
                    ),
                  ),
                ],
              ),
              // ... (deadline warning reste identique) ...
            ],
          ),
        ],
      ],
    ),
  );
}

void _showCancellationDialog(dynamic request, String type) {
  final TextEditingController reasonController = TextEditingController();
  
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
                color: AppColors.warning.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_rounded, size: 48, color: AppColors.warning),
            ),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Annuler le traitement',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingSm),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.info.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                '⚠️ Le client sera automatiquement remboursé.\n💰 Votre solde sera débité du montant correspondant.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            SizedBox(height: AppTheme.spacingMd),
            TextFormField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: 'Motif de l\'annulation *',
                hintText: 'Ex: Problème technique, report nécessaire...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
              maxLines: 3,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Motif requis';
                }
                return null;
              },
            ),
            SizedBox(height: AppTheme.spacingXl),
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: 'Retour',
                    onPressed: () => Navigator.pop(context),
                    backgroundColor: AppColors.textSecondary,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  child: AnimatedButton(
                    text: 'Confirmer l\'annulation',
                    onPressed: () {
                      if (reasonController.text.trim().isNotEmpty) {
                        Navigator.pop(context);
                        if (type == 'third_party') {
                          _processThirdPartyRequest(
                            request as ThirdPartyPaymentRequest, 
                            'cancelled',
                            rejectionReason: reasonController.text.trim(),
                          );
                        } else {
                          _processBankTransferRequest(
                            request as BankTransferRequest, 
                            'cancelled',
                            rejectionReason: reasonController.text.trim(),
                          );
                        }
                      }
                    },
                    backgroundColor: AppColors.warning,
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


/// Dialog amélioré pour la finalisation d'un virement avec référence bancaire
void _showBankTransferCompletionDialog(BankTransferRequest request) {
  final TextEditingController bankReferenceController = TextEditingController();
  final TextEditingController bankReceiptController = TextEditingController();
  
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
                color: AppColors.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.account_balance_rounded, size: 48, color: AppColors.success),
            ),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Finaliser le virement',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingSm),
            Text(
              'Virement de ${request.totalAmount.toStringAsFixed(0)} FCFA vers ${request.bankName}',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingMd),
            TextFormField(
              controller: bankReferenceController,
              decoration: InputDecoration(
                labelText: 'Référence bancaire (optionnelle)',
                hintText: 'Ex: REF123456789',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
            ),
            SizedBox(height: AppTheme.spacingMd),
            TextFormField(
              controller: bankReceiptController,
              decoration: InputDecoration(
                labelText: 'URL du reçu bancaire (optionnelle)',
                hintText: 'https://...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              ),
              keyboardType: TextInputType.url,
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
                    text: 'Finaliser ✅',
                    onPressed: () {
                      Navigator.pop(context);
                      _processBankTransferRequest(
                        request, 
                        'completed',
                        bankReference: bankReferenceController.text.trim().isNotEmpty 
                            ? bankReferenceController.text.trim() 
                            : null,
                        bankReceiptUrl: bankReceiptController.text.trim().isNotEmpty 
                            ? bankReceiptController.text.trim() 
                            : null,
                      );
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

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return AppColors.warning;
      case 'assigned':
        return AppColors.info;
      case 'processing':
        return AppColors.amber;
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
        return 'En cours';
      case 'completed':
        return 'Terminé';
      case 'rejected':
        return 'Rejeté';
      case 'cancelled':
        return 'Annulé';
      default:
        return 'Inconnu';
    }
  }

  String _getPaymentTypeLabel(String paymentType) {
    switch (paymentType) {
      case 'utility':
        return 'Facture';
      case 'education':
        return 'Éducation';
      case 'healthcare':
        return 'Santé';
      case 'shopping':
        return 'Achat';
      case 'service':
        return 'Service';
      case 'other':
        return 'Autre';
      default:
        return 'N/A';
    }
  }

  void _showRejectionDialog(dynamic request, String type) {
    final TextEditingController reasonController = TextEditingController();
    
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
                  color: AppColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.cancel_rounded, size: 48, color: AppColors.error),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Rejeter la demande',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingMd),
              TextFormField(
                controller: reasonController,
                decoration: InputDecoration(
                  labelText: 'Motif du rejet *',
                  hintText: 'Ex: Informations insuffisantes, problème technique...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Motif requis';
                  }
                  return null;
                },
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
                      text: 'Rejeter',
                      onPressed: () {
                        if (reasonController.text.trim().isNotEmpty) {
                          Navigator.pop(context);
                          if (type == 'third_party') {
                            _processThirdPartyRequest(
                              request as ThirdPartyPaymentRequest, 
                              'rejected',
                              rejectionReason: reasonController.text.trim(),
                            );
                          } else {
                            _processBankTransferRequest(
                              request as BankTransferRequest, 
                              'rejected',
                              rejectionReason: reasonController.text.trim(),
                            );
                          }
                        }
                      },
                      backgroundColor: AppColors.error,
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

  
  void _processThirdPartyRequest(
  ThirdPartyPaymentRequest request, 
  String newStatus, {
  String? rejectionReason,
}) async {
  final provider = context.read<ThirdPartyPaymentProvider>();
  bool success = false;
  
  try {
    switch (newStatus) {
      case 'processing':
        // ⭐ NOUVELLE MÉTHODE: Commencer le traitement (débite client, crédite merchant)
        success = await provider.startProcessing(request.id, widget.merchant.accountNumber);
        break;
        
      case 'completed':
        // ⭐ NOUVELLE MÉTHODE: Terminer le paiement
        success = await provider.completePayment(request.id, widget.merchant.accountNumber);
        break;
        
      case 'rejected':
        // ⭐ NOUVELLE MÉTHODE: Rejeter avec remboursement automatique
        success = await provider.rejectPayment(
          request.id, 
          widget.merchant.accountNumber, 
          rejectionReason ?? 'Demande rejetée par le merchant'
        );
        break;
        
      case 'cancelled':
        // ⭐ NOUVELLE MÉTHODE: Annuler avec remboursement automatique
        success = await provider.cancelPayment(
          request.id, 
          widget.merchant.accountNumber, 
          rejectionReason ?? 'Demande annulée par le merchant'
        );
        break;
        
      default:
        _showErrorSnackBar('Action non supportée: $newStatus');
        return;
    }

    if (success) {
      // Actualiser le solde du merchant (car il a été crédité)
      await context.read<AuthProvider>().refreshUser();
      
      _showSuccessSnackBar(_getSuccessMessage(newStatus, 'paiement'));
      
      // Actualiser les données après action
      _refreshAllRequests();
    } else {
      _showErrorSnackBar(provider.errorMessage ?? 'Erreur lors du traitement');
    }
  } catch (e) {
    print('❌ Erreur _processThirdPartyRequest: $e');
    _showErrorSnackBar('Erreur: ${e.toString()}');
  }
}

/// Traiter une demande de virement bancaire avec les nouvelles méthodes
void _processBankTransferRequest(
  BankTransferRequest request, 
  String newStatus, {
  String? rejectionReason,
  String? bankReference,
  String? bankReceiptUrl,
}) async {
  final provider = context.read<BankTransferProvider>();
  bool success = false;
  
  try {
    switch (newStatus) {
      case 'processing':
        // ⭐ NOUVELLE MÉTHODE: Commencer le traitement (débite client, crédite merchant)
        success = await provider.startProcessing(request.id, widget.merchant.accountNumber);
        break;
        
      case 'completed':
        // ⭐ NOUVELLE MÉTHODE: Terminer le virement avec références bancaires
        success = await provider.completeTransfer(
          request.id, 
          widget.merchant.accountNumber,
          bankReference: bankReference,
          bankReceiptUrl: bankReceiptUrl,
        );
        break;
        
      case 'rejected':
        // ⭐ NOUVELLE MÉTHODE: Rejeter avec remboursement automatique
        success = await provider.rejectTransfer(
          request.id, 
          widget.merchant.accountNumber, 
          rejectionReason ?? 'Demande rejetée par le merchant'
        );
        break;
        
      case 'cancelled':
        // ⭐ NOUVELLE MÉTHODE: Annuler avec remboursement automatique
        success = await provider.cancelTransfer(
          request.id, 
          widget.merchant.accountNumber, 
          rejectionReason ?? 'Demande annulée par le merchant'
        );
        break;
        
      default:
        _showErrorSnackBar('Action non supportée: $newStatus');
        return;
    }

    if (success) {
      // Actualiser le solde du merchant (car il a été crédité)
      await context.read<AuthProvider>().refreshUser();
      
      _showSuccessSnackBar(_getSuccessMessage(newStatus, 'virement'));
      
      // Actualiser les données après action
      _refreshAllRequests();
    } else {
      _showErrorSnackBar(provider.errorMessage ?? 'Erreur lors du traitement');
    }
  } catch (e) {
    print('❌ Erreur _processBankTransferRequest: $e');
    _showErrorSnackBar('Erreur: ${e.toString()}');
  }
}

  String _generateMerchantNote(String status, String? reason) {
    switch (status) {
      case 'processing':
        return 'Traitement démarré par le merchant - solde client débité';
      case 'completed':
        return 'Opération terminée avec succès par le merchant';
      case 'rejected':
        return 'Demande rejetée par le merchant${reason != null ? ' - $reason' : ''}';
      case 'cancelled':
        return 'Traitement annulé par le merchant - solde client re-crédité${reason != null ? ' - $reason' : ''}';
      default:
        return 'Statut mis à jour par le merchant';
    }
  }

  String _getSuccessMessage(String status, String type) {
    switch (status) {
      case 'processing':
        return '🔄 Traitement démarré - Solde client débité';
      case 'completed':
        return '✅ $type terminé avec succès';
      case 'rejected':
        return '❌ Demande de $type rejetée';
      case 'cancelled':
        return '🔙 Traitement annulé - Solde client re-crédité';
      default:
        return 'Statut mis à jour';  
    }
  }

  Widget _buildThirdPartyRequestsTab(bool isTablet) {
    return Consumer<ThirdPartyPaymentProvider>(
      builder: (context, provider, child) {
        final requests = provider.paymentRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['assigned', 'processing'].contains(req.status))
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

  // Mise à jour de _buildBankTransferRequestsTab pour inclure les statuts 'assigned' et 'processing'
  Widget _buildBankTransferRequestsTab(bool isTablet) {
    return Consumer<BankTransferProvider>(
      builder: (context, provider, child) {
        final requests = provider.transferRequests
            .where((req) => req.merchantAccount == widget.merchant.accountNumber && 
                           ['assigned', 'processing'].contains(req.status))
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