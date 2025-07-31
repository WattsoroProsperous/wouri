// main.dart
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/providers/transaction_providers.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/utils/qr_expiration_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import 'providers/app_providers.dart';
import 'screens/login_screen.dart';
import 'screens/trusted_company_dashboard.dart';
import 'screens/user_dashboard.dart';
// ⭐ AJOUT : Import manquant pour DatabaseService
import 'services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  CashRequestExpirationService().startExpirationWatcher();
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
    if (kDebugMode) {
      print('📄 Début de l\'initialisation...');
    }

    // Étape 1: Chargement du fichier .env avec gestion multi-plateforme
    String? supabaseUrl;
    String? supabaseAnonKey;
    
    try {
      // Méthode 1: Essayer de charger le .env depuis la racine
      await dotenv.load(fileName: ".env");
      
      supabaseUrl = dotenv.env['SUPABASE_URL']?.trim();
      supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      
      if (kDebugMode) {
        print('✅ Fichier .env chargé avec succès depuis la racine');
        print('🔍 Variables trouvées: ${dotenv.env.keys.length}');
      }
    } catch (envError) {
      if (kDebugMode) {
        print('⚠️ Erreur chargement .env depuis racine: $envError');
        print('🔄 Tentative de chargement alternatif...');
      }
      
      try {
        // Méthode 2: Essayer depuis assets/
        await dotenv.load(fileName: "assets/.env");
        
        supabaseUrl = dotenv.env['SUPABASE_URL']?.trim();
        supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
        
        if (kDebugMode) {
          print('✅ Fichier .env chargé depuis assets/');
        }
      } catch (assetsError) {
        if (kDebugMode) {
          print('⚠️ Erreur chargement depuis assets: $assetsError');
          print('🔄 Utilisation des variables d\'environnement système...');
        }
        
        // Méthode 3: Variables d'environnement système (fallback)
        supabaseUrl = const String.fromEnvironment('SUPABASE_URL', defaultValue: '');
        supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
        
        if (kDebugMode) {
          print('🔍 Variables système trouvées: URL=${supabaseUrl.isNotEmpty}, KEY=${supabaseAnonKey.isNotEmpty}');
        }
      }
    }

    // Étape 2: Vérification des variables d'environnement
    if (kDebugMode) {
      print('🔗 SUPABASE_URL configurée: ${supabaseUrl != null && supabaseUrl.isNotEmpty}');
      print('🔑 SUPABASE_ANON_KEY configurée: ${supabaseAnonKey != null && supabaseAnonKey.isNotEmpty}');
      if (supabaseUrl != null && supabaseUrl.isNotEmpty) {
        print('🌐 URL Supabase: ${supabaseUrl.substring(0, 30)}...');
      }
    }

    if (supabaseUrl == null || supabaseUrl.isEmpty) {
      throw Exception(_getEnvSetupInstructions('SUPABASE_URL', 'https://votre-projet-id.supabase.co'));
    }

    if (supabaseAnonKey == null || supabaseAnonKey.isEmpty) {
      throw Exception(_getEnvSetupInstructions('SUPABASE_ANON_KEY', 'votre_clé_anonyme_supabase'));
    }

    // Étape 3: Validation du format de l'URL
    if (!supabaseUrl.startsWith('https://')) {
      throw Exception('SUPABASE_URL doit commencer par https://\n\n'
          'Format correct: https://votre-projet-id.supabase.co');
    }

    if (!supabaseUrl.contains('.supabase.co')) {
      throw Exception('SUPABASE_URL semble invalide\n\n'
          'Format attendu: https://votre-projet-id.supabase.co');
    }

    // Étape 4: Validation basique de la clé JWT
    if (!supabaseAnonKey.startsWith('eyJ')) {
      throw Exception('SUPABASE_ANON_KEY semble invalide\n\n'
          'La clé doit commencer par "eyJ" (format JWT)');
    }

    if (kDebugMode) {
      print('🚀 Initialisation de Supabase...');
    }

    // Étape 5: Initialisation de Supabase
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: kDebugMode,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
      realtimeClientOptions: const RealtimeClientOptions(
        logLevel: kDebugMode ? RealtimeLogLevel.info : RealtimeLogLevel.error,
      ),
    );

    if (kDebugMode) {
      print('✅ Client Supabase initialisé');
    }

    // Étape 6: Test de connexion basique
    try {
      // Test simple sans nécessiter de table spécifique
      final response = await Supabase.instance.client.rpc('ping').timeout(
        const Duration(seconds: 10),
      );
      if (kDebugMode) {
        print('📡 Test de connexion réussi');
      }
    } catch (testError) {
      // Si la fonction ping n'existe pas, essayons un autre test
      try {
        await Supabase.instance.client.from('users').select('count').limit(0).timeout(
          const Duration(seconds: 10),
        );
        if (kDebugMode) {
          print('📡 Test de connexion alternatif réussi');
        }
      } catch (altTestError) {
        if (kDebugMode) {
          print('⚠️ Tests de connexion échoués, mais Supabase est initialisé');
        }
        // Ne pas échouer ici, car le test peut échouer si les tables n'existent pas encore
      }
    }

    setState(() {
      _isSupabaseInitialized = true;
      _isInitializing = false;
    });

    if (kDebugMode) {
      print('🎉 Initialisation complète réussie!');
    }

  } catch (e, stackTrace) {
    if (kDebugMode) {
      print('❌ Erreur initialisation Supabase: $e');
      print('📍 Stack trace: $stackTrace');
    }

    String errorMessage = _getDetailedErrorMessage(e);

    setState(() {
      _initializationError = errorMessage;
      _isSupabaseInitialized = false;
      _isInitializing = false;
    });
  }
}

// Nouvelle méthode utilitaire pour les instructions de configuration
String _getEnvSetupInstructions(String variableName, String example) {
  return '''$variableName manquante

📱 Pour MOBILE et WEB:
1. Créez le fichier .env à la racine du projet (même niveau que pubspec.yaml)
2. Ajoutez dans .env:
   $variableName=$example

3. Dans pubspec.yaml:
   flutter:
     assets:
       - .env

4. Exécutez:
   flutter clean
   flutter pub get
   flutter run

💡 Alternative pour MOBILE uniquement:
Utilisez les variables de compilation:
flutter run --dart-define=$variableName=$example''';
}

  String _getDetailedErrorMessage(dynamic error) {
    final errorString = error.toString().toLowerCase();
    
    if (error.runtimeType.toString().contains('FileNotFoundError') ||
        errorString.contains('unable to load asset') ||
        errorString.contains('asset not found') ||
        errorString.contains('filesystemexception')) {
      return 'Fichier .env introuvable ou non accessible\n\n'
          'Solutions:\n'
          '1. Vérifiez que le fichier .env existe à la racine\n'
          '2. Ajoutez dans pubspec.yaml:\n'
          '   flutter:\n'
          '     assets:\n'
          '       - .env\n'
          '3. Exécutez: flutter clean && flutter pub get\n'
          '4. Redémarrez l\'application';
    }
    
    if (errorString.contains('supabase_url')) {
      return 'URL Supabase manquante ou invalide\n\n'
          'Ajoutez dans .env:\n'
          'SUPABASE_URL=https://votre-projet.supabase.co';
    }
    
    if (errorString.contains('supabase_anon_key')) {
      return 'Clé Supabase manquante ou invalide\n\n'
          'Ajoutez dans .env:\n'
          'SUPABASE_ANON_KEY=votre_clé_jwt';
    }
    
    if (errorString.contains('invalid jwt') || errorString.contains('malformed')) {
      return 'Clé JWT Supabase invalide\n\n'
          'Vérifiez votre SUPABASE_ANON_KEY dans .env\n'
          'Obtenez-la depuis votre tableau de bord Supabase';
    }
    
    if (errorString.contains('failed host lookup') || 
        errorString.contains('network') ||
        errorString.contains('connection')) {
      return 'Erreur de connexion réseau\n\n'
          'Vérifiez:\n'
          '• Votre connexion internet\n'
          '• L\'URL Supabase\n'
          '• Les paramètres de firewall';
    }

    if (errorString.contains('already initialized')) {
      return 'Supabase déjà initialisé\n\nRedémarrez l\'application';
    }
    
    return 'Erreur de configuration:\n${error.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    // ⭐ CORRECTION MAJEURE: MultiProvider TOUJOURS présent, même pendant l'initialisation
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CashRequestsProvider()),
        ChangeNotifierProvider(create: (_) => ThirdPartyPaymentProvider()),
        ChangeNotifierProvider(create: (_) => BankTransferProvider()),
        ChangeNotifierProvider(create: (_) => TransactionsProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
        ChangeNotifierProvider(create: (_) => MerchantStatsProvider()),
        ChangeNotifierProvider(create: (_) => TrustedContactsProvider()),
      ],
      child: MaterialApp(
        title: 'Cash Management',
        theme: AppTheme.lightTheme,
        home: _buildAppContent(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }

  Widget _buildAppContent() {
    // Si Supabase n'est pas initialisé, afficher l'écran de chargement ou d'erreur
    if (!_isSupabaseInitialized) {
      return _initializationError != null ? _buildErrorScreen() : _buildLoadingScreen();
    }

    // ⭐ SIMPLIFICATION: Supabase est initialisé, afficher AuthWrapper directement
    return const AuthWrapper();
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
              SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                  strokeWidth: 3,
                ),
              ),
              const SizedBox(height: 24),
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
                'Configuration de Supabase...',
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
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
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
                      Icons.warning_rounded,
                      size: 40,
                      color: Color(0xFFE53E3E),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Configuration Supabase',
                    style: TextStyle(
                      fontSize: 24,
                      color: Color(0xFF1A202C),
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Text(
                      _initializationError!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF2D3748),
                        height: 1.5,
                      ),
                      textAlign: TextAlign.left,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isInitializing ? null : _initializeSupabase,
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
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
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
  final DatabaseService _databaseService = DatabaseService();

  @override
  void initState() {
    super.initState();
    _providerManager = ProviderManager();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAuth();
    });
  }

  // ⭐ NOUVELLE MÉTHODE: Initialisation avec attente de Supabase
  Future<void> _initializeAuth() async {
    try {
      // Attendre que Supabase soit complètement prêt
      print('⏳ Attente de la disponibilité de Supabase...');
      final isReady = await _databaseService.waitForSupabase(maxAttempts: 20);
      
      if (!isReady) {
        print('❌ Supabase non disponible après l\'attente');
        return;
      }
      
      print('✅ Supabase prêt, vérification du statut d\'authentification...');
      
      // Maintenant, vérifier le statut d'authentification
      if (mounted) {
        await context.read<AuthProvider>().checkAuthStatus();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur lors de l\'initialisation auth: $e');
      }
    }
  }

  @override
  void dispose() {
    _providerManager.dispose();
    super.dispose();
  }

  // ⭐ MÉTHODE AMÉLIORÉE: Configuration des providers temps réel avec vérification
  Future<void> _setupRealtimeProviders(User user) async {
    try {
      // Vérifier que Supabase est toujours disponible
      if (!_databaseService.isSupabaseAvailable) {
        print('⚠️ Supabase non disponible pour la configuration temps réel');
        return;
      }

      print('🔧 Configuration des providers temps réel pour ${user.name}...');

      final userProvider = context.read<UserProvider>();
      final cashRequestsProvider = context.read<CashRequestsProvider>();
      final transactionsProvider = context.read<TransactionsProvider>();
      final merchantStatsProvider = context.read<MerchantStatsProvider>();

      // ⭐ AJOUT: Petit délai pour s'assurer que tout est prêt
      await Future.delayed(Duration(milliseconds: 200));

      userProvider.startWatching(user.accountNumber);
      transactionsProvider.startWatching(user.accountNumber);

      if (user.isTrustedCompany) {
        cashRequestsProvider.startWatching(merchantId: user.id);
        merchantStatsProvider.startAutoRefresh(user.accountNumber);
      } else {
        cashRequestsProvider.startWatching(userAccount: user.accountNumber, merchantId: '');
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
          
          // ⭐ AMÉLIORATION: Configuration asynchrone des providers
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