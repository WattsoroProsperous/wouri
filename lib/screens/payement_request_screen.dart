import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_constants.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../providers/app_providers.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/validation_service.dart' hide ValidationService;
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class ThirdPartyPaymentScreen extends StatefulWidget {
  final User user;

  const ThirdPartyPaymentScreen({
    super.key,
    required this.user,
  });

  @override
  _ThirdPartyPaymentScreenState createState() => _ThirdPartyPaymentScreenState();
}

class _ThirdPartyPaymentScreenState extends State<ThirdPartyPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _beneficiaryNameController = TextEditingController();
  final _beneficiaryPhoneController = TextEditingController();
  final _beneficiaryEmailController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _referenceController = TextEditingController();
  
  final DatabaseService _databaseService = DatabaseService();
  final NotificationService _notificationService = NotificationService();
  final Uuid _uuid = const Uuid();
  
  bool _isLoading = false;
  String? _selectedPaymentType;

  final List<Map<String, dynamic>> _paymentTypes = [
    {
      'id': 'utility',
      'name': 'Facture (Eau, Électricité, Internet)',
      'icon': Icons.receipt_long_rounded,
      'color': Colors.blue,
    },
    {
      'id': 'education',
      'name': 'Frais scolaires / Formation',
      'icon': Icons.school_rounded,
      'color': Colors.green,
    },
    {
      'id': 'healthcare',
      'name': 'Frais médicaux / Pharmacie',
      'icon': Icons.local_hospital_rounded,
      'color': Colors.red,
    },
    {
      'id': 'shopping',
      'name': 'Achat en ligne / E-commerce',
      'icon': Icons.shopping_cart_rounded,
      'color': Colors.orange,
    },
    {
      'id': 'service',
      'name': 'Service professionnel',
      'icon': Icons.work_rounded,
      'color': Colors.purple,
    },
    {
      'id': 'other',
      'name': 'Autre paiement',
      'icon': Icons.payment_rounded,
      'color': Colors.grey,
    },
  ];

  @override
  void dispose() {
    _beneficiaryNameController.dispose();
    _beneficiaryPhoneController.dispose();
    _beneficiaryEmailController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Paiement Tiers'),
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
              _buildHeaderCard(),
              SizedBox(height: AppTheme.spacingXl),
              _buildBalanceCard(),
              SizedBox(height: AppTheme.spacingLg),
              _buildPaymentTypeSection(),
              SizedBox(height: AppTheme.spacingLg),
              _buildBeneficiarySection(),
              SizedBox(height: AppTheme.spacingLg),
              _buildAmountSection(),
              SizedBox(height: AppTheme.spacingLg),
              _buildDescriptionSection(),
              SizedBox(height: AppTheme.spacingXl),
              Consumer<ThirdPartyPaymentProvider>(
                builder: (context, provider, child) {
                  return AnimatedButton(
                    text: 'Envoyer la demande',
                    onPressed: _canSubmit() && !_isLoading && !provider.isLoading 
                      ? _submitPaymentRequest 
                      : null,
                    isLoading: _isLoading || provider.isLoading,
                    backgroundColor: AppColors.primary,
                    width: double.infinity,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppTheme.spacingXl),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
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
              Icons.payment_rounded,
              size: 48,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Paiement Tiers',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            'Payez vos factures et services directement depuis votre compte. Un marchand traitera votre demande sous 3 jours.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCard() {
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

  Widget _buildPaymentTypeSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Type de paiement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          GridView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppTheme.spacingSm,
              mainAxisSpacing: AppTheme.spacingSm,
              childAspectRatio: 2.5,
            ),
            itemCount: _paymentTypes.length,
            itemBuilder: (context, index) {
              final type = _paymentTypes[index];
              final isSelected = _selectedPaymentType == type['id'];
              
              return GestureDetector(
                onTap: () => setState(() => _selectedPaymentType = type['id']),
                child: Container(
                  padding: EdgeInsets.all(AppTheme.spacingSm),
                  decoration: BoxDecoration(
                    color: isSelected ? type['color'].withOpacity(0.1) : AppColors.surface,
                    border: Border.all(
                      color: isSelected ? type['color'] : AppColors.textSecondary.withOpacity(0.2),
                      width: isSelected ? 2 : 1,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        type['icon'],
                        color: isSelected ? type['color'] : AppColors.textSecondary,
                        size: 20,
                      ),
                      SizedBox(width: AppTheme.spacingXs),
                      Expanded(
                        child: Text(
                          type['name'],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected ? type['color'] : AppColors.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBeneficiarySection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informations du bénéficiaire',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _beneficiaryNameController,
            decoration: InputDecoration(
              labelText: 'Nom du bénéficiaire *',
              prefixIcon: Icon(Icons.person_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nom du bénéficiaire requis';
              }
              return null;
            },
            onChanged: (value) => setState(() {}),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _beneficiaryPhoneController,
            decoration: InputDecoration(
              labelText: 'Téléphone (optionnel)',
              prefixIcon: Icon(Icons.phone_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value != null && value.isNotEmpty && !ValidationService.isValidPhone(value)) {
                return 'Numéro de téléphone invalide';
              }
              return null;
            },
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _beneficiaryEmailController,
            decoration: InputDecoration(
              labelText: 'Email (optionnel)',
              prefixIcon: Icon(Icons.email_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value != null && value.isNotEmpty && !ValidationService.isValidEmail(value)) {
                return 'Format d\'email invalide';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAmountSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Montant à payer',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _amountController,
            decoration: InputDecoration(
              labelText: 'Montant (FCFA) *',
              prefixIcon: Icon(Icons.money_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Montant requis';
              }
              final amount = double.tryParse(value);
              if (amount == null || amount <= 0) {
                return 'Montant invalide';
              }
              if (amount > AppConstants.maxTransactionAmount) {
                return 'Montant trop élevé (max: ${AppConstants.maxTransactionAmount.toStringAsFixed(0)} FCFA)';
              }
              // Note: Pour les paiements tiers, le solde sera débité seulement quand le merchant commencera le traitement
              return null;
            },
            onChanged: (value) => setState(() {}),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.info.withOpacity(0.1), AppColors.primary.withOpacity(0.1)],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppColors.info.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.info, size: 20),
                SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: Text(
                    'Votre solde sera débité seulement quand un marchand commencera le traitement de votre demande.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Détails du paiement',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _descriptionController,
            decoration: InputDecoration(
              labelText: 'Description *',
              prefixIcon: Icon(Icons.description_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
              hintText: 'Ex: Paiement facture électricité mois de janvier',
            ),
            maxLines: 3,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Description requise';
              }
              if (value.trim().length < 10) {
                return 'Description trop courte (minimum 10 caractères)';
              }
              return null;
            },
            onChanged: (value) => setState(() {}),
          ),
          SizedBox(height: AppTheme.spacingMd),
          TextFormField(
            controller: _referenceController,
            decoration: InputDecoration(
              labelText: 'Référence / Numéro de facture (optionnel)',
              prefixIcon: Icon(Icons.receipt_rounded, color: AppColors.primary),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              ),
              filled: true,
              fillColor: AppColors.surface,
              hintText: 'Ex: FAC-2024-001, REF-123456',
            ),
          ),
        ],
      ),
    );
  }

  bool _canSubmit() {
    return _beneficiaryNameController.text.trim().isNotEmpty &&
           _amountController.text.trim().isNotEmpty &&
           _descriptionController.text.trim().isNotEmpty &&
           _selectedPaymentType != null;
  }

  Future<void> _submitPaymentRequest() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final amount = double.parse(_amountController.text);
      
      // Validation finale
      final validationError = ValidationService.validateThirdPartyPayment(
        beneficiaryName: _beneficiaryNameController.text.trim(),
        amount: amount,
        description: _descriptionController.text.trim(),
        userBalance: widget.user.balance,
      );

      if (validationError != null) {
        _showErrorSnackBar(validationError);
        return;
      }

      // Créer la demande de paiement tiers
      final request = ThirdPartyPaymentRequest(
        id: _uuid.v4(),
        userAccount: widget.user.accountNumber,
        beneficiaryName: _beneficiaryNameController.text.trim(),
        beneficiaryPhone: _beneficiaryPhoneController.text.trim().isNotEmpty 
            ? _beneficiaryPhoneController.text.trim() 
            : null,
        beneficiaryEmail: _beneficiaryEmailController.text.trim().isNotEmpty 
            ? _beneficiaryEmailController.text.trim() 
            : null,
        amount: amount,
        description: _descriptionController.text.trim(),
        reference: _referenceController.text.trim().isNotEmpty 
            ? _referenceController.text.trim() 
            : null,
        paymentType: _selectedPaymentType!, // Ajouter le type de paiement
        status: 'pending', // Commence par pending
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Enregistrer la demande
      final success = await context.read<ThirdPartyPaymentProvider>().addThirdPartyPaymentRequest(request);

      if (success) {
        // Envoyer une notification (si le service existe)
        try {
          await _notificationService.sendThirdPartyPaymentNotification(
            userAccount: widget.user.accountNumber,
            beneficiaryName: request.beneficiaryName,
            amount: amount,
            description: request.description,
            requestId: request.id,
          );
        } catch (e) {
          print('⚠️ Notification non envoyée: $e');
        }

        _showSuccessDialog(request);
      } else {
        _showErrorSnackBar('Erreur lors de la création de la demande de paiement');
      }

    } catch (e) {
      print('❌ Erreur _submitPaymentRequest: $e');
      _showErrorSnackBar('Erreur: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessDialog(ThirdPartyPaymentRequest request) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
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
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 64,
                  color: AppColors.success,
                ),
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
              Text(
                'Demande envoyée !',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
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
                    Text(
                      'Bénéficiaire: ${request.beneficiaryName}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: AppTheme.spacingXs),
                    Text(
                      'Montant: ${request.amount.toStringAsFixed(0)} FCFA',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: AppTheme.spacingMd),
              
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  color: AppColors.info.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                ),
                child: Text(
                  '✅ Votre demande est en attente d\'assignation à un marchand.\n\n⏱️ Votre solde sera débité uniquement quand un marchand commencera le traitement.\n\n📧 Vous recevrez une notification à chaque étape.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              
              SizedBox(height: AppTheme.spacingXl),
              
              SizedBox(
                width: double.infinity,
                child: AnimatedButton(
                  text: 'Continuer',
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  backgroundColor: AppColors.primary,
                ),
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
            Container(
              padding: EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.error_outline, color: Colors.white, size: 20),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                message, 
                style: TextStyle(fontWeight: FontWeight.w500)
              )
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.all(16),
        elevation: 8,
        duration: Duration(seconds: 4),
      ),
    );
  }
}