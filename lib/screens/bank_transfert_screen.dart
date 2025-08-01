import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_constants.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/animated_button.dart';

class BankTransferScreen extends StatefulWidget {
  final User user;
  const BankTransferScreen({super.key, required this.user});
  @override
  State<BankTransferScreen> createState() => _BankTransferScreenState();
}

class _BankTransferScreenState extends State<BankTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _accountHolderController = TextEditingController();
  final _bankAccountController = TextEditingController();
  final Uuid _uuid = const Uuid();
  String _selectedBank = '';
  bool _isLoading = false;
  
  final List<Map<String, dynamic>> _banks = [
    {'name': 'Banque Atlantique', 'code': 'BA', 'color': AppColors.primary},
    {'name': 'Ecobank', 'code': 'ECO', 'color': AppColors.emerald},
    {'name': 'UBA', 'code': 'UBA', 'color': AppColors.accent},
    {'name': 'Société Générale', 'code': 'SG', 'color': AppColors.success},
    {'name': 'BICICI', 'code': 'BIC', 'color': AppColors.lavender},
  ];

  @override
  void initState() {
    super.initState();
    // Pré-remplir avec les données du profil utilisateur
    _accountHolderController.text = widget.user.name;
    if (widget.user.bankAccountNumber != null) {
      _bankAccountController.text = widget.user.bankAccountNumber!;
    }
    if (widget.user.bankName != null) {
      _selectedBank = widget.user.bankName!;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _accountHolderController.dispose();
    _bankAccountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Demande de Virement'),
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
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildHeaderCard(isTablet),
              SizedBox(height: AppTheme.spacingXl),
              _buildBalanceCard(isTablet),
              SizedBox(height: AppTheme.spacingLg),
              _buildBankSelection(isTablet),
              SizedBox(height: AppTheme.spacingLg),
              _buildAccountInfoSection(isTablet),
              SizedBox(height: AppTheme.spacingLg),
              _buildAmountSection(isTablet),
              SizedBox(height: AppTheme.spacingXl),
              _buildSubmitButton(isTablet),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(bool isTablet) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isTablet ? AppTheme.spacingXl : AppTheme.spacingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.sky, AppColors.sky.withOpacity(0.8)],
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
              Icons.account_balance_rounded,
              size: isTablet ? 56 : 48,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Virement Bancaire',
            style: TextStyle(
              fontSize: isTablet ? 24 : 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            'Transférez vos fonds vers votre compte bancaire personnel',
            style: TextStyle(
              fontSize: isTablet ? 16 : 14,
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard(bool isTablet) {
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
                      'Votre solde disponible',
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
              if (currentUser.balance < 1000)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    'Solde faible',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warning,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBankSelection(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Banque de destination',
            style: TextStyle(
              fontSize: isTablet ? 20 : 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: isTablet ? 2 : 1,
              childAspectRatio: 3,
              crossAxisSpacing: AppTheme.spacingSm,
              mainAxisSpacing: AppTheme.spacingSm,
            ),
            itemCount: _banks.length,
            itemBuilder: (context, index) => _buildBankCard(_banks[index]),
          ),
        ],
      ),
    );
  }

  Widget _buildBankCard(Map<String, dynamic> bank) {
    final isSelected = _selectedBank == bank['name'];
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedBank = bank['name'];
        });
      },
      child: Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected 
              ? [bank['color'].withOpacity(0.2), bank['color'].withOpacity(0.1)]
              : [AppColors.textTertiary.withOpacity(0.05), AppColors.textTertiary.withOpacity(0.02)],
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: isSelected ? bank['color'] : AppColors.textTertiary.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: bank['color'].withOpacity(0.2),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ] : null,
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                color: bank['color'].withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Icon(Icons.account_balance, color: bank['color'], size: 20),
            ),
            SizedBox(width: AppTheme.spacingSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    bank['name'],
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isSelected ? bank['color'] : AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    bank['code'],
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected) Icon(Icons.check_circle_rounded, color: bank['color'], size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountInfoSection(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informations du compte destinataire',
            style: TextStyle(
              fontSize: isTablet ? 20 : 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _accountHolderController,
            decoration: InputDecoration(
              labelText: 'Nom du titulaire du compte',
              prefixIcon: Icon(Icons.person_rounded, color: AppColors.sky),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surfaceVariant,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nom du titulaire requis';
              }
              return null;
            },
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _bankAccountController,
            decoration: InputDecoration(
              labelText: 'Numéro de compte bancaire',
              prefixIcon: Icon(Icons.account_balance_rounded, color: AppColors.sky),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surfaceVariant,
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Numéro de compte requis';
              }
              if (value.trim().length < 10) {
                return 'Numéro de compte trop court';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAmountSection(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Montant à virer',
            style: TextStyle(
              fontSize: isTablet ? 20 : 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Montant (FCFA)',
              prefixIcon: Icon(Icons.money_rounded, color: AppColors.success),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surfaceVariant,
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Veuillez saisir un montant';
              }
              final amount = double.tryParse(value);
              if (amount == null || amount <= 0) {
                return 'Montant invalide';
              }
              final totalAmount = amount + AppConstants.defaultBankTransferFee;
              if (totalAmount > widget.user.balance) {
                return 'Solde insuffisant (frais inclus: +${AppConstants.defaultBankTransferFee.toStringAsFixed(0)} FCFA)';
              }
              return null;
            },
            onChanged: (value) => setState(() {}),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.warning.withOpacity(0.1), AppColors.amber.withOpacity(0.1)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppColors.warning.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        'Frais de virement: ${AppConstants.defaultBankTransferFee.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppTheme.spacingXs),
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, color: AppColors.info, size: 20),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        'Délai de traitement: 1-3 jours ouvrables',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_amountController.text.isNotEmpty && double.tryParse(_amountController.text) != null) ...[
                  SizedBox(height: AppTheme.spacingSm),
                  Divider(color: AppColors.textSecondary.withOpacity(0.3)),
                  SizedBox(height: AppTheme.spacingSm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Montant:',
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                      Text(
                        '${double.parse(_amountController.text).toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Frais:',
                        style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                      Text(
                        '${AppConstants.defaultBankTransferFee.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                  Divider(color: AppColors.textSecondary.withOpacity(0.3)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total à débiter:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${(double.parse(_amountController.text) + AppConstants.defaultBankTransferFee).toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitButton(bool isTablet) {
    final canSubmit = _selectedBank.isNotEmpty &&
        _accountHolderController.text.trim().isNotEmpty &&
        _bankAccountController.text.trim().isNotEmpty &&
        _amountController.text.isNotEmpty;

    return AnimatedButton(
      text: 'Envoyer la demande',
      onPressed: (canSubmit && !_isLoading) ? _submitRequest : null,
      isLoading: _isLoading,
      backgroundColor: AppColors.sky,
      width: double.infinity,
      icon: Icons.send_rounded,
    );
  }

  void _submitRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final amount = double.parse(_amountController.text);
      final totalAmount = amount + AppConstants.defaultBankTransferFee;

      // Vérifier le solde une dernière fois
      if (totalAmount > widget.user.balance) {
        _showErrorSnackBar('Solde insuffisant pour ce virement (frais inclus)');
        return;
      }

      final request = BankTransferRequest(
        id: _uuid.v4(),
        userAccount: widget.user.accountNumber,
        bankName: _selectedBank,
        bankAccountNumber: _bankAccountController.text.trim(),
        accountHolderName: _accountHolderController.text.trim(),
        amount: amount,
        fees: AppConstants.defaultBankTransferFee,
        totalAmount: totalAmount,
        status: 'pending',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final success = await context.read<BankTransferProvider>().addBankTransferRequest(request);

      if (success) {
        _showSuccessDialog();
      } else {
        _showErrorSnackBar('Erreur lors de l\'envoi de la demande');
      }
    } catch (e) {
      _showErrorSnackBar('Erreur: ${e.toString()}');
    }

    setState(() {
      _isLoading = false;
    });
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingLg),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 64,
                  color: AppColors.success,
                ),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Demande envoyée !',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Votre demande de virement bancaire a été envoyée avec succès. Un marchand prendra en charge votre demande sous 3 jours maximum.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingMd),
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Text(
                  'Votre solde sera débité une fois qu\'un marchand commencera le traitement.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(height: AppTheme.spacingXl),
              AnimatedButton(
                text: 'Parfait !',
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context);
                },
                backgroundColor: AppColors.success,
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
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: EdgeInsets.all(AppTheme.spacingMd),
      ),
    );
  }
}