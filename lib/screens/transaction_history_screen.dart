import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/transaction_providers.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/glass_card.dart';
import 'package:cash_management_app/widgets/expiration_status.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_providers.dart';
import '../widgets/error_widget.dart';
import '../screens/qr_code_display_screen.dart';

class TransactionHistoryScreen extends StatefulWidget {
  final User? user;
  
  const TransactionHistoryScreen({super.key, this.user});

  @override
  _TransactionHistoryScreenState createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  String _selectedFilter = 'all'; // all, cash, third_party, bank_transfer, transactions

  @override
  void initState() {
    super.initState();
    
    if (widget.user != null) {
      // Charger les données si pas déjà fait
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadAllData();
      });
    }
  }

  Future<void> _loadAllData() async {
    final transactionsProvider = context.read<TransactionsProvider>();
    final cashRequestsProvider = context.read<CashRequestsProvider>();
    final thirdPartyProvider = context.read<ThirdPartyPaymentProvider>();
    final bankTransferProvider = context.read<BankTransferProvider>();
    
    await Future.wait([
      transactionsProvider.loadTransactions(widget.user!.accountNumber),
      cashRequestsProvider.loadCashRequests(userAccount: widget.user!.accountNumber),
      thirdPartyProvider.loadThirdPartyPaymentRequests(userAccount: widget.user!.accountNumber),
      bankTransferProvider.loadBankTransferRequests(userAccount: widget.user!.accountNumber),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Historique des Transactions'),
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
            icon: Icon(Icons.filter_list_rounded, color: AppColors.primary),
            onPressed: () => _showFilterDialog(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: Consumer4<TransactionsProvider, CashRequestsProvider, ThirdPartyPaymentProvider, BankTransferProvider>(
          builder: (context, transactionsProvider, cashRequestsProvider, thirdPartyProvider, bankTransferProvider, child) {
            
            if (transactionsProvider.isLoading || cashRequestsProvider.isLoading || 
                thirdPartyProvider.isLoading || bankTransferProvider.isLoading) {
              return Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              );
            }

            if (transactionsProvider.errorMessage != null) {
              return ErrorDisplayWidget(
                error: transactionsProvider.errorMessage!,
                onRetry: () => _refreshData(),
              );
            }

            final transactions = transactionsProvider.transactions;
            final cashRequests = cashRequestsProvider.cashRequests;
            final thirdPartyRequests = thirdPartyProvider.paymentRequests;
            final bankTransferRequests = bankTransferProvider.transferRequests;

            final filteredItems = _getFilteredItems(
              transactions, 
              cashRequests, 
              thirdPartyRequests, 
              bankTransferRequests
            );

            if (filteredItems.isEmpty) {
              return _buildEmptyState();
            }

            return SingleChildScrollView(
              padding: EdgeInsets.all(AppTheme.spacingLg),
              child: Column(
                children: [
                  _buildFilterChips(),
                  SizedBox(height: AppTheme.spacingLg),
                  _buildStatsSummary(transactions, cashRequests, thirdPartyRequests, bankTransferRequests),
                  SizedBox(height: AppTheme.spacingLg),
                  _buildTransactionsList(filteredItems),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _refreshData() async {
    if (widget.user != null) {
      await _loadAllData();
    }
  }

  Widget _buildFilterChips() {
    final filters = [
      {'key': 'all', 'label': 'Tout', 'icon': Icons.all_inclusive_rounded},
      {'key': 'cash', 'label': 'Cash', 'icon': Icons.money_rounded},
      {'key': 'third_party', 'label': 'Paiements Tiers', 'icon': Icons.payment_rounded},
      {'key': 'bank_transfer', 'label': 'Virements', 'icon': Icons.account_balance_rounded},
      {'key': 'transactions', 'label': 'Transferts', 'icon': Icons.swap_horiz_rounded},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = _selectedFilter == filter['key'];
          
          return Container(
            margin: EdgeInsets.only(right: AppTheme.spacingSm),
            child: GestureDetector(
              onTap: () => setState(() => _selectedFilter = filter['key'] as String),
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingMd,
                  vertical: AppTheme.spacingXs,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : AppColors.textTertiary.withOpacity(0.3),
                  ),
                  boxShadow: isSelected ? AppTheme.shadowSm : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      filter['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : AppColors.textSecondary,
                    ),
                    SizedBox(width: AppTheme.spacingXs),
                    Text(
                      filter['label'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected ? Colors.white : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatsSummary(
    List<Transaction> transactions, 
    List<CashRequest> cashRequests,
    List<ThirdPartyPaymentRequest> thirdPartyRequests,
    List<BankTransferRequest> bankTransferRequests,
  ) {
    final totalItems = transactions.length + cashRequests.length + 
                     thirdPartyRequests.length + bankTransferRequests.length;
    
    final completedItems = transactions.where((t) => t.status == 'completed').length +
                          cashRequests.where((c) => c.status == 'completed').length +
                          thirdPartyRequests.where((t) => t.status == 'completed').length +
                          bankTransferRequests.where((b) => b.status == 'completed').length;
    
    final pendingItems = transactions.where((t) => t.status == 'pending').length +
                        cashRequests.where((c) => ['pending', 'matched', 'validated', 'qr_generated'].contains(c.status)).length +
                        thirdPartyRequests.where((t) => ['pending', 'assigned', 'processing'].contains(t.status)).length +
                        bankTransferRequests.where((b) => ['pending', 'assigned', 'processing'].contains(b.status)).length;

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
                    colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.analytics_rounded, color: AppColors.primary, size: 20),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Résumé des Transactions',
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
                child: _buildSummaryItem('Total', totalItems, AppColors.primary),
              ),
              Expanded(
                child: _buildSummaryItem('Terminées', completedItems, AppColors.success),
              ),
              Expanded(
                child: _buildSummaryItem('En cours', pendingItems, AppColors.warning),
              ),
            ],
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

  Widget _buildTransactionsList(List<dynamic> items) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, color: AppColors.primary, size: 24),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Historique (${items.length})',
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
            itemCount: items.length,
            separatorBuilder: (context, index) => Divider(
              color: AppColors.textTertiary.withOpacity(0.2),
              height: AppTheme.spacingLg,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              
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
    final isOutgoing = widget.user != null && transaction.fromAccount == widget.user!.accountNumber;
    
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
              if (transaction.referenceType != null)
                Text(
                  'Type: ${_getTransactionTypeLabel(transaction.transactionType)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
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
    final isUserRequest = widget.user != null && request.userAccount == widget.user!.accountNumber;
    
    return GestureDetector(
      onTap: () => _onCashRequestTap(request),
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
                  '${isWithdrawal ? 'Retrait' : 'Dépôt'} chez ${request.merchantName ?? 'Merchant'}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  _formatDateTime(request.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (request.adjustedAmount != null)
                  Text(
                    'Montant ajusté: ${request.adjustedAmount!.toStringAsFixed(0)} FCFA',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                if (['validated', 'qr_generated'].contains(request.status)) ...[
                  SizedBox(height: 4),
                  ExpirationStatusWidget(
                    request: request,
                    showDetails: false,
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isWithdrawal && isUserRequest ? '-' : '+'}${request.finalAmount.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: isWithdrawal ? AppColors.accent : AppColors.success,
                ),
              ),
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
          if ((request.status == 'validated' || request.status == 'qr_generated') && 
              request.qrCode != null && isUserRequest)
            Container(
              margin: EdgeInsets.only(left: AppTheme.spacingXs),
              child: Icon(
                Icons.qr_code_rounded,
                color: AppColors.primary,
                size: 16,
              ),
            ),
        ],
      ),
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

  Widget _buildEmptyState() {
    return Center(
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history_rounded, size: 64, color: AppColors.textSecondary),
            SizedBox(height: AppTheme.spacingMd),
            Text(
              'Aucune transaction',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              'Vos transactions apparaîtront ici',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onCashRequestTap(CashRequest request) {
    // Si c'est un QR code prêt pour l'utilisateur, l'afficher
    if ((request.status == 'validated' || request.status == 'qr_generated') && 
        request.qrCode != null && 
        widget.user != null &&
        request.userAccount == widget.user!.accountNumber) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => QRDisplayScreen(
            request: request,
            user: widget.user!,
          ),
        ),
      );
    }
  }

  List<dynamic> _getFilteredItems(
    List<Transaction> transactions, 
    List<CashRequest> cashRequests,
    List<ThirdPartyPaymentRequest> thirdPartyRequests,
    List<BankTransferRequest> bankTransferRequests,
  ) {
    List<dynamic> allItems = [];

    switch (_selectedFilter) {
      case 'cash':
        allItems.addAll(cashRequests);
        break;
      case 'third_party':
        allItems.addAll(thirdPartyRequests);
        break;
      case 'bank_transfer':
        allItems.addAll(bankTransferRequests);
        break;
      case 'transactions':
        allItems.addAll(transactions);
        break;
      default: // 'all'
        allItems.addAll(transactions);
        allItems.addAll(cashRequests);
        allItems.addAll(thirdPartyRequests);
        allItems.addAll(bankTransferRequests);
    }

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

    return allItems;
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.filter_list_rounded, color: AppColors.primary),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Filtrer les transactions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingLg),
              
              _buildFilterOption('all', 'Toutes les transactions', Icons.all_inclusive_rounded),
              _buildFilterOption('cash', 'Transactions en cash', Icons.money_rounded),
              _buildFilterOption('third_party', 'Paiements tiers', Icons.payment_rounded),
              _buildFilterOption('bank_transfer', 'Virements bancaires', Icons.account_balance_rounded),
              _buildFilterOption('transactions', 'Transferts internes', Icons.swap_horiz_rounded),
              
              SizedBox(height: AppTheme.spacingLg),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text('Annuler'),
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        ),
                      ),
                      child: Text('Appliquer', style: TextStyle(color: Colors.white)),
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

  Widget _buildFilterOption(String value, String title, IconData icon) {
    return RadioListTile<String>(
      value: value,
      groupValue: _selectedFilter,
      onChanged: (value) => setState(() => _selectedFilter = value!),
      title: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 20),
          SizedBox(width: AppTheme.spacingSm),
          Text(title),
        ],
      ),
      activeColor: AppColors.primary,
    );
  }

  // Méthodes de mapping des statuts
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
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}