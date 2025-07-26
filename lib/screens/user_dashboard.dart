import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/screens/bank_transfert_screen.dart';
import 'package:cash_management_app/screens/payement_request_screen.dart';
import 'package:cash_management_app/screens/profile_screen.dart';
import 'package:cash_management_app/screens/qr_code_display_screen.dart';
import 'package:cash_management_app/screens/transaction_history_screen.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_providers.dart';
import '../main.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';
import '../screens/cash_request_screen.dart';


class UserDashboard extends StatefulWidget {
  final User user;

  const UserDashboard({super.key, required this.user});

  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard>
    with TickerProviderStateMixin {
  late AnimationController _balanceController;
  late Animation<double> _balanceAnimation;

  @override
  void initState() {
    super.initState();
    _balanceController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    _balanceAnimation = Tween<double>(
      begin: 0.0,
      end: widget.user.balance,
    ).animate(CurvedAnimation(
      parent: _balanceController,
      curve: Curves.easeOutCubic,
    ));
    
    _balanceController.forward();

    // Initialiser les providers et commencer l'écoute en temps réel
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeProviders();
    });
  }

  void _initializeProviders() {
    final cashRequestsProvider = context.read<CashRequestsProvider>();
    final transactionsProvider = context.read<TransactionsProvider>();
    final authProvider = context.read<AuthProvider>();

    // Commencer l'écoute en temps réel
    cashRequestsProvider.startWatching(userAccount: widget.user.accountNumber);
    transactionsProvider.startWatching(widget.user.accountNumber);

    // Charger les données initiales
    cashRequestsProvider.loadCashRequests(userAccount: widget.user.accountNumber);
    transactionsProvider.loadTransactions(widget.user.accountNumber);

    // Écouter les changements d'utilisateur en temps réel
    authProvider.refreshUser();
  }

  @override
  void dispose() {
    _balanceController.dispose();
    // Arrêter l'écoute en temps réel
    context.read<CashRequestsProvider>().stopWatching();
    context.read<TransactionsProvider>().stopWatching();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(isTablet),
      drawer: _buildDrawer(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeHeader(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildBalanceCard(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildQRReadyRequestsCard(isTablet),
            SizedBox(height: AppTheme.spacingLg),
            _buildQuickActions(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildAccountInfo(isTablet),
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
          colors: [AppColors.primary, AppColors.secondary],
        ).createShader(bounds),
        child: Text(
          'Cash Management',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: isTablet ? 24 : 20,
            color: Colors.white,
          ),
        ),
      ),
      actions: [
        Container(
          margin: EdgeInsets.only(right: AppTheme.spacingMd),
          child: Consumer<CashRequestsProvider>(
            builder: (context, provider, child) {
              final readyRequests = provider.getReadyRequestsForUser(widget.user.accountNumber);
              final hasNotifications = readyRequests.isNotEmpty;
              
              return IconButton(
                icon: Stack(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingXs),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withOpacity(0.1),
                            AppColors.secondary.withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(Icons.notifications_rounded, color: AppColors.primary, size: 20),
                    ),
                    if (hasNotifications)
                      Positioned(
                        right: 0,
                        top: 0,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
                onPressed: () => _showNotifications(),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeHeader(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bonjour, ${currentUser.name.split(' ').first} 👋',
              style: TextStyle(
                fontSize: isTablet ? 28 : 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacing2xs),
            Text(
              'Gérez votre cash en toute simplicité',
              style: TextStyle(
                fontSize: isTablet ? 16 : 14,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBalanceCard(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(isTablet ? AppTheme.spacingXl : AppTheme.spacingLg),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: currentUser.balance >= 0 
                ? [AppColors.primary, AppColors.primaryDark]
                : [AppColors.error, AppColors.error.withOpacity(0.8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
            boxShadow: [
              BoxShadow(
                color: (currentUser.balance >= 0 ? AppColors.primary : AppColors.error).withOpacity(0.3),
                blurRadius: 25,
                offset: Offset(0, 15),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingSm),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_rounded,
                      size: isTablet ? 28 : 24,
                      color: Colors.white,
                    ),
                  ),
                  Spacer(),
                  if (currentUser.balance < 0)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        'DÉBITEUR',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  GestureDetector(
                    onTap: () => authProvider.refreshUser(),
                    child: Icon(
                      Icons.refresh_rounded,
                      color: Colors.white.withOpacity(0.7),
                      size: 20,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingLg),
              Text(
                currentUser.balance >= 0 ? 'Solde disponible' : 'Solde débiteur',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: isTablet ? 16 : 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                '${currentUser.balance.toStringAsFixed(0)} FCFA',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: isTablet ? 32 : 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQRReadyRequestsCard(bool isTablet) {
    return Consumer<CashRequestsProvider>(
      builder: (context, provider, child) {
        if (provider.isLoading) {
          return SizedBox.shrink();
        }

        final readyRequests = provider.getReadyRequestsForUser(widget.user.accountNumber);

        if (readyRequests.isEmpty) {
          return SizedBox.shrink();
        }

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
                        colors: [AppColors.success.withOpacity(0.2), AppColors.success.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.qr_code_rounded, color: AppColors.success, size: isTablet ? 28 : 24),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Expanded(
                    child: Text(
                      'QR Codes Prêts',
                      style: TextStyle(
                        fontSize: isTablet ? 20 : 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                    ),
                    child: Text(
                      '${readyRequests.length}',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Vous avez ${readyRequests.length} QR code(s) prêt(s) pour vos transactions. Présentez-les au merchant pour finaliser.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              SizedBox(height: AppTheme.spacingLg),
              ...readyRequests.map((request) => _buildReadyRequestTile(request)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReadyRequestTile(CashRequest request) {
    final isWithdrawal = request.type == 'withdrawal';
    
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
      padding: EdgeInsets.all(AppTheme.spacingMd),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppColors.success.withOpacity(0.2)),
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
              size: 16,
            ),
          ),
          SizedBox(width: AppTheme.spacingSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${isWithdrawal ? 'Retrait' : 'Dépôt'} - ${request.finalAmount.toStringAsFixed(0)} FCFA',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Chez ${request.merchantName}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (request.status == 'qr_generated')
                  Text(
                    '⚠️ Transaction non finalisée',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.warning,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          AnimatedButton(
            text: 'Voir QR',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QRCodeDisplayScreen(
                  request: request,
                  user: widget.user,
                ),
              ),
            ),
            backgroundColor: AppColors.success,
            height: 32,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(bool isTablet) {
    final actions = [
      {
        'title': 'Dépôt',
        'subtitle': 'Déposer du cash',
        'icon': Icons.add_circle_outline_rounded,
        'color': AppColors.success,
        'onTap': () => _requestCashDeposit(),
      },
      {
        'title': 'Retrait',
        'subtitle': 'Retirer du cash',
        'icon': Icons.remove_circle_outline_rounded,
        'color': AppColors.accent,
        'onTap': () => _requestCashWithdrawal(),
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

  Widget _buildAccountInfo(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final currentUser = authProvider.currentUser ?? widget.user;
        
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
                        colors: [AppColors.sky.withOpacity(0.2), AppColors.sky.withOpacity(0.1)],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Icon(Icons.account_circle_rounded, color: AppColors.sky, size: isTablet ? 24 : 20),
                  ),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Informations du compte',
                    style: TextStyle(
                      fontSize: isTablet ? 20 : 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Numéro de compte:',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          currentUser.accountNumber,
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppTheme.spacingXs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Zone:',
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          currentUser.location,
                          style: TextStyle(
                            fontSize: isTablet ? 14 : 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDrawer(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.height < 700;
    
    return Drawer(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.primary, AppColors.primaryDark],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingLg),
                child: Consumer<AuthProvider>(
                  builder: (context, authProvider, child) {
                    final currentUser = authProvider.currentUser ?? widget.user;
                    
                    return Column(
                      children: [
                        Container(
                          width: isSmallScreen ? 60 : 70,
                          height: isSmallScreen ? 60 : 70,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                            boxShadow: AppTheme.shadowMd,
                          ),
                          child: Icon(
                            Icons.person_rounded,
                            size: isSmallScreen ? 30 : 35,
                            color: AppColors.primary,
                          ),
                        ),
                        SizedBox(height: AppTheme.spacingSm),
                        Text(
                          currentUser.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isSmallScreen ? 16 : 18,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: AppTheme.spacing2xs),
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
                            currentUser.accountNumber,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isSmallScreen ? 11 : 12,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'monospace',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppTheme.radius2xl),
                      topRight: Radius.circular(AppTheme.radius2xl),
                    ),
                  ),
                  child: Column(
                    children: [
                      SizedBox(height: AppTheme.spacingMd),
                      _buildDrawerItem(
                        Icons.payment_rounded,
                        'Demande de paiement',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => PaymentRequestScreen(user: widget.user)),
                          );
                        },
                        AppColors.amber,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.account_balance_rounded,
                        'Demande de virement',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => BankTransferScreen(user: widget.user)),
                          );
                        },
                        AppColors.sky,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.history_rounded,
                        'Historique',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => TransactionHistoryScreen(user: widget.user)),
                          );
                        },
                        AppColors.emerald,
                        isSmallScreen,
                      ),
                      _buildDrawerItem(
                        Icons.person_rounded,
                        'Profil',
                        () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => ProfileScreen(user: widget.user)),
                          );
                        },
                        AppColors.rose,
                        isSmallScreen,
                      ),
                      Spacer(),
                      _buildDrawerItem(
                        Icons.logout_rounded,
                        'Se déconnecter',
                        () async {
                          Navigator.pop(context);
                          await context.read<AuthProvider>().signOut();
                        },
                        AppColors.error,
                        isSmallScreen,
                      ),
                      SizedBox(height: AppTheme.spacingMd),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap, Color color, [bool isSmallScreen = false]) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: AppTheme.spacingMd,
        vertical: AppTheme.spacing2xs,
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: isSmallScreen ? AppTheme.spacing2xs : AppTheme.spacingXs,
        ),
        leading: Container(
          padding: EdgeInsets.all(AppTheme.spacingXs),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
          ),
          child: Icon(
            icon,
            color: color,
            size: isSmallScreen ? 18 : 20,
          ),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontSize: isSmallScreen ? 13 : 14,
          ),
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        minVerticalPadding: isSmallScreen ? AppTheme.spacing2xs : AppTheme.spacingXs,
      ),
    );
  }

  void _requestCashDeposit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CashRequestScreen(
          user: widget.user,
          requestType: 'deposit',
        ),
      ),
    );
  }

  void _requestCashWithdrawal() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CashRequestScreen(
          user: widget.user,
          requestType: 'withdrawal',
        ),
      ),
    );
  }

  void _showNotifications() {
    final readyRequests = context.read<CashRequestsProvider>().getReadyRequestsForUser(widget.user.accountNumber);
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications_rounded, color: AppColors.primary),
                  SizedBox(width: AppTheme.spacingSm),
                  Text(
                    'Notifications',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacingMd),
              if (readyRequests.isNotEmpty) ...[
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(color: AppColors.success.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.qr_code_rounded, color: AppColors.success, size: 24),
                      SizedBox(width: AppTheme.spacingSm),
                      Expanded(
                        child: Text(
                          'Vous avez ${readyRequests.length} QR code(s) prêt(s). Présentez-les au merchant pour finaliser vos transactions.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Text(
                  'Aucune nouvelle notification',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              SizedBox(height: AppTheme.spacingLg),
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
}