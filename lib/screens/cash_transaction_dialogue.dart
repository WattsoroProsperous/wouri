import 'package:cash_management_app/services/database_service.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/animated_button.dart';
import 'package:flutter/material.dart';
import 'package:cash_management_app/models/data_model.dart';

class CashTransactionDialog extends StatefulWidget {
  final String action;
  final String userAccount;
  final String amount;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final String? requestId;

  const CashTransactionDialog({
    super.key,
    required this.action,
    required this.userAccount,
    required this.amount,
    required this.onComplete,
    required this.onCancel,
    this.requestId
  });

  @override
  _CashTransactionDialogState createState() => _CashTransactionDialogState();
}

class _CashTransactionDialogState extends State<CashTransactionDialog> {
  bool _isProcessing = false;
   final DatabaseService _dataService = DatabaseService();
   User? _user; // Variable d'état pour stocker l'utilisateur

  @override
  void initState() {
    super.initState();
    _fetchUser(); // Récupérer l'utilisateur au démarrage du widget
  }

  Future<void> _fetchUser() async {
    final fetchedUser = await _dataService.getUserByAccountNumber(widget.userAccount);
    if (mounted) { // Vérifier si le widget est toujours monté avant de mettre à jour l'état
      setState(() {
        _user = fetchedUser; // Stocker l'utilisateur récupéré dans la variable d'état
      });
    }
  }
  void _processTransaction() async {
    setState(() {
      _isProcessing = true;
    });

    String? requestId = widget.requestId;
    if (requestId == null) {
      List<String> parts = widget.action.split(':');
      if (parts.length >= 2) {
        requestId = parts[1];
      }
    }

    if (requestId != null) {
      bool success = await _dataService.completeCashTransaction(requestId);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Transaction réussie !'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          ),
        );
        widget.onComplete();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Échec de la transaction.'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          ),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible d\'extraire l\'ID de la demande du QR Code.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        ),
      );
    }

    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    // Analyser l'action pour déterminer le type de transaction
    bool isWithdrawal = widget.action.contains('WITHDRAWAL');
    bool isDeposit = widget.action.contains('DEPOSIT');
    
    String title = isWithdrawal ? 'Retrait Client' :
                   isDeposit ? 'Dépôt Client' : 'Transaction';
    
    IconData iconData = isWithdrawal 
        ? Icons.remove_circle_outline_rounded
        : Icons.add_circle_outline_rounded;

    Color actionColor = isWithdrawal 
        ? AppColors.accent 
        : AppColors.success;

   

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
      backgroundColor: AppColors.surface,
      child: Container(
        width: isTablet ? 400 : double.infinity,
        padding: EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [actionColor.withOpacity(0.2), actionColor.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              child: Row(
                children: [
                  Icon(iconData, color: actionColor, size: isTablet ? 28 : 24),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    title,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: isTablet ? 20 : 18,
                    ),
                  ),
                ],
              ),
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
                    children: [
                      Icon(Icons.person_rounded, color: AppColors.primary, size: isTablet ? 24 : 20),
                      SizedBox(width: AppTheme.spacingSm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _user?.name ?? 'Chargement...',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: isTablet ? 16 : 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              widget.userAccount,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: isTablet ? 12 : 10,
                                color: AppColors.textSecondary,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: AppTheme.spacingSm),
                  Row(
                    children: [
                      Icon(Icons.money_rounded, color: actionColor, size: isTablet ? 24 : 20),
                      SizedBox(width: AppTheme.spacingSm),
                      Text(
                        '${widget.amount} FCFA',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: isTablet ? 18 : 16,
                          color: actionColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: AppTheme.spacingXl),
            Row(
              children: [
                Expanded(
                  child: AnimatedButton(
                    text: 'Annuler',
                    onPressed: _isProcessing ? null : widget.onCancel,
                    backgroundColor: AppColors.textSecondary,
                  ),
                ),
                SizedBox(width: AppTheme.spacingMd),
                Expanded(
                  flex: 2,
                  child: AnimatedButton(
                    text: 'Confirmer',
                    onPressed: _isProcessing ? null : _processTransaction,
                    isLoading: _isProcessing,
                    backgroundColor: actionColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}