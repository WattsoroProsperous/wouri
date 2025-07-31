
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/utils/qr_expiration_manager.dart';
import 'package:cash_management_app/utils/simple_qr.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_providers.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';



class MerchantValidationScreen extends StatefulWidget {
final CashRequest request;
final User merchant;
const MerchantValidationScreen({
super.key,
required this.request,
required this.merchant,
});
@override
State<MerchantValidationScreen> createState() => _MerchantValidationScreenState();
}
class _MerchantValidationScreenState extends State<MerchantValidationScreen> {
final _adjustedAmountController = TextEditingController();
final _notesController = TextEditingController();
DateTime? _selectedPickupDate;
bool _isAmountAdjusted = false;
bool _isLoading = false;
User? _requestUser;
@override
void initState() {
super.initState();
_adjustedAmountController.text = widget.request.amount.toStringAsFixed(0);
_loadRequestUser();
}
@override
void dispose() {
_adjustedAmountController.dispose();
_notesController.dispose();
super.dispose();
}
Future<void> _loadRequestUser() async {
// Utiliser le DatabaseService via le provider pour charger l'utilisateur
final authProvider = context.read<AuthProvider>();
final databaseService = await authProvider.databaseService;
try {
  final user = await databaseService.getUserByAccountNumber(widget.request.userAccount);
  if (mounted) {
    setState(() {
      _requestUser = user;
    });
  }
} catch (e) {
  print('Erreur chargement utilisateur: $e');
}
}
@override
Widget build(BuildContext context) {
final size = MediaQuery.of(context).size;
final isTablet = size.width > 600;
return Scaffold(
  backgroundColor: AppColors.background,
  appBar: AppBar(
    title: Text('Validation Demande de Retrait'),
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
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequestSummary(_requestUser, isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildAmountAdjustment(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildPickupDateSection(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildNotesSection(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildActionButtons(isTablet),
      ],
    ),
  ),
);
}
Widget _buildRequestSummary(User? user, bool isTablet) {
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
colors: [AppColors.accent.withOpacity(0.2), AppColors.accent.withOpacity(0.1)],
),
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
child: Icon(Icons.remove_circle_outline, color: AppColors.accent, size: isTablet ? 28 : 24),
),
SizedBox(width: AppTheme.spacingSm),
Expanded(
child: Text(
'Demande de Retrait',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
),
Container(
padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
decoration: BoxDecoration(
color: AppColors.warning.withOpacity(0.1),
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
child: Text(
'EN ATTENTE',
style: TextStyle(
fontSize: 12,
fontWeight: FontWeight.w700,
color: AppColors.warning,
letterSpacing: 0.5,
),
),
),
],
),
      SizedBox(height: AppTheme.spacingLg),
      
      // Montant demandé
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.accent, AppColors.accent.withOpacity(0.8)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        child: Column(
          children: [
            Text(
              'Montant demandé',
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
                fontSize: isTablet ? 16 : 14,
              ),
            ),
            SizedBox(height: AppTheme.spacingXs),
            Text(
              '${widget.request.amount.toStringAsFixed(0)} FCFA',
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
      
      // Informations client
      Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Column(
          children: [
            _buildDetailRow('Client:', user?.name ?? 'Chargement...'),
            _buildDetailRow('Compte:', widget.request.userAccount, isMonospace: true),
            _buildDetailRow('Solde client:', user != null ? '${user.balance.toStringAsFixed(0)} FCFA' : 'Chargement...', 
              valueColor: user != null ? (user.balance < 0 ? AppColors.error : AppColors.success) : AppColors.textSecondary),
            _buildDetailRow('Demande créée:', _formatDateTime(widget.request.createdAt)),
            if (widget.request.canExceedBalance)
              _buildDetailRow('Dépassement:', 'Autorisé', 
                valueColor: AppColors.warning, 
                valueIcon: Icons.warning_rounded
              ),
          ],
        ),
      ),
    ],
  ),
);
}
Widget _buildAmountAdjustment(bool isTablet) {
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
colors: [AppColors.amber.withOpacity(0.2), AppColors.amber.withOpacity(0.1)],
),
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
child: Icon(Icons.tune_rounded, color: AppColors.amber, size: isTablet ? 28 : 24),
),
SizedBox(width: AppTheme.spacingSm),
Expanded(
child: Text(
'Ajustement du Montant',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
),
],
),
      SizedBox(height: AppTheme.spacingMd),
      
      Text(
        'Vous pouvez ajuster le montant selon vos liquidités disponibles',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
      
      SizedBox(height: AppTheme.spacingLg),
      
      TextField(
        controller: _adjustedAmountController,
        keyboardType: TextInputType.number,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          labelText: 'Montant à proposer (FCFA)',
          prefixIcon: Icon(Icons.money_rounded, color: AppColors.amber),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            borderSide: BorderSide(color: AppColors.amber, width: 2),
          ),
          filled: true,
          fillColor: AppColors.surface,
        ),
        onChanged: (value) {
          final adjustedAmount = double.tryParse(value) ?? 0;
          setState(() {
            _isAmountAdjusted = adjustedAmount != widget.request.amount;
          });
        },
      ),
      
      if (_isAmountAdjusted) ...[
        SizedBox(height: AppTheme.spacingMd),
        Container(
          padding: EdgeInsets.all(AppTheme.spacingMd),
          decoration: BoxDecoration(
            color: AppColors.sky.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: AppColors.sky.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.sky, size: 20),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Montant ajusté',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.sky,
                      ),
                    ),
                    Text(
                      'Le client sera notifié du nouveau montant proposé.',
                      style: TextStyle(
                        fontSize: 11,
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
  ),
);
}
Widget _buildPickupDateSection(bool isTablet) {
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
child: Icon(Icons.schedule_rounded, color: AppColors.primary, size: isTablet ? 28 : 24),
),
SizedBox(width: AppTheme.spacingSm),
Expanded(
child: Text(
'Date et Heure de Récupération',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
),
],
),
      SizedBox(height: AppTheme.spacingMd),
      
      Text(
        'Indiquez quand le client peut venir récupérer son argent',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
      
      SizedBox(height: AppTheme.spacingLg),
      
      GestureDetector(
        onTap: _selectPickupDate,
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.all(AppTheme.spacingLg),
          decoration: BoxDecoration(
            color: _selectedPickupDate != null ? AppColors.primary.withOpacity(0.1) : AppColors.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: _selectedPickupDate != null ? AppColors.primary.withOpacity(0.3) : AppColors.textTertiary.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.event_rounded,
                color: _selectedPickupDate != null ? AppColors.primary : AppColors.textSecondary,
                size: 24,
              ),
              SizedBox(width: AppTheme.spacingMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedPickupDate != null ? 'Date sélectionnée' : 'Choisir une date',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: AppTheme.spacing2xs),
                    Text(
                      _selectedPickupDate != null 
                        ? _formatPickupDateTime(_selectedPickupDate!)
                        : 'Aucune date sélectionnée',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: _selectedPickupDate != null ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppColors.textSecondary,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    ],
  ),
);
}
Widget _buildNotesSection(bool isTablet) {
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
colors: [AppColors.lavender.withOpacity(0.2), AppColors.lavender.withOpacity(0.1)],
),
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
child: Icon(Icons.note_add_rounded, color: AppColors.lavender, size: isTablet ? 28 : 24),
),
SizedBox(width: AppTheme.spacingSm),
Expanded(
child: Text(
'Instructions pour le Client',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
),
],
),
      SizedBox(height: AppTheme.spacingMd),
      
      Text(
        'Ajoutez des instructions ou informations utiles pour le client',
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
        ),
      ),
      
      SizedBox(height: AppTheme.spacingLg),
      
      TextField(
        controller: _notesController,
        maxLines: 4,
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Ex: Demander à l\'accueil, Apporter une pièce d\'identité, Disponible de 9h à 17h...',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            borderSide: BorderSide(color: AppColors.lavender, width: 2),
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: EdgeInsets.all(AppTheme.spacingMd),
        ),
      ),
    ],
  ),
);
}
Widget _buildActionButtons(bool isTablet) {
  return Consumer<CashRequestsProvider>(
    builder: (context, cashProvider, child) {
      return Column(
        children: [
          AnimatedButton(
            text: '📱 Générer QR Code', // ⭐ Texte mis à jour
            onPressed: (_isLoading || cashProvider.isLoading) ? null : _validateRequest,
            backgroundColor: AppColors.success,
            width: double.infinity,
            height: isTablet ? 56 : 48,
            isLoading: _isLoading || cashProvider.isLoading,
          ),
          SizedBox(height: AppTheme.spacingMd),
          
          AnimatedButton(
            text: '❌ Rejeter la Demande',
            onPressed: (_isLoading || cashProvider.isLoading) ? null : _rejectRequest,
            backgroundColor: AppColors.error,
            width: double.infinity,
            height: isTablet ? 56 : 48,
          ),
          
          SizedBox(height: AppTheme.spacingSm),
          
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.sky.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppColors.sky.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.info_rounded, color: AppColors.sky, size: 20),
                SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ℹ️ Process en 2 étapes',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.sky,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        '1️⃣ Générez le QR code pour le client\n'
                        '2️⃣ Scannez le QR du client pour finaliser',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
Widget _buildDetailRow(String label, String value, {bool isMonospace = false, Color? valueColor, IconData? valueIcon}) {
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
Row(
mainAxisSize: MainAxisSize.min,
children: [
if (valueIcon != null) ...[
Icon(valueIcon, color: valueColor ?? AppColors.textPrimary, size: 16),
SizedBox(width: AppTheme.spacing2xs),
],
Text(
value,
style: TextStyle(
fontSize: 14,
color: valueColor ?? AppColors.textPrimary,
fontWeight: FontWeight.w600,
fontFamily: isMonospace ? 'monospace' : null,
),
),
],
),
],
),
);
}
String _formatDateTime(DateTime dateTime) {
  // PadLeft pour s'assurer que le jour et le mois ont toujours deux chiffres
  final String day = dateTime.day.toString().padLeft(2, '0');
  final String month = dateTime.month.toString().padLeft(2, '0');
  final String year = dateTime.year.toString();

  // PadLeft pour s'assurer que la minute a toujours deux chiffres
  final String hour = dateTime.hour.toString();
  final String minute = dateTime.minute.toString().padLeft(2, '0');

  // Utilisation de l'interpolation de chaînes (${variable}) pour insérer les valeurs
  // avec les séparateurs appropriés.
  return '$day/$month/$year $hour:$minute';
}

String _formatPickupDateTime(DateTime dateTime) {
final now = DateTime.now();
final tomorrow = DateTime(now.year, now.month, now.day + 1);
final today = DateTime(now.year, now.month, now.day);
String dateStr;
if (dateTime.day == today.day && dateTime.month == today.month && dateTime.year == today.year) {
  dateStr = 'Aujourd\'hui';
} else if (dateTime.day == tomorrow.day && dateTime.month == tomorrow.month && dateTime.year == tomorrow.year) {
  dateStr = 'Demain';
} else {
  dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
}

return '$dateStr à ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
}
void _selectPickupDate() async {
final now = DateTime.now();
final initialDate = _selectedPickupDate ?? now.add(Duration(hours: 2));
final selectedDate = await showDatePicker(
  context: context,
  initialDate: initialDate,
  firstDate: now,
  lastDate: now.add(Duration(days: 30)),
  builder: (context, child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: Theme.of(context).colorScheme.copyWith(
          primary: AppColors.primary,
        ),
      ),
      child: child!,
    );
  },
);

if (selectedDate != null) {
  final selectedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initialDate),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
            primary: AppColors.primary,
          ),
        ),
        child: child!,
      );
    },
  );
  
  if (selectedTime != null) {
    setState(() {
      _selectedPickupDate = DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      );
    });
  }
}
}
void _validateRequest() async {
final adjustedAmount = double.tryParse(_adjustedAmountController.text);
if (adjustedAmount == null || adjustedAmount <= 0) {
  _showErrorSnackBar('Veuillez saisir un montant valide');
  return;
}

if (adjustedAmount > widget.request.amount * 1.1) {
  _showErrorSnackBar('Le montant ne peut pas dépasser 110% du montant demandé');
  return;
}

await _showAdminCodeDialog(false, adjustedAmount);
}
void _rejectRequest() async {
await _showAdminCodeDialog(true, null);
}
Future<void> _showAdminCodeDialog(bool isRejection, double? adjustedAmount) async {
  final codeController = TextEditingController();
  int attemptCount = 0;
  bool isLoading = false;
  
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => Dialog(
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
                    colors: isRejection 
                      ? [AppColors.error.withOpacity(0.2), AppColors.error.withOpacity(0.1)]
                      : [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)], // ⭐ Changé warning → success
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(
                  isRejection ? Icons.block_rounded : Icons.qr_code_rounded, // ⭐ Icône mise à jour
                  size: 48, 
                  color: isRejection ? AppColors.error : AppColors.success // ⭐ Couleur mise à jour
                ),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Code Admin Requis',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                isRejection 
                  ? 'Pour rejeter cette demande de retrait'
                  : 'Pour générer le QR code de retrait', // ⭐ Texte mis à jour
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              
              if (attemptCount > 0) ...[
                SizedBox(height: AppTheme.spacingSm),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingSm, vertical: AppTheme.spacingXs),
                  decoration: BoxDecoration(
                    color: AppColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                  ),
                  child: Text(
                    '⚠️ Tentative ${attemptCount + 1}/3',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              
              SizedBox(height: AppTheme.spacingLg),
              TextField(
                controller: codeController,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 8,
                ),
                decoration: InputDecoration(
                  hintText: '****',
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    borderSide: BorderSide(
                      color: attemptCount > 0 ? AppColors.error : (isRejection ? AppColors.error : AppColors.success), // ⭐ Couleur mise à jour
                      width: 2
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    borderSide: BorderSide(
                      color: attemptCount > 0 ? AppColors.error : (isRejection ? AppColors.error : AppColors.success), // ⭐ Couleur mise à jour
                      width: 2
                    ),
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceVariant,
                ),
                onChanged: (value) {
                  if (value.length == 4) {
                    _validateAdminCode(codeController.text, isRejection, adjustedAmount, setDialogState, attemptCount);
                  }
                },
              ),
              SizedBox(height: AppTheme.spacingLg),
              Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      text: 'Retour',
                      onPressed: isLoading ? null : () => Navigator.pop(context),
                      backgroundColor: AppColors.textSecondary,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: AnimatedButton(
                      text: isRejection ? 'Rejeter' : 'Générer QR', // ⭐ Texte mis à jour
                      onPressed: isLoading ? null : () => _validateAdminCode(codeController.text, isRejection, adjustedAmount, setDialogState, attemptCount),
                      isLoading: isLoading,
                      backgroundColor: isRejection ? AppColors.error : AppColors.success, // ⭐ Couleur mise à jour
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
void _validateAdminCode(String code, bool isRejection, double? adjustedAmount, StateSetter setDialogState, int attemptCount) async {
if (code.length != 4) return;
final authProvider = context.read<AuthProvider>();
final databaseService = await authProvider.databaseService;

try {
  final correctCode = await databaseService.getAdminCode(widget.merchant.accountNumber);
  
  if (code == correctCode) {
    Navigator.pop(context); // Fermer le dialog du code admin
    
    if (isRejection) {
      await _finalizeRejection();
    } else {
      await _finalizeValidation(adjustedAmount!);
    }
  } else {
    setDialogState(() {
      attemptCount++;
    });
    
    _showErrorSnackBar('Code incorrect. ${3 - attemptCount} tentative(s) restante(s).');
    
    if (attemptCount >= 3) {
      Navigator.pop(context);
      _showErrorSnackBar('Trop de tentatives échouées. Accès bloqué temporairement.');
    }
  }
} catch (e) {
  _showErrorSnackBar('Erreur de validation du code');
}
}

Future<void> _finalizeValidation(double adjustedAmount) async {
  setState(() {
    _isLoading = true;
  });
  
  final cashProvider = context.read<CashRequestsProvider>();

  try {
    if (kDebugMode) {
      print('🔐 Finalisation validation');
      print('💰 Montant ajusté: $adjustedAmount');
      print('💰 Montant original: ${widget.request.amount}');
      print('📋 Request ID: ${widget.request.id}');
      print('🏪 Merchant: ${widget.merchant.accountNumber}');
    }

    // ⭐ CORRECTION: Générer le QR avec les bonnes données
    final qrCode = SimpleQRGenerator.generateSimpleQR(
      requestId: widget.request.id,
      action: widget.request.type,
      userAccount: widget.request.userAccount,
      amount: adjustedAmount.toStringAsFixed(0), // Utiliser le montant ajusté
      merchantId: widget.merchant.accountNumber, // ⭐ CORRECTION: Utiliser accountNumber du merchant
      validityMinutes: _selectedPickupDate != null ? 
        _calculateValidityMinutes(_selectedPickupDate!) : 15,
    );

    if (kDebugMode) {
      print('✅ QR généré avec les paramètres:');
      print('  - RequestID: ${widget.request.id}');
      print('  - Action: ${widget.request.type}');
      print('  - UserAccount: ${widget.request.userAccount}');
      print('  - Amount: ${adjustedAmount.toStringAsFixed(0)}');
      print('  - MerchantID: ${widget.merchant.accountNumber}');
    }

    // ⭐ CORRECTION: Mise à jour avec toutes les informations nécessaires
    final success = await cashProvider.updateCashRequestStatus(
      widget.request.id,
      'qr_generated',
      qrCode: qrCode,
      adjustedAmount: adjustedAmount != widget.request.amount ? adjustedAmount : null,
      pickupDate: _selectedPickupDate,
      merchantNotes: _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null,
      cancellationReason: '',
    );

    if (success) {
      if (kDebugMode) {
        print('✅ Statut mis à jour avec succès');
      }

      // ⭐ CORRECTION: Message plus détaillé
      String message = 'QR Code généré avec succès!\n\n';
      
      if (adjustedAmount != widget.request.amount) {
        message += '💰 Montant ajusté: ${adjustedAmount.toStringAsFixed(0)} FCFA\n';
        message += '   (Montant original: ${widget.request.amount.toStringAsFixed(0)} FCFA)\n\n';
      } else {
        message += '💰 Montant: ${adjustedAmount.toStringAsFixed(0)} FCFA\n\n';
      }
      
      message += '📱 Le client peut maintenant vous présenter son écran QR.\n';
      message += '🔍 Scannez le QR code affiché par le client pour finaliser.\n\n';
      
      if (_selectedPickupDate != null) {
        message += '⏰ Disponible jusqu\'au: ${_formatDateTime(_selectedPickupDate!)}\n';
      } else {
        message += '⏰ QR code valide pendant 15 minutes\n';
      }
      
      if (_notesController.text.trim().isNotEmpty) {
        message += '\n📝 Instructions: ${_notesController.text.trim()}\n';
      }
      
      _showSuccessSnackBar(message);
      
      // ⭐ NOUVEAU: Navigation vers l'écran de scanner automatiquement
      if (mounted) {
        Navigator.pop(context); // Retour à l'écran précédent
        
        // Optionnel: Navigation directe vers le scanner
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('QR Code Généré'),
            content: Text('Voulez-vous ouvrir le scanner pour finaliser la transaction ?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Plus tard'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, '/qr_scanner');
                },
                child: Text('Scanner maintenant'),
              ),
            ],
          ),
        );
      }
      
    } else {
      _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors de la génération du QR code');
    }
    
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur finalisation validation: $e');
    }
    _showErrorSnackBar('Erreur technique: ${e.toString()}');
  }

  setState(() {
    _isLoading = false;
  });
}

// ⭐ CORRECTION: Calcul de validité plus robuste
int _calculateValidityMinutes(DateTime pickupDate) {
  final now = DateTime.now();
  final diffInMinutes = pickupDate.difference(now).inMinutes;
  
  if (diffInMinutes <= 0) {
    return 15; // Minimum 15 minutes même si la date est passée
  } else if (diffInMinutes <= 30) {
    return 60; // Si moins de 30 min, donner 1h
  } else if (diffInMinutes <= 1440) { // 24h
    return diffInMinutes + 60; // Ajouter 1h de marge
  } else {
    return 4320; // Maximum 3 jours
  }
}


Future<void> _finalizeRejection() async {
setState(() {
_isLoading = true;
});
final cashProvider = context.read<CashRequestsProvider>();

try {
  final success = await cashProvider.updateCashRequestStatus(widget.request.id, 'rejected', cancellationReason: '');

  if (success) {
    _showErrorSnackBar('Demande de retrait rejetée avec succès.');
    Navigator.pop(context);
  } else {
    _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors du rejet');
  }
} catch (e) {
  _showErrorSnackBar('Erreur: ${e.toString()}');
}

setState(() {
  _isLoading = false;
});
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
}

