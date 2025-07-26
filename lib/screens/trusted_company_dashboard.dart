import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/screens/client_management_screen.dart';
import 'package:cash_management_app/screens/qr_code_scanner_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/animated_button.dart';
import '../screens/merchant_validation_screen.dart';
import '../screens/transaction_history_screen.dart';
import '../screens/profile_screen.dart';


class TrustedCompanyDashboard extends StatefulWidget {
final User user;
const TrustedCompanyDashboard({super.key, required this.user});
@override
State<TrustedCompanyDashboard> createState() => _TrustedCompanyDashboardState();
}
class _TrustedCompanyDashboardState extends State<TrustedCompanyDashboard>
with TickerProviderStateMixin {
late AnimationController _pulseController;
late Animation<double> _pulseAnimation;
@override
void initState() {
super.initState();
_pulseController = AnimationController(
  duration: Duration(seconds: 2),
  vsync: this,
)..repeat(reverse: true);

_pulseAnimation = Tween<double>(
  begin: 0.95,
  end: 1.05,
).animate(CurvedAnimation(
  parent: _pulseController,
  curve: Curves.easeInOut,
));

// Démarrer l'écoute des demandes de cash en temps réel
WidgetsBinding.instance.addPostFrameCallback((_) {
  _initializeData();
});
}
@override
void dispose() {
_pulseController.dispose();
super.dispose();
}
void _initializeData() {
// Charger les données initiales et démarrer l'écoute en temps réel
final cashProvider = context.read<CashRequestsProvider>();
final transactionsProvider = context.read<TransactionsProvider>();
final merchantStatsProvider = context.read<MerchantStatsProvider>();
// Charger les demandes de cash pour ce merchant
cashProvider.loadCashRequests(merchantId: widget.user.accountNumber);
cashProvider.startWatching(merchantId: widget.user.accountNumber);

// Charger les transactions
transactionsProvider.loadTransactions(widget.user.accountNumber);
transactionsProvider.startWatching(widget.user.accountNumber);

// Charger les statistiques
merchantStatsProvider.loadStats(widget.user.accountNumber);
merchantStatsProvider.startAutoRefresh(widget.user.accountNumber);
}
@override
Widget build(BuildContext context) {
final size = MediaQuery.of(context).size;
final isTablet = size.width > 600;
return Scaffold(
  backgroundColor: AppColors.background,
  appBar: _buildAppBar(isTablet),
  drawer: _buildResponsiveDrawer(context),
  body: SingleChildScrollView(
    padding: EdgeInsets.all(AppTheme.spacingLg),
    child: Column(
      children: [
        _buildWelcomeHeader(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildScannerSection(context, isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildPendingRequestsCard(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildStatsSection(isTablet),
        SizedBox(height: AppTheme.spacingXl),
        _buildQuickActions(isTablet),
      ],
    ),
  ),
);
}
PreferredSizeWidget _buildAppBar(bool isTablet) {
return AppBar(
leading: Builder(
builder: (context) => IconButton(
icon: Container(
padding: EdgeInsets.all(AppTheme.spacingXs),
decoration: BoxDecoration(
color: AppColors.surface,
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
boxShadow: AppTheme.shadowSm,
),
child: Icon(Icons.menu_rounded, color: AppColors.textPrimary, size: 20),
),
onPressed: () => Scaffold.of(context).openDrawer(),
),
),
title: ShaderMask(
shaderCallback: (bounds) => LinearGradient(
colors: [AppColors.primary, AppColors.amber],
).createShader(bounds),
child: Text(
'Merchant Dashboard',
style: TextStyle(
fontWeight: FontWeight.w800,
fontSize: isTablet ? 24 : 20,
color: Colors.white,
),
),
),
actions: [
Consumer<CashRequestsProvider>(
builder: (context, cashProvider, child) {
final pendingCount = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber).length;
        return Container(
          margin: EdgeInsets.only(right: AppTheme.spacingMd),
          child: Stack(
            children: [
              IconButton(
                icon: Container(
                  padding: EdgeInsets.all(AppTheme.spacingXs),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.amber.withOpacity(0.1), AppColors.accent.withOpacity(0.1)],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  ),
                  child: Icon(Icons.notifications_rounded, color: AppColors.amber, size: 20),
                ),
                onPressed: () => _showPendingRequests(),
              ),
              if (pendingCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$pendingCount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  ],
);
}
Widget _buildWelcomeHeader(bool isTablet) {
return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(
'Bonjour, ${widget.user.name.split(' ').first} 👋',
style: TextStyle(
fontSize: isTablet ? 28 : 24,
fontWeight: FontWeight.w800,
color: AppColors.textPrimary,
),
),
SizedBox(height: AppTheme.spacing2xs),
Text(
'Gérez votre activité merchant',
style: TextStyle(
fontSize: isTablet ? 16 : 14,
color: AppColors.textSecondary,
fontWeight: FontWeight.w500,
),
),
],
);
}
Widget _buildScannerSection(BuildContext context, bool isTablet) {
return Consumer<CashRequestsProvider>(
builder: (context, cashProvider, child) {
final pendingCount = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber).length;
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: pendingCount > 0 ? _pulseAnimation.value : 1.0,
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => QRScannerScreen()),
            ),
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.all(isTablet ? AppTheme.spacing3xl : AppTheme.spacingXl),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.amber, AppColors.amber.withOpacity(0.8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.amber.withOpacity(0.3),
                    blurRadius: 30,
                    offset: Offset(0, 15),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    width: isTablet ? 100 : 80,
                    height: isTablet ? 100 : 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radius2xl),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withOpacity(0.3),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.qr_code_scanner_rounded,
                      size: isTablet ? 50 : 40,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: AppTheme.spacingLg),
                  Text(
                    'Scanner QR Code Client',
                    style: TextStyle(
                      fontSize: isTablet ? 24 : 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: AppTheme.spacingXs),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingMd,
                      vertical: AppTheme.spacingXs,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                    child: Text(
                      pendingCount > 0 ? '$pendingCount demande(s) en attente' : 'Touchez pour scanner',
                      style: TextStyle(
                        fontSize: isTablet ? 16 : 14,
                        color: Colors.white.withOpacity(0.9),
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
);
}
Widget _buildPendingRequestsCard(bool isTablet) {
return Consumer<CashRequestsProvider>(
builder: (context, cashProvider, child) {
final pendingRequests = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber);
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
                    colors: [AppColors.warning.withOpacity(0.2), AppColors.warning.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.pending_actions_rounded, color: AppColors.warning, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Text(
                  'Demandes en attente',
                  style: TextStyle(
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              if (pendingRequests.isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                  decoration: BoxDecoration(
                    color: AppColors.warning,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  ),
                  child: Text(
                    '${pendingRequests.length}',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingLg),
          
          if (cashProvider.isLoading)
            Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            )
          else if (pendingRequests.isEmpty)
            Center(
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline_rounded, size: 48, color: AppColors.success),
                  SizedBox(height: AppTheme.spacingSm),
                  Text(
                    'Aucune demande en attente',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                ...pendingRequests.take(3).map((request) => 
                  Container(
                    margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
                    child: _buildPendingRequestTile(request, isTablet),
                  ),
                ),
                if (pendingRequests.length > 3) ...[
                  SizedBox(height: AppTheme.spacingSm),
                  Text(
                    '+${pendingRequests.length - 3} autres demandes',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                SizedBox(height: AppTheme.spacingMd),
                AnimatedButton(
                  text: 'Voir toutes les demandes (${pendingRequests.length})',
                  icon: Icons.visibility_rounded,
                  onPressed: () => _showPendingRequests(),
                  backgroundColor: AppColors.warning,
                  width: double.infinity,
                ),
              ],
            ),
          
          if (cashProvider.errorMessage != null) ...[
            SizedBox(height: AppTheme.spacingSm),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: AppColors.error, size: 20),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      cashProvider.errorMessage!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: AppColors.error, size: 16),
                    onPressed: () => cashProvider.clearError(),
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  },
);
}
Widget _buildPendingRequestTile(CashRequest request, bool isTablet) {
final isWithdrawal = request.type == 'withdrawal';
return GestureDetector(
  onTap: () {
    if (isWithdrawal) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MerchantValidationScreen(
            request: request,
            merchant: widget.user,
          ),
        ),
      );
    } else {
      _showDepositValidationDialog(request);
    }
  },
  child: Container(
    padding: EdgeInsets.all(AppTheme.spacingMd),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      border: Border.all(
        color: isWithdrawal ? AppColors.accent.withOpacity(0.3) : AppColors.success.withOpacity(0.3),
        width: 1,
      ),
    ),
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
                '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.amount.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                'Il y a ${_getTimeAgo(request.createdAt)}',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),
      ],
    ),
  ),
);
}
Widget _buildStatsSection(bool isTablet) {
return Consumer<MerchantStatsProvider>(
builder: (context, statsProvider, child) {
return GlassCard(
child: Column(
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
Expanded(
child: Text(
'Cash Float Géré',
style: TextStyle(
fontSize: isTablet ? 20 : 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
),
if (statsProvider.isLoading)
SizedBox(
width: 20,
height: 20,
child: CircularProgressIndicator(
strokeWidth: 2,
valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
),
),
],
),
SizedBox(height: AppTheme.spacingLg),
          // Solde principal
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppTheme.spacingLg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Column(
              children: [
                Text(
                  'Solde total',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: isTablet ? 16 : 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: AppTheme.spacingXs),
                Text(
                  '${widget.user.balance.toStringAsFixed(0)} FCFA',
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
          
          // Statistiques détaillées
          Row(
            children: [
              Expanded(
                child: _buildStatItem(
                  'Demandes en cours',
                  statsProvider.pendingRequests.toString(),
                  AppColors.warning,
                  Icons.pending_actions_rounded,
                ),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: _buildStatItem(
                  'Traitées aujourd\'hui',
                  statsProvider.totalProcessed.toString(),
                  AppColors.success,
                  Icons.check_circle_outline_rounded,
                ),
              ),
            ],
          ),
          
          if (statsProvider.errorMessage != null) ...[
            SizedBox(height: AppTheme.spacingSm),
            Container(
              padding: EdgeInsets.all(AppTheme.spacingSm),
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: AppColors.error, size: 16),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'Erreur lors du chargement des statistiques',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  },
);
}
Widget _buildStatItem(String label, String value, Color color, IconData icon) {
return Container(
padding: EdgeInsets.all(AppTheme.spacingMd),
decoration: BoxDecoration(
color: color.withOpacity(0.1),
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
child: Column(
children: [
Icon(icon, color: color, size: 24),
SizedBox(height: AppTheme.spacingXs),
Text(
value,
style: TextStyle(
fontSize: 20,
fontWeight: FontWeight.w800,
color: color,
),
),
SizedBox(height: AppTheme.spacing2xs),
Text(
label,
style: TextStyle(
fontSize: 11,
color: AppColors.textSecondary,
fontWeight: FontWeight.w500,
),
textAlign: TextAlign.center,
),
],
),
);
}
Widget _buildQuickActions(bool isTablet) {
final actions = [
{
'title': 'Clients',
'subtitle': 'Gérer les clients',
'icon': Icons.people_rounded,
'color': AppColors.lavender,
'onTap': () => Navigator.push(
context,
MaterialPageRoute(
builder: (context) => ClientsManagementScreen(merchant: widget.user),
),
),
},
{
'title': 'Historique',
'subtitle': 'Voir les transactions',
'icon': Icons.history_rounded,
'color': AppColors.emerald,
'onTap': () => Navigator.push(
context,
MaterialPageRoute(
builder: (context) => TransactionHistoryScreen(user: widget.user),
),
),
},
];
return Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      'Actions rapides',
      style: TextStyle(
        fontSize: isTablet ? 20 : 18,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    ),
    SizedBox(height: AppTheme.spacingMd),
    Row(
      children: actions.map((action) => 
        Expanded(
          child: Container(
            margin: EdgeInsets.only(right: actions.last == action ? 0 : AppTheme.spacingMd),
            child: _buildActionCard(action, isTablet),
          ),
        ),
      ).toList(),
    ),
  ],
);
}
Widget _buildActionCard(Map<String, dynamic> action, bool isTablet) {
return GlassCard(
onTap: action['onTap'],
child: Column(
children: [
Container(
padding: EdgeInsets.all(AppTheme.spacingMd),
decoration: BoxDecoration(
gradient: LinearGradient(
colors: [
action['color'].withOpacity(0.2),
action['color'].withOpacity(0.1),
],
),
borderRadius: BorderRadius.circular(AppTheme.radiusLg),
),
child: Icon(
action['icon'],
color: action['color'],
size: isTablet ? 28 : 24,
),
),
SizedBox(height: AppTheme.spacingSm),
Text(
action['title'],
style: TextStyle(
fontSize: isTablet ? 16 : 14,
fontWeight: FontWeight.w600,
color: AppColors.textPrimary,
),
textAlign: TextAlign.center,
),
SizedBox(height: AppTheme.spacing2xs),
Text(
action['subtitle'],
style: TextStyle(
fontSize: isTablet ? 12 : 11,
color: AppColors.textSecondary,
),
textAlign: TextAlign.center,
),
],
),
);
}
Widget _buildResponsiveDrawer(BuildContext context) {
final size = MediaQuery.of(context).size;
final isSmallScreen = size.height < 700;
final isVerySmallScreen = size.height < 600;
return Drawer(
  width: size.width * 0.85,
  child: Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.primary, AppColors.amber],
      ),
    ),
    child: SafeArea(
      child: Column(
        children: [
          // Header avec informations merchant
          Container(
            padding: EdgeInsets.all(isVerySmallScreen ? AppTheme.spacingSm : AppTheme.spacingLg),
            child: Column(
              children: [
                Container(
                  width: isVerySmallScreen ? 50 : isSmallScreen ? 60 : 70,
                  height: isVerySmallScreen ? 50 : isSmallScreen ? 60 : 70,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    boxShadow: AppTheme.shadowMd,
                  ),
                  child: Icon(
                    Icons.business_rounded,
                    size: isVerySmallScreen ? 25 : isSmallScreen ? 30 : 35,
                    color: AppColors.primary,
                  ),
                ),
                SizedBox(height: isVerySmallScreen ? AppTheme.spacing2xs : AppTheme.spacingSm),
                Text(
                  widget.user.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isVerySmallScreen ? 14 : isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!isVerySmallScreen) SizedBox(height: AppTheme.spacing2xs),
                if (!isVerySmallScreen)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingXs,
                      vertical: AppTheme.spacing2xs,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      'Merchant Certifié',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isSmallScreen ? 10 : 12,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          
          // Menu items
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.radius2xl),
                  topRight: Radius.circular(AppTheme.radius2xl),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    SizedBox(height: isVerySmallScreen ? AppTheme.spacingXs : AppTheme.spacingMd),
                    _buildDrawerItem(
                      Icons.qr_code_scanner_rounded,
                      'Scanner QR',
                      () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (context) => QRScannerScreen()));
                      },
                      AppColors.accent,
                      isSmallScreen,
                    ),
                    _buildDrawerItem(
                      Icons.pending_actions_rounded,
                      'Demandes en attente',
                      () {
                        Navigator.pop(context);
                        _showPendingRequests();
                      },
                      AppColors.warning,
                      isSmallScreen,
                    ),
                    _buildDrawerItem(
                      Icons.people_rounded,
                      'Clients',
                      () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => ClientsManagementScreen(merchant: widget.user)
                        ));
                      },
                      AppColors.lavender,
                      isSmallScreen,
                    ),
                    _buildDrawerItem(
                      Icons.history_rounded,
                      'Historique',
                      () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => TransactionHistoryScreen(user: widget.user)
                        ));
                      },
                      AppColors.emerald,
                      isSmallScreen,
                    ),
                    _buildDrawerItem(
                      Icons.person_rounded,
                      'Profil',
                      () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => ProfileScreen(user: widget.user)
                        ));
                      },
                      AppColors.sky,
                      isSmallScreen,
                    ),
                    SizedBox(height: isVerySmallScreen ? AppTheme.spacingSm : AppTheme.spacingLg),
                    Consumer<AuthProvider>(
                      builder: (context, authProvider, child) {
                        return _buildDrawerItem(
                          Icons.logout_rounded,
                          'Se déconnecter',
                          authProvider.isLoading ? null : () async {
                            await authProvider.signOut();
                            if (context.mounted) {
                              Navigator.of(context).pushNamedAndRemoveUntil(
                                '/login',
                                (route) => false,
                              );
                            }
                          },
                          AppColors.textSecondary,
                          isSmallScreen,
                        );
                      },
                    ),
                    SizedBox(height: isVerySmallScreen ? AppTheme.spacingXs : AppTheme.spacingMd),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  ),
);
}
Widget _buildDrawerItem(IconData icon, String title, VoidCallback? onTap, Color color, [bool isSmallScreen = false]) {
return Container(
margin: EdgeInsets.symmetric(
horizontal: AppTheme.spacingMd,
vertical: isSmallScreen ? 1.0 : AppTheme.spacing2xs,
),
child: ListTile(
contentPadding: EdgeInsets.symmetric(
horizontal: AppTheme.spacingSm,
vertical: isSmallScreen ? 2.0 : AppTheme.spacingXs,
),
leading: Container(
padding: EdgeInsets.all(isSmallScreen ? 6.0 : AppTheme.spacingXs),
decoration: BoxDecoration(
color: color.withOpacity(0.1),
borderRadius: BorderRadius.circular(AppTheme.radiusSm),
),
child: Icon(
icon,
color: color,
size: isSmallScreen ? 16 : 20,
),
),
title: Text(
title,
style: TextStyle(
fontWeight: FontWeight.w600,
color: AppColors.textPrimary,
fontSize: isSmallScreen ? 12 : 14,
),
),
onTap: onTap,
shape: RoundedRectangleBorder(
borderRadius: BorderRadius.circular(AppTheme.radiusMd),
),
minVerticalPadding: isSmallScreen ? 2.0 : AppTheme.spacingXs,
visualDensity: isSmallScreen ? VisualDensity.compact : VisualDensity.standard,
),
);
}
void _showPendingRequests() {
final cashProvider = context.read<CashRequestsProvider>();
final pendingRequests = cashProvider.getPendingRequestsForMerchant(widget.user.accountNumber);
showDialog(
  context: context,
  builder: (context) => Dialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
    child: Container(
      width: MediaQuery.of(context).size.width * 0.95,
      height: MediaQuery.of(context).size.height * 0.8,
      padding: EdgeInsets.all(AppTheme.spacingLg),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.pending_actions_rounded, color: AppColors.warning),
              SizedBox(width: AppTheme.spacingSm),
              Expanded(
                child: Text(
                  'Demandes en attente (${pendingRequests.length})',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.close_rounded, color: AppColors.textSecondary),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          if (pendingRequests.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inbox_rounded, size: 64, color: AppColors.textSecondary),
                    SizedBox(height: AppTheme.spacingMd),
                    Text(
                      'Aucune demande en attente',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Les nouvelles demandes apparaîtront ici',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: pendingRequests.length,
                separatorBuilder: (context, index) => SizedBox(height: AppTheme.spacingMd),
                itemBuilder: (context, index) {
                  final request = pendingRequests[index];
                  return _buildExpandedCashRequestTile(request);
                },
              ),
            ),
          SizedBox(height: AppTheme.spacingMd),
          AnimatedButton(
            text: 'Fermer',
            onPressed: () => Navigator.pop(context),
            backgroundColor: AppColors.primary,
            width: double.infinity,
          ),
        ],
      ),
    ),
  ),
);
}
Widget _buildExpandedCashRequestTile(CashRequest request) {
final isWithdrawal = request.type == 'withdrawal';
return Container(
  padding: EdgeInsets.all(AppTheme.spacingLg),
  decoration: BoxDecoration(
    color: AppColors.surface,
    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
    border: Border.all(
      color: isWithdrawal ? AppColors.accent.withOpacity(0.3) : AppColors.success.withOpacity(0.3),
      width: 2,
    ),
    boxShadow: AppTheme.shadowMd,
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            padding: EdgeInsets.all(AppTheme.spacingSm),
            decoration: BoxDecoration(
              color: (isWithdrawal ? AppColors.accent : AppColors.success).withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Icon(
              isWithdrawal ? Icons.remove_circle_outline : Icons.add_circle_outline,
              color: isWithdrawal ? AppColors.accent : AppColors.success,
              size: 24,
            ),
          ),
          SizedBox(width: AppTheme.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.amount.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Client: ${request.userAccount}',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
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
      
      // Informations détaillées
      Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Column(
          children: [
            _buildDetailRow('Demande créée:', _formatDateTime(request.createdAt)),
            if (request.canExceedBalance)
              _buildDetailRow('Dépassement:', 'Autorisé', 
                valueColor: AppColors.warning, 
                valueIcon: Icons.warning_rounded
              ),
          ],
        ),
      ),

      SizedBox(height: AppTheme.spacingLg),
      
      // Boutons d'action
      if (isWithdrawal) ...[
        AnimatedButton(
          text: '🔐 Traiter la Demande',
          onPressed: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => MerchantValidationScreen(
                  request: request,
                  merchant: widget.user,
                ),
              ),
            );
          },
          backgroundColor: AppColors.primary,
          width: double.infinity,
          height: 48,
        ),
      ] else ...[
        Row(
          children: [
            Expanded(
              child: AnimatedButton(
                text: 'Valider',
                onPressed: () => _validateDepositRequest(request),
                backgroundColor: AppColors.success,
                height: 48,
              ),
            ),
            SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: AnimatedButton(
                text: 'Refuser',
                onPressed: () => _rejectDepositRequest(request),
                backgroundColor: AppColors.error,
                height: 48,
              ),
            ),
          ],
        ),
      ],
    ],
  ),
);
}
Widget _buildDetailRow(String label, String value, {Color? valueColor, IconData? valueIcon}) {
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
),
),
],
),
],
),
);
}
void _showDepositValidationDialog(CashRequest request) {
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
child: Icon(Icons.add_circle_outline, size: 48, color: AppColors.success),
),
SizedBox(height: AppTheme.spacingMd),
Text(
'Valider le Dépôt',
style: TextStyle(
fontSize: 18,
fontWeight: FontWeight.w700,
color: AppColors.textPrimary,
),
),
SizedBox(height: AppTheme.spacingMd),
Text(
'Montant: ${request.amount.toStringAsFixed(0)} FCFA',
style: TextStyle(
fontSize: 16,
fontWeight: FontWeight.w600,
color: AppColors.success,
),
),
SizedBox(height: AppTheme.spacingXs),
Text(
'Confirmez-vous la réception du cash physique de ce client ?',
style: TextStyle(
fontSize: 14,
color: AppColors.textSecondary,
),
textAlign: TextAlign.center,
),
SizedBox(height: AppTheme.spacingXl),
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
text: 'Valider',
onPressed: () {
Navigator.pop(context);
_validateDepositRequest(request);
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
void _validateDepositRequest(CashRequest request) async {
final cashProvider = context.read<CashRequestsProvider>();
    final qrCode = 'CASH_DEPOSIT:' +
                 '${request.id}:' +        // ID de la demande
                 '${request.userAccount}:' + // Compte de l'utilisateur
                 '${request.amount}:' +      // Montant
                 '${DateTime.now().millisecondsSinceEpoch}'; 

final success = await cashProvider.updateCashRequestStatus(
  request.id,
  'validated',
  qrCode: qrCode,
);

if (success) {
  _showSuccessSnackBar('Dépôt validé! Le client peut maintenant utiliser son QR code.');
} else {
  _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors de la validation');
}
}
void _rejectDepositRequest(CashRequest request) async {
final cashProvider = context.read<CashRequestsProvider>();
final success = await cashProvider.updateCashRequestStatus(request.id, 'rejected');

if (success) {
  _showErrorSnackBar('Demande de dépôt rejetée.');
} else {
  _showErrorSnackBar(cashProvider.errorMessage ?? 'Erreur lors du rejet');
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

String _getTimeAgo(DateTime dateTime) {
final now = DateTime.now();
final difference = now.difference(dateTime);
if (difference.inMinutes < 1) {
  return 'à l\'instant';
} else if (difference.inMinutes < 60) {
  return '${difference.inMinutes} min';
} else if (difference.inHours < 24) {
  return '${difference.inHours}h';
} else {
  return '${difference.inDays}j';
}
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