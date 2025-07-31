import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/services/database_service.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/animated_button.dart';
import 'package:flutter/material.dart';

class CashTransactionDialog extends StatefulWidget {
  final String action;
  final String userAccount;
  final String amount;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final String? requestId;
  final Map<String, dynamic>? transactionData; // Données supplémentaires du QR

  const CashTransactionDialog({
    super.key,
    required this.action,
    required this.userAccount,
    required this.amount,
    required this.onComplete,
    required this.onCancel,
    this.requestId,
    this.transactionData,
  });

  @override
  _CashTransactionDialogState createState() => _CashTransactionDialogState();
}

class _CashTransactionDialogState extends State<CashTransactionDialog> {
  bool _isProcessing = false;
  final DatabaseService _dataService = DatabaseService();
  User? _user;
  String? _currentMerchantAccount;

  @override
  void initState() {
    super.initState();
    _fetchUser();
    _getCurrentMerchant();
  }

  Future<void> _fetchUser() async {
    final fetchedUser = await _dataService.getUserByAccountNumber(widget.userAccount);
    if (mounted) {
      setState(() {
        _user = fetchedUser;
      });
    }
  }

  Future<void> _getCurrentMerchant() async {
    // Récupérer le compte marchand du merchant connecté
    final currentUser = await _dataService.getCurrentUser();
    if (currentUser != null && currentUser.isTrustedCompany) {
      _currentMerchantAccount = currentUser.accountNumber;
    }
  }

  void _processTransaction() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      debugPrint('🔄 === DÉBUT PROCESSUS TRANSACTION ===');
      debugPrint('Action: ${widget.action}');
      debugPrint('Compte utilisateur: ${widget.userAccount}');
      debugPrint('Montant: ${widget.amount}');
      debugPrint('Request ID fourni: ${widget.requestId}');
      debugPrint('Données transaction: ${widget.transactionData}');
      debugPrint('Merchant account: $_currentMerchantAccount');
      
      // ⭐ EXTRACTION DU QR CODE
      String? qrCode = _extractQRCode();
      
      if (qrCode == null) {
        debugPrint('❌ Aucun QR code trouvé');
        _showErrorMessage(
          'QR code non trouvé dans les données de transaction.\n\n'
          'Assurez-vous de scanner un QR code valide généré par l\'application.'
        );
        return;
      }

      debugPrint('🎯 QR code extrait: $qrCode');

      // ⭐ VALIDATION DU MERCHANT
      if (_currentMerchantAccount == null) {
        debugPrint('❌ Merchant account non trouvé');
        _showErrorMessage(
          'Erreur d\'authentification marchand.\n\n'
          'Veuillez vous reconnecter en tant que marchand.'
        );
        return;
      }

      // ⭐ UTILISER LA NOUVELLE FONCTION POSTGRESQL
      debugPrint('🔄 Appel de la fonction PostgreSQL...');
      final result = await _dataService.processCashRequestQRScan(
        qrCode,
        _currentMerchantAccount!,
      );

      if (result == null) {
        debugPrint('❌ Aucun résultat de la fonction PostgreSQL');
        _showErrorMessage(
          'Erreur lors du traitement de la transaction.\n\n'
          'Veuillez vérifier votre connexion internet et réessayer.'
        );
        return;
      }

      debugPrint('📋 Résultat PostgreSQL: $result');

      // ⭐ VÉRIFIER LE SUCCÈS
      final success = result['success'] == true;
      
      if (success) {
        debugPrint('✅ Transaction complétée avec succès');
        
        // Extraire les informations de la réponse
        final amount = result['amount']?.toString() ?? widget.amount;
        final type = result['type'] ?? widget.action;
        final clientName = result['client_name'] ?? _user?.name ?? 'Client';
        
        _showSuccessMessage(
          amount: amount,
          type: type,
          clientName: clientName,
        );
        
        await Future.delayed(const Duration(milliseconds: 800));
        widget.onComplete();
      } else {
        debugPrint('❌ Échec de la transaction');
        final errorMessage = result['error'] ?? 'Erreur inconnue lors du traitement';
        _showErrorMessage(errorMessage);
      }
      
    } catch (e) {
      debugPrint('💥 Erreur critique dans _processTransaction: $e');
      _showErrorMessage('Erreur inattendue: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  /// ⭐ EXTRACTION DU QR CODE
  String? _extractQRCode() {
    // Priorité 1: QR code dans les données de transaction
    if (widget.transactionData != null) {
      final qrFromData = widget.transactionData!['qr'] ?? 
                        widget.transactionData!['qrCode'] ?? 
                        widget.transactionData!['qr_code'];
      if (qrFromData != null && qrFromData.toString().isNotEmpty) {
        debugPrint('📋 Utilisation du QR des données: $qrFromData');
        return qrFromData.toString();
      }
    }
    
    // Priorité 2: RequestId comme QR (pour compatibilité)
    if (widget.requestId != null && widget.requestId!.isNotEmpty) {
      debugPrint('📋 Utilisation du requestId comme QR: ${widget.requestId}');
      return widget.requestId;
    }
    
    debugPrint('❌ Aucun QR code trouvé dans les données');
    return null;
  }

  void _showSuccessMessage({
    required String amount,
    required String type,
    required String clientName,
  }) {
    final isWithdrawal = type.toLowerCase().contains('withdraw');
    final isDeposit = type.toLowerCase().contains('deposit');
    
    String message = isWithdrawal 
        ? 'Retrait de $amount FCFA effectué pour $clientName'
        : 'Dépôt de $amount FCFA reçu de $clientName';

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
              child: Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transaction réussie !',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showErrorMessage(String message) {
    debugPrint('🚨 Affichage erreur: $message');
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
              child: Icon(
                Icons.error_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    // Analyser l'action pour déterminer le type de transaction
    bool isWithdrawal = widget.action.toLowerCase().contains('withdraw');
    bool isDeposit = widget.action.toLowerCase().contains('deposit');
    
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
            // En-tête avec informations de la transaction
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: isTablet ? 20 : 18,
                          ),
                        ),
                        if (_getDisplayRequestId() != null)
                          Text(
                            'ID: ${_getDisplayRequestId()!}',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontFamily: 'monospace',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: AppTheme.spacingLg),

            // Détails de la transaction
            Container(
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Column(
                children: [
                  // Utilisateur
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

                  // Montant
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

                  // Informations supplémentaires du QR
                  if (widget.transactionData != null) ...[
                    SizedBox(height: AppTheme.spacingSm),
                    const Divider(),
                    SizedBox(height: AppTheme.spacingSm),
                    
                    if (widget.transactionData!['mid'] != null)
                      _buildInfoRow(
                        Icons.store_rounded,
                        'Merchant',
                        widget.transactionData!['mid'],
                        AppColors.primary,
                      ),
                    
                    if (widget.transactionData!['loc'] != null)
                      _buildInfoRow(
                        Icons.location_on_rounded,
                        'Localisation',
                        widget.transactionData!['loc'],
                        AppColors.textSecondary,
                      ),
                    
                    if (widget.transactionData!['exp'] != null)
                      _buildInfoRow(
                        Icons.schedule_rounded,
                        'Expiration',
                        _formatExpiration(widget.transactionData!['exp']),
                        AppColors.warning,
                      ),

                    // Afficher le QR code si disponible (pour debug)
                    if (widget.transactionData!['qr'] != null || widget.transactionData!['qrCode'] != null)
                      _buildInfoRow(
                        Icons.qr_code_rounded,
                        'QR Code',
                        '${(widget.transactionData!['qr'] ?? widget.transactionData!['qrCode']).toString().substring(0, 20)}...',
                        AppColors.textSecondary,
                      ),
                  ],
                ],
              ),
            ),
            SizedBox(height: AppTheme.spacingXl),

            // Actions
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
                    text: _isProcessing ? 'Traitement...' : 'Confirmer',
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

  Widget _buildInfoRow(IconData icon, String label, String value, Color iconColor) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacing2xs),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 16),
          SizedBox(width: AppTheme.spacingXs),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _getDisplayRequestId() {
    final requestId = widget.requestId ?? widget.transactionData?['requestId'];
    if (requestId != null && requestId.toString().length > 20) {
      return '${requestId.toString().substring(0, 20)}...';
    }
    return requestId?.toString();
  }

  String _formatExpiration(dynamic exp) {
    if (exp == null) return 'Aucune';
    
    try {
      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp as int);
      final now = DateTime.now();
      final difference = expirationTime.difference(now);
      
      if (difference.isNegative) {
        return 'Expiré';
      } else {
        final minutes = difference.inMinutes;
        final seconds = difference.inSeconds % 60;
        return '${minutes}min ${seconds}s';
      }
    } catch (e) {
      return 'Invalide';
    }
  }
}