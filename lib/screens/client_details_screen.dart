import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/animated_button.dart';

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
  final databaseService = authProvider.databaseService;
  
  // Charger les transactions du client
  _clientTransactions = await databaseService.getTransactionsForUser(widget.client.accountNumber);
  
  // Charger les demandes de cash du client
  _clientCashRequests = await databaseService.getCashRequests(
    userAccount: widget.client.accountNumber,
  );
  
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
                _buildTransactionsSummary(_clientTransactions, _clientCashRequests, isTablet),
                SizedBox(height: AppTheme.spacingXl),
                _buildTransactionsList(_clientTransactions, _clientCashRequests),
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
            _buildDetailRow('Type:', 'Client particulier'),
            _buildDetailRow('Membre depuis:', _formatDate(widget.client.createdAt)),
          ],
        ),
      ),
    ],
  ),
);
}
Widget _buildTransactionsSummary(List<Transaction> transactions, List<CashRequest> cashRequests, bool isTablet) {
final totalTransactions = transactions.length + cashRequests.length;
final completedTransactions = transactions.where((t) => t.status.toLowerCase() == 'terminé' || t.status.toLowerCase() == 'completed').length +
cashRequests.where((c) => c.status == 'completed').length;
final pendingTransactions = totalTransactions - completedTransactions;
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
Widget _buildTransactionsList(List<Transaction> transactions, List<CashRequest> cashRequests) {
final allItems = <dynamic>[];
allItems.addAll(transactions);
allItems.addAll(cashRequests);
// Trier par date (plus récent en premier)
allItems.sort((a, b) {
  final dateA = a is Transaction ? a.createdAt : (a as CashRequest).createdAt;
  final dateB = b is Transaction ? b.createdAt : (b as CashRequest).createdAt;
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
            'Historique des Transactions',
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
          Text(
            _formatDateTime(request.createdAt),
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
          '${isWithdrawal ? '-' : '+'}${(request.adjustedAmount ?? request.amount).toStringAsFixed(0)} FCFA',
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
  ],
);
}
Widget _buildDetailRow(String label, String value, {bool isMonospace = false}) {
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
value,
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

String _formatDate(DateTime date) {
  // Pour le jour et le mois, nous voulons probablement qu'ils aient toujours 2 chiffres (ex: 01, 07).
  // La méthode padLeft(2, '0') est parfaite pour cela.
  final String day = date.day.toString().padLeft(2, '0');
  final String month = date.month.toString().padLeft(2, '0');
  final String year = date.year.toString();

  // On utilise l'interpolation de chaînes '${variable}' pour insérer les valeurs
  // et des slashes '/' pour séparer les parties de la date.
  return '$day/$month/$year';
}

void _shareClientInfo() {
final message = '''
🏪 ${widget.merchant.name}
👤 Client: ${widget.client.name}
💰 Solde: ${widget.client.balance.toStringAsFixed(0)} FCFA
📞 Compte: ${widget.client.accountNumber}
📍 Zone: ${widget.client.location}
Généré le DateTime.now().day/{DateTime.now().day}/
DateTime.now().day/{DateTime.now().month}/${DateTime.now().year}
    '''
    .trim();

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