import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/glass_card.dart';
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
  String _selectedFilter = 'all'; // all, cash, payment, transfer

  @override
  void initState() {
    super.initState();
    
    if (widget.user != null) {
      // Charger les données si pas déjà fait
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final transactionsProvider = context.read<TransactionsProvider>();
        final cashRequestsProvider = context.read<CashRequestsProvider>();
        
        if (transactionsProvider.transactions.isEmpty) {
          transactionsProvider.loadTransactions(widget.user!.accountNumber);
        }
        
        if (cashRequestsProvider.cashRequests.isEmpty) {
          cashRequestsProvider.loadCashRequests(userAccount: widget.user!.accountNumber);
        }
      });
    }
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
        child: Consumer2<TransactionsProvider, CashRequestsProvider>(
          builder: (context, transactionsProvider, cashRequestsProvider, child) {
            
            if (transactionsProvider.isLoading || cashRequestsProvider.isLoading) {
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
            final cashRequests = widget.user != null
              ? cashRequestsProvider.cashRequests.where((req) => 
                  req.userAccount == widget.user!.accountNumber ||
                  req.merchantId == widget.user!.accountNumber
                ).toList()
              : cashRequestsProvider.cashRequests;

            final filteredItems = _getFilteredItems(transactions, cashRequests);

            if (filteredItems.isEmpty) {
              return _buildEmptyState();
            }

            return SingleChildScrollView(
              padding: EdgeInsets.all(AppTheme.spacingLg),
              child: Column(
                children: [
                  _buildFilterChips(),
                  SizedBox(height: AppTheme.spacingLg),
                  _buildStatsSummary(transactions, cashRequests),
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
      final transactionsProvider = context.read<TransactionsProvider>();
      final cashRequestsProvider = context.read<CashRequestsProvider>();
      
      await Future.wait([
        transactionsProvider.loadTransactions(widget.user!.accountNumber),
        cashRequestsProvider.loadCashRequests(userAccount: widget.user!.accountNumber),
      ]);
    }
  }

  Widget _buildFilterChips() {
    final filters = [
      {'key': 'all', 'label': 'Tout', 'icon': Icons.all_inclusive_rounded},
      {'key': 'cash', 'label': 'Cash', 'icon': Icons.money_rounded},
      {'key': 'payment', 'label': 'Paiements', 'icon': Icons.payment_rounded},
      {'key': 'transfer', 'label': 'Virements', 'icon': Icons.account_balance_rounded},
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

  Widget _buildStatsSummary(List<Transaction> transactions, List<CashRequest> cashRequests) {
    final totalTransactions = transactions.length + cashRequests.length;
    final completedTransactions = transactions.where((t) => t.status.toLowerCase() == 'completed' || t.status.toLowerCase() == 'terminé').length +
                                  cashRequests.where((c) => c.status == 'completed').length;
    final pendingTransactions = totalTransactions - completedTransactions;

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
              } else {
                return _buildCashRequestTile(item as CashRequest);
              }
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
                transaction.description,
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
                transaction.status,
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
          builder: (context) => QRCodeDisplayScreen(
            request: request,
            user: widget.user!,
          ),
        ),
      );
    }
  }

  List<dynamic> _getFilteredItems(List<Transaction> transactions, List<CashRequest> cashRequests) {
    List<dynamic> allItems = [];

    switch (_selectedFilter) {
      case 'cash':
        allItems.addAll(cashRequests);
        break;
      case 'payment':
        allItems.addAll(transactions.where((t) => t.type == 'payment'));
        break;
      case 'transfer':
        allItems.addAll(transactions.where((t) => t.type.contains('transfer')));
        break;
      default: // 'all'
        allItems.addAll(transactions);
        allItems.addAll(cashRequests);
    }

    // Trier par date (plus récent en premier)
    allItems.sort((a, b) {
      final dateA = a is Transaction ? a.createdAt : (a as CashRequest).createdAt;
      final dateB = b is Transaction ? b.createdAt : (b as CashRequest).createdAt;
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
              _buildFilterOption('payment', 'Paiements', Icons.payment_rounded),
              _buildFilterOption('transfer', 'Virements bancaires', Icons.account_balance_rounded),
              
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

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'terminé':
      case 'completed':
        return AppColors.success;
      case 'en cours':
      case 'pending':
        return AppColors.warning;
      case 'rejeté':
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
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
      default:
        return status;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }
}