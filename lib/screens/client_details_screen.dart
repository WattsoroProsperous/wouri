import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/expiration_status.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class ClientDetailsScreen extends StatefulWidget {
  final User client;
  final User merchant;
  
  const ClientDetailsScreen({
    super.key,
    required this.client,
    required this.merchant,
  });

  @override
  State<ClientDetailsScreen> createState() => _ClientDetailsScreenState();
}

class _ClientDetailsScreenState extends State<ClientDetailsScreen> {
  List<Transaction> _clientTransactions = [];
  List<CashRequest> _clientCashRequests = [];
  List<ThirdPartyPaymentRequest> _clientThirdPartyRequests = [];
  List<BankTransferRequest> _clientBankTransferRequests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadClientData();
  }

  Future<void> _loadClientData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final authProvider = context.read<AuthProvider>();
      final databaseService = await authProvider.databaseService;
      
      // Charger toutes les données du client en parallèle
      final results = await Future.wait([
        databaseService.getTransactionsForUser(widget.client.accountNumber),
        databaseService.getCashRequests(userAccount: widget.client.accountNumber),
        databaseService.getThirdPartyPaymentRequests(userAccount: widget.client.accountNumber),
        databaseService.getBankTransferRequests(userAccount: widget.client.accountNumber),
      ]);
      
      _clientTransactions = results[0] as List<Transaction>;
      _clientCashRequests = results[1] as List<CashRequest>;
      _clientThirdPartyRequests = results[2] as List<ThirdPartyPaymentRequest>;
      _clientBankTransferRequests = results[3] as List<BankTransferRequest>;
      
      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur chargement données client: $e');
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Erreur lors du chargement des données');
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Détails Client'),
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
        actions: [
          IconButton(
            icon: Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.success.withOpacity(0.1), AppColors.success.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(Icons.share_rounded, color: AppColors.success, size: 20),
            ),
            onPressed: () => _shareClientInfo(),
          ),
          IconButton(
            icon: Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.error.withOpacity(0.1), AppColors.error.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(Icons.picture_as_pdf_rounded, color: AppColors.error, size: 20),
            ),
            onPressed: () => _exportToPDF(),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadClientData,
              color: AppColors.primary,
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppTheme.spacingLg),
                physics: AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildClientHeader(isTablet),
                    SizedBox(height: AppTheme.spacingXl),
                    _buildTransactionsSummary(isTablet),
                    SizedBox(height: AppTheme.spacingXl),
                    _buildTransactionsByType(isTablet),
                    SizedBox(height: AppTheme.spacingXl),
                    _buildAllTransactionsList(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildClientHeader(bool isTablet) {
    final isDebtor = widget.client.balance < 0;
    final isCreditor = widget.client.balance > 0;
    final statusColor = isDebtor ? AppColors.error : isCreditor ? AppColors.success : AppColors.textSecondary;

    return GlassCard(
      child: Column(
        children: [
          Container(
            width: isTablet ? 100 : 80,
            height: isTablet ? 100 : 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor.withOpacity(0.2), statusColor.withOpacity(0.1)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            child: Icon(
              Icons.person_rounded,
              size: isTablet ? 50 : 40,
              color: statusColor,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            widget.client.name,
            style: TextStyle(
              fontSize: isTablet ? 24 : 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingXs),
          Container(
            padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            ),
            child: Text(
              isDebtor ? '📉 Client Débiteur' : isCreditor ? '📈 Client Créditeur' : '⚖️ Client Neutre',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: statusColor,
              ),
            ),
          ),
          SizedBox(height: AppTheme.spacingLg),
          
          // Solde principal
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppTheme.spacingLg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [statusColor, statusColor.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Column(
              children: [
                Text(
                  'Solde actuel',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: isTablet ? 16 : 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: AppTheme.spacingXs),
                Text(
                  '${widget.client.balance.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTablet ? 32 : 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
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
                _buildDetailRow('Numéro de compte:', widget.client.accountNumber, isMonospace: true),
                _buildDetailRow('Email:', widget.client.email),
                _buildDetailRow('Zone:', widget.client.location),
                _buildDetailRow('Type:', widget.client.isTrustedCompany ? 'Marchand' : 'Client particulier'),
                if (widget.client.phone != null)
                  _buildDetailRow('Téléphone:', widget.client.phone!),
                if (widget.client.bankName != null)
                  _buildDetailRow('Banque:', widget.client.bankName!),
                _buildDetailRow('Membre depuis:', _formatDate(widget.client.createdAt)),
                _buildDetailRow('Profil complété:', widget.client.profileCompleted ? 'Oui' : 'Non'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsSummary(bool isTablet) {
    final totalTransactions = _clientTransactions.length + _clientCashRequests.length +
                             _clientThirdPartyRequests.length + _clientBankTransferRequests.length;
    
    final completedTransactions = _clientTransactions.where((t) => t.status == 'completed').length +
                                 _clientCashRequests.where((c) => c.status == 'completed').length +
                                 _clientThirdPartyRequests.where((t) => t.status == 'completed').length +
                                 _clientBankTransferRequests.where((b) => b.status == 'completed').length;
    
    final pendingTransactions = _clientTransactions.where((t) => t.status == 'pending').length +
                               _clientCashRequests.where((c) => ['pending', 'matched', 'validated', 'qr_generated'].contains(c.status)).length +
                               _clientThirdPartyRequests.where((t) => ['pending', 'assigned', 'processing'].contains(t.status)).length +
                               _clientBankTransferRequests.where((b) => ['pending', 'assigned', 'processing'].contains(b.status)).length;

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
                    colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.analytics_rounded, color: AppColors.primary, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Résumé des Transactions',
                style: TextStyle(
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingLg),
          
          Row(
            children: [
              Expanded(
                child: _buildSummaryItem('Total', totalTransactions, AppColors.primary),
              ),
              Expanded(
                child: _buildSummaryItem('Terminées', completedTransactions, AppColors.success),
              ),
              Expanded(
                child: _buildSummaryItem('En cours', pendingTransactions, AppColors.warning),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsByType(bool isTablet) {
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
                    colors: [AppColors.info.withOpacity(0.2), AppColors.info.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.category_rounded, color: AppColors.info, size: 20),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Répartition par Type',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingLg),
          
          Row(
            children: [
              Expanded(
                child: _buildTypeItem('Cash', _clientCashRequests.length, AppColors.success, Icons.money_rounded),
              ),
              Expanded(
                child: _buildTypeItem('Paiements Tiers', _clientThirdPartyRequests.length, AppColors.warning, Icons.payment_rounded),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          Row(
            children: [
              Expanded(
                child: _buildTypeItem('Virements', _clientBankTransferRequests.length, AppColors.info, Icons.account_balance_rounded),
              ),
              Expanded(
                child: _buildTypeItem('Transferts', _clientTransactions.length, AppColors.accent, Icons.swap_horiz_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeItem(String label, int count, Color color, IconData icon) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs),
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
            label,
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

  Widget _buildSummaryItem(String label, int count, Color color) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        children: [
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllTransactionsList() {
    // Combiner toutes les transactions
    final allItems = <dynamic>[];
    allItems.addAll(_clientTransactions);
    allItems.addAll(_clientCashRequests);
    allItems.addAll(_clientThirdPartyRequests);
    allItems.addAll(_clientBankTransferRequests);

    // Trier par date (plus récent en premier)
    allItems.sort((a, b) {
      DateTime dateA;
      DateTime dateB;
      
      if (a is Transaction) {
        dateA = a.createdAt;
      } else if (a is CashRequest) {
        dateA = a.createdAt;
      } else if (a is ThirdPartyPaymentRequest) {
        dateA = a.createdAt;
      } else if (a is BankTransferRequest) {
        dateA = a.createdAt;
      } else {
        dateA = DateTime.now();
      }
      
      if (b is Transaction) {
        dateB = b.createdAt;
      } else if (b is CashRequest) {
        dateB = b.createdAt;
      } else if (b is ThirdPartyPaymentRequest) {
        dateB = b.createdAt;
      } else if (b is BankTransferRequest) {
        dateB = b.createdAt;
      } else {
        dateB = DateTime.now();
      }
      
      return dateB.compareTo(dateA);
    });

    if (allItems.isEmpty) {
      return GlassCard(
        child: Column(
          children: [
            Icon(Icons.history_rounded, size: 64, color: AppColors.textSecondary),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Aucune transaction',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Les transactions de ce client apparaîtront ici',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, color: AppColors.primary, size: 24),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Historique Complet (${allItems.length})',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingLg),
          
          ListView.separated(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: allItems.length,
            separatorBuilder: (context, index) => Divider(
              color: AppColors.textTertiary.withOpacity(0.2),
              height: AppTheme.spacingLg,
            ),
            itemBuilder: (context, index) {
              final item = allItems[index];
              
              if (item is Transaction) {
                return _buildTransactionTile(item);
              } else if (item is CashRequest) {
                return _buildCashRequestTile(item);
              } else if (item is ThirdPartyPaymentRequest) {
                return _buildThirdPartyRequestTile(item);
              } else if (item is BankTransferRequest) {
                return _buildBankTransferTile(item);
              }
              
              return SizedBox.shrink();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(Transaction transaction) {
    final isOutgoing = transaction.fromAccount == widget.client.accountNumber;
    
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: (isOutgoing ? AppColors.accent : AppColors.success).withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            isOutgoing ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            color: isOutgoing ? AppColors.accent : AppColors.success,
            size: 20,
          ),
        ),
        SizedBox(width: AppTheme.spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.description ?? 'Transaction',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                _formatDateTime(transaction.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              if (transaction.transactionType != null)
                Text(
                  _getTransactionTypeLabel(transaction.transactionType),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.info,
                    fontStyle: FontStyle.italic,
                  ),
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${isOutgoing ? '-' : '+'}${transaction.amount.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isOutgoing ? AppColors.accent : AppColors.success,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
              decoration: BoxDecoration(
                color: _getStatusColor(transaction.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                _getStatusLabel(transaction.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getStatusColor(transaction.status),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCashRequestTile(CashRequest request) {
    final isWithdrawal = request.type == 'withdrawal';
    
    return Row(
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
                '${isWithdrawal ? 'Retrait' : 'Dépôt'} chez ${request.merchantName ?? 'Merchant'}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 2),
              Text(
                _formatDateTime(request.createdAt),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              
              // Widget d'expiration pour les demandes avec QR
              if (['validated', 'qr_generated'].contains(request.status)) ...[
                SizedBox(height: 4),
                ExpirationStatusWidget(
                  request: request, 
                  showDetails: true,
                ),
              ],
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${isWithdrawal ? '-' : '+'}${(request.adjustedAmount ?? request.amount).toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isWithdrawal ? AppColors.accent : AppColors.success,
              ),
            ),
            SizedBox(height: 2),
            Container(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
              decoration: BoxDecoration(
                color: _getCashRequestStatusColor(request.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                _getCashRequestStatusText(request.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getCashRequestStatusColor(request.status),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildThirdPartyRequestTile(ThirdPartyPaymentRequest request) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: AppColors.warning.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            Icons.payment_rounded,
            color: AppColors.warning,
            size: 20,
          ),
        ),
        SizedBox(width: AppTheme.spacingMd),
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
                request.description,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                _formatDateTime(request.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '-${request.amount.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
              decoration: BoxDecoration(
                color: _getThirdPartyStatusColor(request.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                _getThirdPartyStatusText(request.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getThirdPartyStatusColor(request.status),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBankTransferTile(BankTransferRequest request) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: AppColors.info.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            Icons.account_balance_rounded,
            color: AppColors.info,
            size: 20,
          ),
        ),
        SizedBox(width: AppTheme.spacingMd),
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
                '****${request.bankAccountNumber.substring(request.bankAccountNumber.length - 4)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontFamily: 'monospace',
                ),
              ),
              Text(
                _formatDateTime(request.createdAt),
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '-${request.totalAmount.toStringAsFixed(0)} FCFA',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            if (request.fees > 0)
              Text(
                'Frais: ${request.fees.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textSecondary,
                ),
              ),
            Container(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
              decoration: BoxDecoration(
                color: _getBankTransferStatusColor(request.status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Text(
                _getBankTransferStatusText(request.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _getBankTransferStatusColor(request.status),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String? value, {bool isMonospace = false}) {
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
          Flexible(
            child: Text(
              value ?? 'Non définie',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontFamily: isMonospace ? 'monospace' : null,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  // Méthodes utilitaires pour les statuts et couleurs
  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'failed':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return 'Terminé';
      case 'pending':
        return 'En cours';
      case 'failed':
        return 'Échoué';
      case 'cancelled':
        return 'Annulé';
      default:
        return status;
    }
  }

  Color _getCashRequestStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppColors.success;
      case 'validated':
      case 'qr_generated':
        return AppColors.primary;
      case 'matched':
      case 'pending':
        return AppColors.warning;
      case 'rejected':
      case 'cancelled':
      case 'expired':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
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

  Color _getThirdPartyStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppColors.success;
      case 'processing':
        return AppColors.info;
      case 'pending':
      case 'assigned':
        return AppColors.warning;
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getThirdPartyStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'Terminé';
      case 'processing':
        return 'En traitement';
      case 'assigned':
        return 'Assigné';
      case 'pending':
        return 'En attente';
      case 'rejected':
        return 'Rejeté';
      case 'cancelled':
        return 'Annulé';
      default:
        return status;
    }
  }

  Color _getBankTransferStatusColor(String status) {
    switch (status) {
      case 'completed':
        return AppColors.success;
      case 'processing':
        return AppColors.info;
      case 'pending':
      case 'assigned':
        return AppColors.warning;
      case 'rejected':
      case 'cancelled':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getBankTransferStatusText(String status) {
    switch (status) {
      case 'completed':
        return 'Terminé';
      case 'processing':
        return 'En traitement';
      case 'assigned':
        return 'Assigné';
      case 'pending':
        return 'En attente';
      case 'rejected':
        return 'Rejeté';
      case 'cancelled':
        return 'Annulé';
      default:
        return status;
    }
  }

  String _getTransactionTypeLabel(String transactionType) {
    switch (transactionType) {
      case 'cash_deposit':
        return 'Dépôt cash';
      case 'cash_withdrawal':
        return 'Retrait cash';
      case 'third_party_payment':
        return 'Paiement tiers';
      case 'bank_transfer':
        return 'Virement bancaire';
      case 'internal_transfer':
        return 'Transfert interne';
      case 'fee':
        return 'Frais';
      default:
        return transactionType;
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

  String _formatDate(DateTime date) {
    final String day = date.day.toString().padLeft(2, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String year = date.year.toString();
    return '$day/$month/$year';
  }

  void _shareClientInfo() {
    final totalTransactions = _clientTransactions.length + _clientCashRequests.length +
                             _clientThirdPartyRequests.length + _clientBankTransferRequests.length;
    
    final message = '''
🏪 ${widget.merchant.name}
👤 Client: ${widget.client.name}
💰 Solde: ${widget.client.balance.toStringAsFixed(0)} FCFA
📞 Compte: ${widget.client.accountNumber}
📍 Zone: ${widget.client.location}
📊 Transactions: $totalTransactions au total
📅 Généré le ${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year}
    '''.trim();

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
                child: Icon(Icons.message_outlined, size: 48, color: AppColors.success),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Partager via WhatsApp',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Container(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              SizedBox(height: AppTheme.spacingLg),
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
                      text: 'Partager',
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Informations copiées! Vous pouvez les coller dans WhatsApp.'),
                            backgroundColor: AppColors.success,
                          ),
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

  void _exportToPDF() {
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
                    colors: [AppColors.error.withOpacity(0.2), AppColors.error.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(Icons.picture_as_pdf_rounded, size: 48, color: AppColors.error),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Export PDF réussi !',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Rapport détaillé des transactions de ${widget.client.name} généré avec succès',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingLg),
              AnimatedButton(
                text: 'Parfait !',
                onPressed: () => Navigator.pop(context),
                backgroundColor: AppColors.error,
                width: double.infinity,
              ),
            ],
          ),
        ),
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