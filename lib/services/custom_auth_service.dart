import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cash_management_app/models/data_model.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../config/supabase_config.dart';
import 'database_service.dart';

// =====================================================
// SERVICE D'AUTHENTIFICATION PERSONNALISÉ - TÉLÉPHONE CORRIGÉ
// =====================================================

class CustomAuthService {
  static final CustomAuthService _instance = CustomAuthService._internal();
  factory CustomAuthService() => _instance;
  CustomAuthService._internal();

  final DatabaseService _databaseService = DatabaseService();
  
  // ⭐ CORRECTION : Client Supabase avec accès asynchrone
  SupabaseClient? _supabase;
  Future<SupabaseClient> get supabaseClient async {
    if (_supabase == null) {
      await _ensureSupabaseReady();
      _supabase = SupabaseConfig.client;
    }
    return _supabase!;
  }
  
  User? _currentUser;
  AuthSession? _currentSession;
  bool _isInitialized = false;
  bool _isInitializing = false;

  // Getters
  User? get currentUser => _currentUser;
  AuthSession? get currentSession => _currentSession;
  bool get isAuthenticated => _currentUser != null && _currentSession != null && !_currentSession!.isExpired;
  bool get isInitialized => _isInitialized;

  // Clés pour le stockage local - MISES À JOUR pour téléphone
  static const String _keyCurrentUser = 'current_user_phone_v3';
  static const String _keyCurrentSession = 'current_session_phone_v3';
  static const String _keyLastAuthCheck = 'last_auth_check_phone_v3';
  static const String _keyUserPhone = 'user_phone_v3';
  
  // =====================================================
  // INITIALISATION AMÉLIORÉE
  // =====================================================

  /// ⭐ NOUVELLE MÉTHODE : S'assurer que Supabase est prêt
  Future<void> _ensureSupabaseReady() async {
    if (_isInitializing) {
      // Attendre que l'initialisation en cours se termine
      int attempts = 0;
      while (_isInitializing && attempts < 50) {
        await Future.delayed(const Duration(milliseconds: 100));
        attempts++;
      }
      return;
    }

    if (_supabase != null) {
      return; // Déjà initialisé
    }

    _isInitializing = true;
    
    try {
      // Attendre que Supabase soit disponible
      int attempts = 0;
      while (attempts < 20) {
        try {
          final client = Supabase.instance.client;
          // Test d'accès simple
          final _ = client.auth;
          _supabase = client;
          if (kDebugMode) {
            print('✅ CustomAuthService - Supabase client prêt');
          }
          break;
        } catch (e) {
          if (kDebugMode) {
            print('⏳ CustomAuthService - Tentative ${attempts + 1}/20 d\'accès à Supabase...');
          }
          await Future.delayed(Duration(milliseconds: attempts < 5 ? 500 : 200));
          attempts++;
        }
      }

      if (_supabase == null) {
        throw Exception('Impossible d\'accéder à Supabase après $attempts tentatives');
      }

    } finally {
      _isInitializing = false;
    }
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      if (kDebugMode) {
        print('🔧 Initialisation du CustomAuthService...');
      }
      
      // S'assurer que Supabase est prêt avant de continuer
      await _ensureSupabaseReady();
      
      // Tenter de restaurer la session depuis le stockage local
      await _restoreSessionFromStorage();
      
      _isInitialized = true;
      if (kDebugMode) {
        print('✅ CustomAuthService initialisé');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur initialisation CustomAuthService: $e');
      }
      _isInitialized = true; // Marquer comme initialisé même en cas d'erreur
    }
  }

  Future<void> _initialize() async {
    await initialize();
  }

  // =====================================================
  // AUTHENTIFICATION PAR TÉLÉPHONE - CORRIGÉE
  // =====================================================

  /// Connexion avec numéro de téléphone
  Future<AuthResult> signInWithPhone(String phone, String password) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }

      // Normaliser le numéro de téléphone
      final normalizedPhone = PhoneAuthUtils.normalizePhoneNumber(phone);
      
      // Validation locale
      if (!PhoneAuthUtils.isValidIvoirianPhone(normalizedPhone)) {
        return AuthResult.failure(message: 'Format de numéro de téléphone invalide');
      }

      if (kDebugMode) {
        print('🔐 Authentification par téléphone: $normalizedPhone');
      }

      // ⭐ CORRECTION : Utiliser le client asynchrone
      final client = await supabaseClient;

      // Appeler la fonction PostgreSQL d'authentification par téléphone
      final response = await client.rpc('authenticate_user_by_phone', params: {
        'phone_number': normalizedPhone,
        'user_password': password,
      });

      if (response == null || response.isEmpty) {
        return AuthResult.failure(message: 'Réponse invalide du serveur');
      }

      final result = response[0];
      final isAuthenticated = result['is_authenticated'] as bool;

      if (!isAuthenticated) {
        final errorMessage = result['error_message'] as String?;
        return AuthResult.failure(message: errorMessage ?? 'Échec de l\'authentification');
      }

      // Récupérer les données utilisateur
      final userData = result['user_data'];
      if (userData == null) {
        return AuthResult.failure(message: 'Données utilisateur non trouvées');
      }

      final user = User.fromJson(Map<String, dynamic>.from(userData));
      
      // Créer une session
      final session = AuthSession(
        id: _generateSessionId(),
        userAccount: user.accountNumber,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(Duration(days: 30)),
        deviceInfo: await _getDeviceInfo(),
        ipAddress: await _getIpAddress(),
      );

      // Sauvegarder dans le stockage local
      await _saveAuthData(user, session);

      _currentUser = user;
      _currentSession = session;

      if (kDebugMode) {
        print('✅ Connexion par téléphone réussie: ${user.name} (${user.displayPhone})');
      }
      return AuthResult.success(user: user, session: session);

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signInWithPhone: $e');
      }
      return AuthResult.failure(message: 'Erreur de connexion: $e');
    }
  }

  /// Inscription avec numéro de téléphone
  Future<AuthResult> signUpWithPhone({
    required String phone,
    required String password,
    required String name,
    required String location,
    required bool isTrustedCompany,
    String? email,
  }) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }

      // Normaliser le numéro de téléphone
      final normalizedPhone = PhoneAuthUtils.normalizePhoneNumber(phone);
      
      // Validation locale
      if (!PhoneAuthUtils.isValidIvoirianPhone(normalizedPhone)) {
        return AuthResult.failure(message: 'Format de numéro de téléphone invalide');
      }

      // Validation des autres champs
      if (name.trim().isEmpty) {
        return AuthResult.failure(message: 'Le nom est obligatoire');
      }

      if (location.trim().isEmpty) {
        return AuthResult.failure(message: 'La localisation est obligatoire');
      }

      if (password.length < 6) {
        return AuthResult.failure(message: 'Le mot de passe doit contenir au moins 6 caractères');
      }

      // Validation de l'email s'il est fourni
      if (email != null && email.isNotEmpty && !_isValidEmail(email)) {
        return AuthResult.failure(message: 'Format d\'email invalide');
      }

      if (kDebugMode) {
        print('📝 Inscription par téléphone: $normalizedPhone');
      }

      // ⭐ CORRECTION : Utiliser le client asynchrone
      final client = await supabaseClient;

      // Appeler la fonction PostgreSQL de création d'utilisateur par téléphone
      final response = await client.rpc('create_user_with_phone', params: {
        'phone_number': normalizedPhone,
        'user_password': password,
        'user_name': name.trim(),
        'user_location': location.trim(),
        'is_merchant': isTrustedCompany,
        'user_email': email?.trim().isEmpty == true ? null : email?.trim(),
      });

      if (response == null || response.isEmpty) {
        return AuthResult.failure(message: 'Réponse invalide du serveur');
      }

      final result = response[0];
      final isCreated = result['is_created'] as bool;

      if (!isCreated) {
        final errorMessage = result['error_message'] as String?;
        return AuthResult.failure(message: errorMessage ?? 'Échec de la création du compte');
      }

      // Récupérer les données utilisateur
      final userData = result['user_data'];
      if (userData == null) {
        return AuthResult.failure(message: 'Données utilisateur non trouvées');
      }

      final user = User.fromJson(Map<String, dynamic>.from(userData));
      
      // Créer une session automatiquement après inscription
      final session = AuthSession(
        id: _generateSessionId(),
        userAccount: user.accountNumber,
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(Duration(days: 30)),
        deviceInfo: await _getDeviceInfo(),
        ipAddress: await _getIpAddress(),
      );

      // Sauvegarder dans le stockage local
      await _saveAuthData(user, session);

      _currentUser = user;
      _currentSession = session;

      if (kDebugMode) {
        print('✅ Inscription par téléphone réussie: ${user.name} (${user.displayPhone})');
      }
      return AuthResult.success(user: user, session: session);

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signUpWithPhone: $e');
      }
      return AuthResult.failure(message: 'Erreur de création de compte: $e');
    }
  }

  /// Vérifier si un numéro de téléphone existe
  Future<bool> checkPhoneExists(String phone) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }

      final normalizedPhone = PhoneAuthUtils.normalizePhoneNumber(phone);

      // ⭐ CORRECTION : Utiliser le client asynchrone
      final client = await supabaseClient;

      final response = await client.rpc('check_phone_exists', params: {
        'phone_number': normalizedPhone,
      });

      return response as bool? ?? false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur checkPhoneExists: $e');
      }
      return false;
    }
  }

  // =====================================================
  // AUTHENTIFICATION LEGACY (EMAIL) - CORRIGÉE
  // =====================================================

  /// Connexion avec email (méthode legacy conservée)
  Future<AuthResult> signIn(String email, String password) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }

      if (kDebugMode) {
        print('🔐 Connexion legacy par email: $email');
      }

      // Validation de l'email
      if (!_isValidEmail(email)) {
        return AuthResult.failure(message: 'Format d\'email invalide');
      }

      // ⭐ CORRECTION : Utiliser le client asynchrone
      final client = await supabaseClient;

      // Connexion via Supabase Auth
      final authResponse = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        return AuthResult.failure(message: 'Email ou mot de passe incorrect');
      }

      // Récupérer les données utilisateur complètes
      final user = await _databaseService.getUserByEmail(email);
      if (user == null) {
        await client.auth.signOut();
        return AuthResult.failure(message: 'Utilisateur non trouvé dans la base de données');
      }

      // Créer une session personnalisée
      final session = await _createCustomSession(user);

      // Sauvegarder dans le stockage local
      await _saveAuthData(user, session);

      _currentUser = user;
      _currentSession = session;

      if (kDebugMode) {
        print('✅ Connexion legacy réussie: ${user.name}');
      }
      return AuthResult.success(user: user, session: session);

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signIn legacy: $e');
      }
      return AuthResult.failure(message: 'Erreur de connexion: $e');
    }
  }

  /// Inscription avec email (méthode legacy conservée)
  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String name,
    required String location,
    required bool isTrustedCompany,
    String? phone,
    double? latitude,
    double? longitude,
  }) async {
    try {
      if (!_isInitialized) {
        await _initialize();
      }

      if (kDebugMode) {
        print('📝 Inscription legacy par email: $email');
      }

      // Validations
      if (!_isValidEmail(email)) {
        return AuthResult.failure(message: 'Format d\'email invalide');
      }

      if (password.length < 6) {
        return AuthResult.failure(message: 'Le mot de passe doit contenir au moins 6 caractères');
      }

      if (name.trim().isEmpty) {
        return AuthResult.failure(message: 'Le nom est obligatoire');
      }

      if (location.trim().isEmpty) {
        return AuthResult.failure(message: 'La localisation est obligatoire');
      }

      // Vérifier si l'email existe déjà
      final emailExists = await checkEmailExists(email);
      if (emailExists) {
        return AuthResult.failure(message: 'Cet email est déjà utilisé');
      }

      // ⭐ CORRECTION : Utiliser le client asynchrone
      final client = await supabaseClient;

      // Inscription via Supabase Auth
      final authResponse = await client.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        return AuthResult.failure(message: 'Erreur lors de la création du compte');
      }

      // Créer l'utilisateur dans notre base de données
      final user = await _databaseService.createUser(
        email: email,
        password: password,
        name: name.trim(),
        location: location.trim(),
        isTrustedCompany: isTrustedCompany,
        phone: phone?.trim() ?? '',
      );

      if (user == null) {
        await client.auth.signOut();
        return AuthResult.failure(message: 'Erreur lors de la création du profil utilisateur');
      }

      // Créer une session personnalisée
      final session = await _createCustomSession(user);

      // Sauvegarder dans le stockage local
      await _saveAuthData(user, session);

      _currentUser = user;
      _currentSession = session;

      if (kDebugMode) {
        print('✅ Inscription legacy réussie: ${user.name}');
      }
      return AuthResult.success(user: user, session: session);

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signUp legacy: $e');
      }
      return AuthResult.failure(message: 'Erreur de création de compte: $e');
    }
  }

  // =====================================================
  // DÉCONNEXION
  // =====================================================

  Future<void> signOut() async {
    try {
      if (kDebugMode) {
        print('👋 Déconnexion en cours...');
      }

      // Déconnexion de Supabase (si applicable)
      try {
        if (_supabase != null) {
          await _supabase!.auth.signOut();
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur déconnexion Supabase (ignorée): $e');
        }
      }

      // Nettoyer le stockage local
      await _clearStoredSession();

      // Réinitialiser l'état
      _currentUser = null;
      _currentSession = null;

      if (kDebugMode) {
        print('✅ Déconnexion réussie');
      }

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signOut: $e');
      }
      // Nettoyer quand même l'état local
      _currentUser = null;
      _currentSession = null;
      await _clearStoredSession();
    }
  }

  // =====================================================
  // VÉRIFICATION DE L'ÉTAT D'AUTHENTIFICATION
  // =====================================================

  Future<bool> checkAuthStatus() async {
    try {
      if (kDebugMode) {
        print('🔍 Vérification du statut d\'authentification...');
      }

      // Vérifier la session locale d'abord
      if (_currentSession != null && !_currentSession!.isExpired) {
        if (kDebugMode) {
          print('✅ Session locale valide');
        }
        return true;
      }

      // Essayer de restaurer depuis le stockage local
      await _restoreSessionFromStorage();
      
      if (_currentSession != null && !_currentSession!.isExpired) {
        if (kDebugMode) {
          print('✅ Session restaurée du stockage local');
        }
        return true;
      }

      // ⭐ CORRECTION : Vérification Supabase avec client asynchrone
      try {
        final client = await supabaseClient;
        final supabaseUser = client.auth.currentUser;
        if (supabaseUser != null && supabaseUser.email != null) {
          if (kDebugMode) {
            print('🔄 Tentative de restauration via Supabase...');
          }
          
          // Récupérer les données utilisateur complètes
          final user = await _databaseService.getUserByEmail(supabaseUser.email!);
          if (user == null) {
            if (kDebugMode) {
              print('❌ Utilisateur non trouvé dans la base de données');
            }
            await signOut();
            return false;
          }

          // Créer une nouvelle session
          final session = await _createCustomSession(user);

          // Sauvegarder
          await _saveAuthData(user, session);
          _currentUser = user;
          _currentSession = session;

          if (kDebugMode) {
            print('✅ Session restaurée pour: ${user.name}');
          }
          return true;
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur vérification Supabase (ignorée): $e');
        }
      }

      if (kDebugMode) {
        print('❌ Aucune session valide trouvée');
      }
      await _clearStoredSession();
      _currentUser = null;
      _currentSession = null;
      return false;

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur checkAuthStatus: $e');
      }
      _currentUser = null;
      _currentSession = null;
      return false;
    }
  }

  // =====================================================
  // RAFRAÎCHISSEMENT DES DONNÉES UTILISATEUR
  // =====================================================

  Future<bool> refreshUser() async {
    if (_currentUser == null) return false;

    try {
      if (kDebugMode) {
        print('🔄 Rafraîchissement des données utilisateur...');
      }

      final updatedUser = await _databaseService.getUserByAccountNumber(_currentUser!.accountNumber);
      if (updatedUser != null) {
        _currentUser = updatedUser;
        
        // Mettre à jour le stockage local
        if (_currentSession != null) {
          await _saveAuthData(_currentUser!, _currentSession!);
        }
        
        if (kDebugMode) {
          print('✅ Données utilisateur rafraîchies: ${updatedUser.displayPhone}');
        }
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur refreshUser: $e');
      }
      return false;
    }
  }

  // =====================================================
  // VÉRIFICATIONS D'EXISTENCE
  // =====================================================

  Future<bool> checkEmailExists(String email) async {
    try {
      return await _databaseService.checkEmailExists(email);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur checkEmailExists: $e');
      }
      return false;
    }
  }

  // =====================================================
  // GESTION DES SESSIONS PERSONNALISÉES
  // =====================================================

  Future<AuthSession> _createCustomSession(User user) async {
    final sessionId = _generateSessionId();
    final now = DateTime.now();
    
    return AuthSession(
      id: sessionId,
      userAccount: user.accountNumber,
      createdAt: now,
      expiresAt: now.add(Duration(days: 30)), // Session valide 30 jours
      lastAccessAt: now,
      deviceInfo: await _getDeviceInfo(),
      ipAddress: await _getIpAddress(),
    );
  }

  /// Génère un ID de session unique
  String _generateSessionId() {
    return 'sess_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(9999)}';
  }

  /// Récupère les informations du device
  Future<String> _getDeviceInfo() async {
    try {
      // En production, utilisez device_info_plus pour récupérer les vraies infos
      return 'mobile_app_${Platform.operatingSystem}';
    } catch (e) {
      return 'unknown_device';
    }
  }

  Future<String> _getIpAddress() async {
    // Retourner l'adresse IP locale ou détectée
    // Vous pouvez utiliser un service pour obtenir l'IP publique
    return 'local_ip';
  }

  // =====================================================
  // STOCKAGE LOCAL - MIS À JOUR POUR TÉLÉPHONE
  // =====================================================

  /// Sauvegarde les données d'authentification dans le stockage local
  Future<void> _saveAuthData(User user, AuthSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Sauvegarder les données utilisateur
      await prefs.setString(_keyCurrentUser, jsonEncode(user.toJson()));
      await prefs.setString(_keyCurrentSession, jsonEncode(session.toJson()));
      await prefs.setString(_keyUserPhone, user.phone); // ⭐ NOUVEAU
      await prefs.setInt(_keyLastAuthCheck, DateTime.now().millisecondsSinceEpoch);
      
      if (kDebugMode) {
        print('💾 Données d\'authentification sauvegardées pour: ${user.displayPhone}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur sauvegarde auth: $e');
      }
    }
  }

  /// Récupère les données d'authentification du stockage local
  Future<void> _restoreSessionFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      final userJson = prefs.getString(_keyCurrentUser);
      final sessionJson = prefs.getString(_keyCurrentSession);
      final userPhone = prefs.getString(_keyUserPhone);

      if (userJson != null && sessionJson != null) {
        final userData = jsonDecode(userJson);
        final sessionData = jsonDecode(sessionJson);

        final user = User.fromJson(userData);
        final session = AuthSession.fromJson(sessionData);

        // Vérifier si la session n'est pas expirée
        if (!session.isExpired) {
          _currentUser = user;
          _currentSession = session;
          if (kDebugMode) {
            print('✅ Session restaurée depuis le stockage local: ${user.displayPhone}');
          }
        } else {
          if (kDebugMode) {
            print('⚠️ Session expirée, nettoyage...');
          }
          await _clearStoredSession();
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur restauration session: $e');
      }
      await _clearStoredSession();
    }
  }

  Future<void> _clearStoredSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyCurrentUser);
      await prefs.remove(_keyCurrentSession);
      await prefs.remove(_keyUserPhone);
      await prefs.remove(_keyLastAuthCheck);
      if (kDebugMode) {
        print('🗑️ Données de session supprimées');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur nettoyage session: $e');
      }
    }
  }

  // =====================================================
  // VALIDATION ET UTILITAIRES
  // =====================================================

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email.trim());
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  bool _verifyPassword(String password, String hashedPassword) {
    return _hashPassword(password) == hashedPassword;
  }

  // =====================================================
  // NETTOYAGE
  // =====================================================

  void dispose() {
    _currentUser = null;
    _currentSession = null;
    _supabase = null;
    _isInitialized = false;
    if (kDebugMode) {
      print('🧹 CustomAuthService nettoyé');
    }
  }
}

// =====================================================
// SERVICE DE GESTION D'EXPIRATION DES QR CODES
// =====================================================

class CashRequestExpirationService {
  static final CashRequestExpirationService _instance = CashRequestExpirationService._internal();
  factory CashRequestExpirationService() => _instance;
  CashRequestExpirationService._internal();

  Timer? _expirationTimer;
  final DatabaseService _databaseService = DatabaseService();

  void startExpirationWatcher() {
    _expirationTimer?.cancel();
    
    // Vérifier toutes les 5 minutes
    _expirationTimer = Timer.periodic(Duration(minutes: 5), (_) {
      _checkExpiredRequests();
    });
    
    if (kDebugMode) {
      print('⏰ Service d\'expiration des QR codes démarré');
    }
  }

  void stopExpirationWatcher() {
    _expirationTimer?.cancel();
    _expirationTimer = null;
    if (kDebugMode) {
      print('⏹️ Service d\'expiration des QR codes arrêté');
    }
  }

  Future<void> _checkExpiredRequests() async {
    try {
      if (kDebugMode) {
        print('🔍 Vérification des demandes expirées...');
      }
      
      // Récupérer toutes les demandes avec QR non expirées
      final requests = await _databaseService.getCashRequests();
      
      int expiredCount = 0;
      
      for (final request in requests) {
        if (request.qrCode != null && request.isExpired && request.status == 'qr_generated') {
          // Marquer comme expirée
          await _databaseService.updateCashRequestStatus(
            request.id,
            'cancelled',
            qrCode: null, cancellationReason: '',
          );
          
          expiredCount++;
          if (kDebugMode) {
            print('⏰ Demande expirée annulée: ${request.id}');
          }
        }
      }
      
      if (expiredCount > 0 && kDebugMode) {
        print('✅ $expiredCount demandes expirées traitées');
      }
      
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur vérification expiration: $e');
      }
    }
  }

  void dispose() {
    stopExpirationWatcher();
  }
}

// =====================================================
// UTILITAIRES QR CODE SÉCURISÉ
// =====================================================

class QRCodeUtils {
  static Map<String, dynamic>? parseSecureQR(String qrString) {
    try {
      // Tenter de parser comme JSON encodé en base64
      try {
        final decoded = base64Decode(qrString);
        final utf8Decoded = utf8.decode(decoded);
        return jsonDecode(utf8Decoded) as Map<String, dynamic>;
      } catch (e) {
        // Si ça échoue, essayer en JSON direct
        return jsonDecode(qrString) as Map<String, dynamic>;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur parsing QR: $e');
      }
      return null;
    }
  }

  static bool isQRExpired(Map<String, dynamic> qrData) {
    final exp = qrData['exp'];
    if (exp == null) return false;
    
    try {
      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp as int);
      return DateTime.now().isAfter(expirationTime);
    } catch (e) {
      return true; // Considérer comme expiré en cas d'erreur
    }
  }

  static Duration? getRemainingTime(Map<String, dynamic> qrData) {
    final exp = qrData['exp'];
    if (exp == null) return null;
    
    try {
      final expirationTime = DateTime.fromMillisecondsSinceEpoch(exp as int);
      final now = DateTime.now();
      
      if (now.isAfter(expirationTime)) return Duration.zero;
      return expirationTime.difference(now);
    } catch (e) {
      return null;
    }
  }
}

// =====================================================
// UTILITAIRES TÉLÉPHONE - INTÉGRÉS AU SERVICE
// =====================================================

class PhoneAuthUtils {
  /// Normalise un numéro de téléphone au format +225XXXXXXXX
  static String normalizePhoneNumber(String phone) {
    if (phone.isEmpty) return phone;
    
    // Nettoyer le numéro (enlever espaces, tirets, etc.)
    String cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    
    // Si le numéro commence par 0, remplacer par +225
    if (cleaned.startsWith('0')) {
      cleaned = '+225${cleaned.substring(1)}';
    }
    
    // Si le numéro ne commence pas par +, ajouter +225
    if (!cleaned.startsWith('+')) {
      cleaned = '+225$cleaned';
    }
    
    return cleaned;
  }
  
  /// Valide un numéro de téléphone ivoirien
  static bool isValidIvoirianPhone(String phone) {
    if (phone.isEmpty) return false;
    
    final normalized = normalizePhoneNumber(phone);
    final ivoirianRegex = RegExp(r'^\+225[0-9]{8,10}$');
    return ivoirianRegex.hasMatch(normalized);
  }
  
  /// Formate un numéro de téléphone pour l'affichage
  static String formatPhoneForDisplay(String phone) {
    if (phone.startsWith('+225')) {
      final number = phone.substring(4);
      if (number.length >= 8) {
        return '${number.substring(0, 2)} ${number.substring(2, 4)} ${number.substring(4, 6)} ${number.substring(6)}';
      }
    }
    return phone;
  }
  
  /// Vérifie si deux numéros de téléphone sont identiques
  static bool arePhoneNumbersEqual(String phone1, String phone2) {
    return normalizePhoneNumber(phone1) == normalizePhoneNumber(phone2);
  }
  
  /// Extrait le numéro local (sans +225)
  static String getLocalNumber(String phone) {
    if (phone.startsWith('+225')) {
      return phone.substring(4);
    }
    return phone;
  }
}