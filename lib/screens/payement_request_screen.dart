import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/animated_button.dart';

class PaymentRequestScreen extends StatefulWidget {
final User user;
const PaymentRequestScreen({super.key, required this.user});
@override
State<PaymentRequestScreen> createState() => _PaymentRequestScreenState();
}
class _PaymentRequestScreenState extends State<PaymentRequestScreen> {
final _formKey = GlobalKey<FormState>();
final _accountController = TextEditingController();
final _descriptionController = TextEditingController();
final _amountController = TextEditingController();
final Uuid _uuid = const Uuid();
@override
void dispose() {
_accountController.dispose();
_descriptionController.dispose();
_amountController.dispose();
super.dispose();
}
@override
Widget build(BuildContext context) {
final size = MediaQuery.of(context).size;
final isTablet = size.width > 600;
return Scaffold(
  backgroundColor: AppColors.background,
  appBar: AppBar(
    title: Text('Demande de Paiement'),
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
          _buildRecipientSection(isTablet),
          SizedBox(height: AppTheme.spacingLg),
          _buildAmountSection(isTablet),
          SizedBox(height: AppTheme.spacingLg),
          _buildDescriptionSection(isTablet),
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
colors: [AppColors.amber, AppColors.accent.withOpacity(0.8)],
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
size: isTablet ? 56 : 48,
color: Colors.white,
),
),
SizedBox(height: AppTheme.spacingMd),
Text(
'Demande de Paiement',
style: TextStyle(
fontSize: isTablet ? 24 : 20,
fontWeight: FontWeight.w800,
color: Colors.white,
),
textAlign: TextAlign.center,
),
SizedBox(height: AppTheme.spacingXs),
Text(
'Demander un paiement à un autre utilisateur',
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
Widget _buildRecipientSection(bool isTablet) {
return GlassCard(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Payeur',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
SizedBox(height: AppTheme.spacingMd),
TextFormField(
controller: _accountController,
decoration: InputDecoration(
labelText: 'Numéro de compte du payeur',
prefixIcon: Icon(Icons.person_rounded, color: AppColors.lavender),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
),
filled: true,
fillColor: AppColors.surface,
hintText: 'Ex: 001234567890',
),
style: TextStyle(fontFamily: 'monospace'),
validator: (value) {
if (value == null || value.isEmpty) {
return 'Veuillez saisir le numéro de compte du payeur';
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
'Montant demandé',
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
prefixIcon: Icon(Icons.money_rounded, color: AppColors.accent),
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
),
filled: true,
fillColor: AppColors.surface,
),
keyboardType: TextInputType.number,
validator: (value) {
if (value == null || value.isEmpty) {
return 'Veuillez saisir un montant';
}
if (double.tryParse(value) == null || double.parse(value) <= 0) {
return 'Montant invalide';
}
return null;
},
),
],
),
);
}
Widget _buildDescriptionSection(bool isTablet) {
return GlassCard(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Motif du paiement',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
SizedBox(height: AppTheme.spacingMd),
TextFormField(
controller: _descriptionController,
maxLines: 3,
decoration: InputDecoration(
labelText: 'Description du paiement',
hintText: 'Ex: Paiement pour service de...',
border: OutlineInputBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
),
filled: true,
fillColor: AppColors.surface,
),
validator: (value) {
if (value == null || value.isEmpty) {
return 'Veuillez saisir une description';
}
return null;
},
),
],
),
);
}
Widget _buildSubmitButton(bool isTablet) {
return Consumer<PaymentRequestsProvider>(
builder: (context, paymentProvider, child) {
final canSubmit = _accountController.text.isNotEmpty &&
_amountController.text.isNotEmpty &&
_descriptionController.text.isNotEmpty;
    return AnimatedButton(
      text: 'Envoyer la demande',
      onPressed: (canSubmit && !paymentProvider.isLoading) ? _submitRequest : null,
      isLoading: paymentProvider.isLoading,
      backgroundColor: AppColors.amber,
      width: double.infinity,
      icon: Icons.send_rounded,
    );
  },
);
}
void _submitRequest() async {
if (!_formKey.currentState!.validate()) return;
final authProvider = context.read<AuthProvider>();
final paymentProvider = context.read<PaymentRequestsProvider>();

// Vérifier si le compte existe
try {
  final databaseService = authProvider.databaseService;
  final payerUser = await databaseService.getUserByAccountNumber(_accountController.text);
  
  if (payerUser == null) {
    _showErrorSnackBar('Compte introuvable');
    return;
  }

  // Créer la demande de paiement
  final request = PaymentRequest(
    id: _uuid.v4(),
    fromAccount: _accountController.text,
    toAccount: widget.user.accountNumber,
    amount: double.parse(_amountController.text),
    description: _descriptionController.text,
    merchantId: widget.user.accountNumber,
    status: 'pending',
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  final success = await paymentProvider.addPaymentRequest(request);

  if (success) {
    _showSuccessDialog();
  } else {
    _showErrorSnackBar(paymentProvider.errorMessage ?? 'Erreur lors de l\'envoi de la demande');
  }
} catch (e) {
  _showErrorSnackBar('Erreur: ${e.toString()}');
}
}
void _showSuccessDialog() {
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
'Votre demande de paiement a été envoyée. Le destinataire recevra une notification pour approuver le paiement.',
style: TextStyle(
fontSize: 14,
color: AppColors.textSecondary,
),
textAlign: TextAlign.center,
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