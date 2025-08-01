import 'dart:async';

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/phone_utils.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../services/custom_auth_service.dart';
import '../services/database_service.dart';

class AuthProvider with ChangeNotifier {
  // Services avec initialisation paresseuse pour éviter l'erreur Supabase
  CustomAuthService? _authService;
  DatabaseService? _databaseService;
  
  // ⭐ NOUVEAU : Flag pour éviter les initialisations multiples
  bool _isInitializing = false;
  
  // ⭐ CORRECTION : Getters asynchrones pour les services
  Future<CustomAuthService> get authService async {
    if (_authService == null) {
      await _ensureSupabaseInitializedAsync();
      _authService = CustomAuthService();
    }
    return _authService!;
  }
  
  Future<DatabaseService> get databaseService async {
    if (_databaseService == null) {
      await _ensureSupabaseInitializedAsync();
      _databaseService = DatabaseService();
    }
    return _databaseService!;
  }

  User? _currentUser;
  AuthSession? _currentSession;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _sessionWatcher;

  // Getters
  User? get currentUser => _currentUser;
  AuthSession? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  // ⭐ CORRECTION : Simplification du getter d'authentification
  bool get isAuthenticated => _currentUser != null && _currentSession != null;
  String? get errorMessage => _errorMessage;

  // Getters pour la session
  bool get hasValidSession => _currentSession != null && !_currentSession!.isExpired;
  Duration? get sessionTimeRemaining {
    if (_currentSession == null) return null;
    final now = DateTime.now();
    if (now.isAfter(_currentSession!.expiresAt)) return null;
    return _currentSession!.expiresAt.difference(now);
  }

  // =====================================================
  // VÉRIFICATION DE SUPABASE AMÉLIORÉE
  // =====================================================

  bool _isSupabaseInitialized() {
    try {
      // Test simple et fiable : vérifier que les services de base sont accessibles
      final client = Supabase.instance.client;
      
      // Test d'accès au service d'authentification
      final _ = client.auth;
      
      if (kDebugMode) {
        print('✅ Supabase vérifié comme initialisé');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Supabase non initialisé: $e');
        print('📍 Type d\'erreur: ${e.runtimeType}');
      }
      return false;
    }
  }

  // ⭐ NOUVELLE MÉTHODE : Vérification asynchrone avec attente
  Future<void> _ensureSupabaseInitializedAsync() async {
    if (_isInitializing) {
      // Si une initialisation est en cours, attendre qu'elle se termine
      int attempts = 0;
      while (_isInitializing && attempts < 50) { // Max 5 secondes
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
      }
    }

    if (_isSupabaseInitialized()) {
      return;
    }

    _isInitializing = true;
    
    try {
      // Attendre que Supabase soit complètement initialisé
      final success = await _waitForSupabaseInitialization(maxAttempts: 20);
      
      if (!success) {
        throw Exception('Supabase initialization timeout. Please restart the app.');
      }
      
      // Attendre un peu plus pour s'assurer que tout est prêt
      await Future.delayed(const Duration(milliseconds: 200));
      
      if (kDebugMode) {
        print('✅ Supabase complètement initialisé et prêt');
      }
      
    } finally {
      _isInitializing = false;
    }
  }

  // ⭐ ANCIENNE MÉTHODE : Gardée pour compatibilité mais modifiée
  void _ensureSupabaseInitialized() {
    if (!_isSupabaseInitialized()) {
      final error = 'Service en cours d\'initialisation. Veuillez patienter quelques secondes.';
      if (kDebugMode) {
        print('🚨 $error');
      }
      throw Exception(error);
    }
  }

  // Méthode pour attendre l'initialisation AMÉLIORÉE
  Future<bool> _waitForSupabaseInitialization({int maxAttempts = 20}) async {
    for (int i = 0; i < maxAttempts; i++) {
      if (_isSupabaseInitialized()) {
        if (kDebugMode) {
          print('✅ Supabase disponible après ${i + 1} tentative(s)');
        }
        return true;
      }
      
      if (kDebugMode) {
        print('⏳ Tentative ${i + 1}/$maxAttempts - Attente de Supabase...');
      }
      
      // Attente progressive (plus longue au début)
      final waitTime = i < 5 ? 500 : 200;
      await Future.delayed(Duration(milliseconds: waitTime));
    }
    
    if (kDebugMode) {
      print('❌ Supabase toujours non disponible après $maxAttempts tentatives');
    }
    return false;
  }

  // =====================================================
  // MÉTHODES D'AUTHENTIFICATION CORRIGÉES
  // =====================================================

  /// Connexion avec numéro de téléphone et mot de passe
  Future<bool> signInWithPhone(String phone, String password) async {
    _setLoading(true);
    _clearError();

    try {
      // ⭐ CORRECTION : Attendre l'initialisation asynchrone
      await _ensureSupabaseInitializedAsync();

      // Détecter automatiquement le pays ou utiliser +225 par défaut
      String countryCode = PhoneUtils.extractCountryCode(phone) ?? '+225';
      
      // Validation des entrées avec le code pays
      final validation = UserValidatorWestAfrica.validateSignInData(
        phone: phone,
        password: password,
        countryCode: countryCode,
      );

      if (!validation.isValid) {
        _setError(validation.errors.first);
        return false;
      }

      // Normaliser le numéro de téléphone
      final normalizedPhone = PhoneUtils.normalizePhoneNumber(phone, defaultCountryCode: countryCode);

      if (kDebugMode) {
        print('🔐 Tentative de connexion avec téléphone: $normalizedPhone');
      }

      // ⭐ CORRECTION : Utiliser await pour obtenir le service
      final authSvc = await authService;
      final result = await authSvc.signInWithPhone(normalizedPhone, password);

      if (result.success && result.user != null) {
        _currentUser = result.user;
        _currentSession = result.session;
        
        // Démarrer la surveillance de session
        _startSessionWatcher();
        
        if (kDebugMode) {
          print('✅ Connexion réussie: ${_currentUser!.name}');
        }
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Erreur de connexion');
        return false;
      }

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signInWithPhone: $e');
        print('📍 Stack trace: ${StackTrace.current}');
      }
      _setError(_getReadableError(e.toString()));
      return false;
    }
  }

  /// Inscription avec numéro de téléphone
  Future<bool> signUpWithPhone({
    required String phone,
    required String password,
    required String name,
    required String location,
    required bool isTrustedCompany,
    String? email,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // ⭐ CORRECTION : Attendre l'initialisation asynchrone
      await _ensureSupabaseInitializedAsync();

      // Détecter automatiquement le pays ou utiliser +225 par défaut
      String countryCode = PhoneUtils.extractCountryCode(phone) ?? '+225';
      
      // Validations avec le code pays
      final validation = UserValidatorWestAfrica.validateSignUpData(
        phone: phone,
        password: password,
        name: name,
        location: location,
        email: email,
        countryCode: countryCode,
      );

      if (!validation.isValid) {
        _setError(validation.errors.first);
        return false;
      }

      // Normaliser le numéro de téléphone
      final normalizedPhone = PhoneUtils.normalizePhoneNumber(phone, defaultCountryCode: countryCode);

      // ⭐ CORRECTION : Utiliser await pour obtenir le service
      final authSvc = await authService;
      
      // Vérifier si le téléphone existe déjà
      final phoneExists = await authSvc.checkPhoneExists(normalizedPhone);
      if (phoneExists) {
        _setError('Ce numéro de téléphone est déjà utilisé');
        return false;
      }

      // Vérifier si l'email existe déjà (s'il est fourni)
      if (email != null && email.isNotEmpty) {
        final emailExists = await authSvc.checkEmailExists(email);
        if (emailExists) {
          _setError('Cet email est déjà utilisé');
          return false;
        }
      }

      if (kDebugMode) {
        print('📝 Tentative d\'inscription avec téléphone: $normalizedPhone');
      }

      // Utiliser le service d'authentification personnalisé
      final result = await authSvc.signUpWithPhone(
        phone: normalizedPhone,
        password: password,
        name: name.trim(),
        location: location.trim(),
        isTrustedCompany: isTrustedCompany,
        email: email?.trim(),
      );

      if (result.success && result.user != null) {
        _currentUser = result.user;
        _currentSession = result.session;
        
        // Démarrer la surveillance de session si connecté
        if (_currentSession != null) {
          _startSessionWatcher();
        }
        
        if (kDebugMode) {
          print('✅ Inscription réussie: ${_currentUser!.name}');
        }
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Erreur lors de la création du compte');
        return false;
      }

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signUpWithPhone: $e');
        print('📍 Stack trace: ${StackTrace.current}');
      }
      _setError(_getReadableError(e.toString()));
      return false;
    }
  }

  /// Vérifier si un numéro de téléphone est disponible
  Future<bool> checkPhoneAvailability(String phone) async {
    try {
      await _ensureSupabaseInitializedAsync();
      
      // Détecter automatiquement le pays ou utiliser +225 par défaut
      String countryCode = PhoneUtils.extractCountryCode(phone) ?? '+225';
      final normalizedPhone = PhoneUtils.normalizePhoneNumber(phone, defaultCountryCode: countryCode);
      
      final authSvc = await authService;
      return !(await authSvc.checkPhoneExists(normalizedPhone));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification téléphone: $e');
      }
      return false;
    }
  }

 // ⭐ MÉTHODE SIGNOUT CORRIGÉE POUR ÉVITER LES PLANTAGES
  Future<void> signOut() async {
    if (_isLoading) {
      if (kDebugMode) {
        print('⚠️ SignOut déjà en cours, ignoré');
      }
      return; // Éviter les déconnexions multiples simultanées
    }

    _setLoading(true);

    try {
      if (kDebugMode) {
        print('👋 Début de la déconnexion...');
      }

      // ⭐ ÉTAPE 1 : Arrêter immédiatement la surveillance de session
      _stopSessionWatcher();
      
      // ⭐ ÉTAPE 2 : Nettoyer l'état local en premier
      final tempUser = _currentUser?.name; // Pour le log
      _currentUser = null;
      _currentSession = null;
      _clearError();
      
      // ⭐ ÉTAPE 3 : Notifier immédiatement les listeners du changement d'état
      notifyListeners();
      
      // ⭐ ÉTAPE 4 : Déconnexion du service avec timeout
      if (_authService != null) {
        try {
          final authSvc = await authService.timeout(Duration(seconds: 5));
          await authSvc.signOut().timeout(Duration(seconds: 5));
          if (kDebugMode) {
            print('✅ Service auth déconnecté');
          }
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Erreur déconnexion service (ignorée): $e');
          }
          // On continue même si le service échoue
        }
      }
      
      // ⭐ ÉTAPE 5 : Nettoyer les services
      _authService?.dispose();
      _authService = null;
      _databaseService = null;
      
      if (kDebugMode) {
        print('✅ Déconnexion réussie${tempUser != null ? ' pour $tempUser' : ''}');
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signOut: $e');
      }
      
      // ⭐ IMPORTANT : Même en cas d'erreur, on force la déconnexion locale
      _currentUser = null;
      _currentSession = null;
      _clearError();
      
      // Ne pas définir d'erreur pour la déconnexion, on veut que ça marche toujours
      if (kDebugMode) {
        print('🔄 Déconnexion forcée malgré l\'erreur');
      }
    }

    // ⭐ ÉTAPE 6 : Finaliser avec l'état correct
    _setLoading(false);
    
    // ⭐ ÉTAPE 7 : Notifier une dernière fois pour s'assurer que l'UI est mise à jour
    notifyListeners();
    
    if (kDebugMode) {
      print('✅ Processus de déconnexion terminé');
    }
  }

// ⭐ NOUVELLE MÉTHODE : Déconnexion forcée (pour les cas d'urgence)
  void forceSignOut() {
    if (kDebugMode) {
      print('🚨 Déconnexion forcée demandée');
    }
    
    // Arrêter immédiatement tous les processus
    _stopSessionWatcher();
    _isLoading = false;
    _currentUser = null;
    _currentSession = null;
    _errorMessage = null;
    
    // Nettoyer les services sans attendre
    try {
      _authService?.dispose();
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Erreur disposal authService: $e');
      }
    }
    
    _authService = null;
    _databaseService = null;
    
    // Notifier immédiatement
    notifyListeners();
    
    if (kDebugMode) {
      print('✅ Déconnexion forcée terminée');
    }
  }
  
  Future<void> checkAuthStatus() async {
    _setLoading(true);
    _clearError();

    try {
      if (kDebugMode) {
        print('🔍 Vérification du statut d\'authentification...');
      }
      
      // ⭐ CORRECTION : Attendre l'initialisation asynchrone
      await _ensureSupabaseInitializedAsync();
      
      final authSvc = await authService;
      final isAuthenticated = await authSvc.checkAuthStatus();
      
      if (isAuthenticated) {
        _currentUser = authSvc.currentUser;
        _currentSession = authSvc.currentSession;
        
        // Démarrer la surveillance de session
        _startSessionWatcher();
        
        if (kDebugMode) {
          print('✅ Utilisateur connecté: ${_currentUser?.name}');
        }
      } else {
        _currentUser = null;
        _currentSession = null;
        if (kDebugMode) {
          print('❌ Aucune session valide trouvée');
        }
      }

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur checkAuthStatus: $e');
        print('📍 Stack trace: ${StackTrace.current}');
      }
      _currentUser = null;
      _currentSession = null;
      _setError(_getReadableError(e.toString()));
    }

    _setLoading(false);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    if (_currentUser == null) return;

    try {
      await _ensureSupabaseInitializedAsync();
      final authSvc = await authService;
      final success = await authSvc.refreshUser();
      
      if (success) {
        _currentUser = authSvc.currentUser;
        if (kDebugMode) {
          print('✅ Données utilisateur rafraîchies: ${_currentUser!.balance} FCFA');
        }
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur refreshUser: $e');
      }
    }
  }

  // =====================================================
  // MÉTHODES DE VALIDATION CORRIGÉES
  // =====================================================

  Future<bool> checkEmailAvailability(String email) async {
    try {
      await _ensureSupabaseInitializedAsync();
      final authSvc = await authService;
      return !(await authSvc.checkEmailExists(email.trim()));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification email: $e');
      }
      return false;
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email.trim());
  }

  String? _validateSignUpData({
    required String email,
    required String password,
    required String name,
    required String location,
  }) {
    if (email.trim().isEmpty || password.isEmpty || name.trim().isEmpty || location.trim().isEmpty) {
      return 'Veuillez remplir tous les champs obligatoires';
    }

    if (password.length < 6) {
      return 'Le mot de passe doit contenir au moins 6 caractères';
    }

    if (!_isValidEmail(email)) {
      return 'Format d\'email invalide';
    }

    return null;
  }

  // =====================================================
  // GESTION DES SESSIONS CORRIGÉE
  // =====================================================

  void _startSessionWatcher() {
    _sessionWatcher?.cancel();
    _sessionWatcher = Timer.periodic(Duration(minutes: 5), (_) {
      _checkSessionHealth();
    });
    if (kDebugMode) {
      print('🕐 Surveillance de session démarrée');
    }
  }

 // ⭐ MÉTHODE AMÉLIORÉE : Gestion sécurisée des timers
  void _stopSessionWatcher() {
    if (_sessionWatcher != null) {
      _sessionWatcher!.cancel();
      _sessionWatcher = null;
      if (kDebugMode) {
        print('⏹️ Surveillance de session arrêtée');
      }
    }
  }

  Future<void> _checkSessionHealth() async {
    if (_currentSession == null) return;

    try {
      await _ensureSupabaseInitializedAsync();
      
      // Vérifier si la session expire bientôt (moins de 24h)
      final timeRemaining = sessionTimeRemaining;
      if (timeRemaining != null && timeRemaining.inHours < 24) {
        if (kDebugMode) {
          print('⚠️ Session expire bientôt: ${timeRemaining.inHours}h restantes');
        }
        await extendSession();
      }

      // Vérifier si la session est expirée
      if (_currentSession!.isExpired) {
        if (kDebugMode) {
          print('❌ Session expirée, déconnexion automatique');
        }
        await signOut();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification session: $e');
      }
    }
  }

  Future<void> extendSession() async {
    if (_currentUser == null || _currentSession == null) return;

    try {
      await _ensureSupabaseInitializedAsync();
      
      // Vérifier que la session est toujours valide
      final authSvc = await authService;
      final isValid = await authSvc.checkAuthStatus();
      if (isValid) {
        _currentSession = authSvc.currentSession;
        if (kDebugMode) {
          print('✅ Session étendue');
        }
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur extension session: $e');
      }
    }
  }

  // =====================================================
  // MÉTHODES UTILITAIRES
  // =====================================================

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    _isLoading = false;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ⭐ CORRECTION : Messages d'erreur améliorés
  String _getReadableError(String error) {
    if (error.contains('initialization timeout') || error.contains('Supabase not initialized') || error.contains('Service en cours d\'initialisation')) {
      return 'Service en cours d\'initialisation. Veuillez patienter quelques secondes et réessayer.';
    } else if (error.contains('Email ou mot de passe incorrect')) {
      return 'Identifiants incorrects. Vérifiez votre numéro de téléphone et mot de passe.';
    } else if (error.contains('Compte verrouillé') || error.contains('Trop de tentatives')) {
      return 'Compte temporairement verrouillé suite à trop de tentatives. Réessayez plus tard.';
    } else if (error.contains('Ce numéro de téléphone est déjà utilisé') || error.contains('phone is already')) {
      return 'Un compte existe déjà avec ce numéro. Essayez de vous connecter.';
    } else if (error.contains('Cet email est déjà utilisé')) {
      return 'Un compte existe déjà avec cet email. Essayez de vous connecter.';
    } else if (error.contains('Format') && error.contains('invalide')) {
      return 'Format de numéro de téléphone invalide. Vérifiez votre saisie.';
    } else if (error.contains('au moins 6 caractères')) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    } else if (error.contains('champs obligatoires')) {
      return 'Veuillez remplir tous les champs obligatoires.';
    } else if (error.contains('Session expirée')) {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    } else if (error.contains('connection') || error.contains('network')) {
      return 'Problème de réseau. Vérifiez votre connexion internet.';
    } else {
      return 'Une erreur inattendue s\'est produite. Réessayez plus tard.';
    }
  }

  // =====================================================
  // NETTOYAGE
  // =====================================================

  @override
 void dispose() {
    if (kDebugMode) {
      print('🧹 Nettoyage AuthProvider...');
    }
    
    // Arrêter tous les processus
    _stopSessionWatcher();
    
    // Nettoyer les services
    try {
      _authService?.dispose();
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Erreur disposal dans dispose: $e');
      }
    }
    
    _authService = null;
    _databaseService = null;
    
    super.dispose();
    
    if (kDebugMode) {
      print('✅ AuthProvider nettoyé');
    }
  }

}