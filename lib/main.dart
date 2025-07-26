// main.dart
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/supabase_config.dart';
import 'providers/app_providers.dart';
import 'screens/login_screen.dart';
import 'screens/trusted_company_dashboard.dart';
import 'screens/user_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Debug info (sans exposer les clés)
  if (kDebugMode) {
    print('🚀 Démarrage de Cash Management App');
    print('🌐 Platform: ${kIsWeb ? "Web" : "Mobile"}');
    print('🔧 Mode: ${kReleaseMode ? "Release" : "Debug"}');
  }
  
  runApp(const CashManagementApp());
}

class CashManagementApp extends StatefulWidget {
  const CashManagementApp({super.key});

  @override
  State<CashManagementApp> createState() => _CashManagementAppState();
}

class _CashManagementAppState extends State<CashManagementApp> {
  bool _isSupabaseInitialized = false;
  String? _initializationError;
  bool _isInitializing = false;

  @override
  void initState() {
    super.initState();
    _initializeSupabase();
  }

  Future<void> _initializeSupabase() async {
    if (_isInitializing) return;
    
    setState(() {
      _isInitializing = true;
      _initializationError = null;
    });

    try {
      await SupabaseConfig.initialize();
      
      // Vérifier la santé de la connexion
      final isHealthy = await SupabaseConfig.checkHealth();
      if (!isHealthy && kDebugMode) {
        print('⚠️ Connexion Supabase établie mais health check échoué');
      }
      
      if (mounted) {
        setState(() {
          _isSupabaseInitialized = true;
          _isInitializing = false;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur initialisation Supabase: $e');
      }
      
      if (mounted) {
        setState(() {
          _initializationError = _formatError(e);
          _isSupabaseInitialized = true; // Pour afficher l'écran d'erreur
          _isInitializing = false;
        });
      }
    }
  }

  String _formatError(dynamic error) {
    final errorStr = error.toString();
    
    // Messages d'erreur plus user-friendly
    if (errorStr.contains('SUPABASE_URL not defined')) {
      return kIsWeb 
        ? 'Configuration manquante pour la version web'
        : 'Fichier de configuration .env introuvable';
    }
    
    if (errorStr.contains('SUPABASE_ANON_KEY not defined')) {
      return 'Clés d\'authentification non configurées';
    }
    
    if (errorStr.contains('Invalid Supabase URL')) {
      return 'URL de configuration invalide';
    }
    
    if (errorStr.contains('network') || errorStr.contains('connection')) {
      return 'Problème de connexion réseau';
    }
    
    return kDebugMode ? errorStr : 'Erreur de configuration';
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSupabaseInitialized) {
      return MaterialApp(
        title: 'Cash Management',
        theme: AppTheme.lightTheme,
        home: _buildLoadingScreen(),
        debugShowCheckedModeBanner: false,
      );
    }

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => CashRequestsProvider()),
        ChangeNotifierProvider(create: (_) => TransactionsProvider()),
        ChangeNotifierProvider(create: (_) => PaymentRequestsProvider()),
        ChangeNotifierProvider(create: (_) => ContactsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
        ChangeNotifierProvider(create: (_) => MerchantStatsProvider()),
      ],
      child: MaterialApp(
        title: 'Cash Management',
        theme: AppTheme.lightTheme,
        home: _initializationError != null 
            ? _buildErrorScreen() 
            : const AuthWrapper(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF7FAFC),
              Color(0xFFEDF2F7),
              Colors.white,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo moderne
              Hero(
                tag: 'app_logo',
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.25),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              
              // Indicateur de chargement
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
              
              // Textes
              Text(
                'Initialisation sécurisée',
                style: TextStyle(
                  fontSize: 20,
                  color: const Color(0xFF1A202C),
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Configuration de la connexion...',
                style: const TextStyle(
                  fontSize: 14,
                  color: Color(0xFF718096),
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF7FAFC),
              Color(0xFFFED7D7),
            ],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Icône d'erreur
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFED7D7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFE53E3E).withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: const Icon(
                      Icons.security_outlined,
                      size: 40,
                      color: Color(0xFFE53E3E),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Titre
                  const Text(
                    'Configuration requise',
                    style: TextStyle(
                      fontSize: 24,
                      color: Color(0xFF1A202C),
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  
                  // Description
                  Text(
                    _initializationError!,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Color(0xFF718096),
                      height: 1.5,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  
                  // Instructions spécifiques
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FFF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF68D391)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: const Color(0xFF38A169),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Instructions :',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF38A169),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          kIsWeb
                            ? '• Buildez avec : flutter build web --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...\n• Ou configurez vos variables d\'environnement de déploiement'
                            : '• Créez un fichier .env à la racine du projet\n• Ajoutez vos clés Supabase dans ce fichier\n• Redémarrez l\'application',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF38A169),
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Bouton réessayer
                  ElevatedButton.icon(
                    onPressed: _isInitializing ? null : () {
                      _initializeSupabase();
                    },
                    icon: _isInitializing 
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(_isInitializing ? 'Reconnexion...' : 'Réessayer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    SupabaseConfig.dispose();
    super.dispose();
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late ProviderManager _providerManager;

  @override
  void initState() {
    super.initState();
    _providerManager = ProviderManager();
    
    // Vérifier le statut d'authentification au démarrage
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        context.read<AuthProvider>().checkAuthStatus();
      } catch (e) {
        if (kDebugMode) {
          print('Erreur lors de la vérification du statut auth: $e');
        }
      }
    });
  }

  @override
  void dispose() {
    _providerManager.dispose();
    super.dispose();
  }

  void _setupRealtimeProviders(User user) {
    try {
      final userProvider = context.read<UserProvider>();
      final cashRequestsProvider = context.read<CashRequestsProvider>();
      final transactionsProvider = context.read<TransactionsProvider>();
      final merchantStatsProvider = context.read<MerchantStatsProvider>();

      userProvider.startWatching(user.accountNumber);
      transactionsProvider.startWatching(user.accountNumber);

      if (user.isTrustedCompany) {
        cashRequestsProvider.startWatching(merchantId: user.id);
        merchantStatsProvider.startAutoRefresh(user.accountNumber);
      } else {
        cashRequestsProvider.startWatching(userAccount: user.accountNumber);
      }

      _providerManager.startHealthCheck([
        userProvider,
        cashRequestsProvider,
        transactionsProvider,
      ]);

      if (kDebugMode) {
        print('✅ Providers temps réel configurés pour ${user.name}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur configuration providers temps réel: $e');
      }
    }
  }

  void _stopRealtimeProviders() {
    try {
      final userProvider = context.read<UserProvider>();
      final cashRequestsProvider = context.read<CashRequestsProvider>();
      final transactionsProvider = context.read<TransactionsProvider>();
      final merchantStatsProvider = context.read<MerchantStatsProvider>();

      userProvider.stopWatching();
      cashRequestsProvider.stopWatching();
      transactionsProvider.stopWatching();
      merchantStatsProvider.stopAutoRefresh();
      _providerManager.stopHealthCheck();

      if (kDebugMode) {
        print('🛑 Providers temps réel arrêtés');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur arrêt providers temps réel: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        if (authProvider.isLoading) {
          return Scaffold(
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFF7FAFC),
                    Color(0xFFEDF2F7),
                    Colors.white,
                  ],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Hero(
                      tag: 'app_logo',
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.primary, AppColors.primary.withOpacity(0.8)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.25),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Authentification...',
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF718096),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (authProvider.isAuthenticated) {
          final user = authProvider.currentUser!;
          
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _setupRealtimeProviders(user);
          });
          
          if (user.isTrustedCompany) {
            return TrustedCompanyDashboard(user: user);
          } else {
            return UserDashboard(user: user);
          }
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _stopRealtimeProviders();
          });
        }

        return const LoginScreen();
      },
    );
  }
}