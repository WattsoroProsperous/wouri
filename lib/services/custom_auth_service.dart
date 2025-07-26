import 'dart:convert';
import 'dart:math';

import 'package:cash_management_app/config/supabase_config.dart';
import 'package:cash_management_app/models/data_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

class CustomAuthService {
  static final CustomAuthService _instance = CustomAuthService._internal();
  factory CustomAuthService() => _instance;
  CustomAuthService._internal();

  SupabaseClient? _client;
  SupabaseClient get client {
    if (_client == null) {
      try {
        _client = SupabaseConfig.client;
      } catch (e) {
        print('⚠️ Erreur accès client Supabase: $e');
        throw Exception('Supabase non initialisé');
      }
    }
    return _client!;
  }

  final Uuid _uuid = const Uuid();
  static const String _sessionKey = 'user_session';

  AuthSession? _currentSession;
  User? _currentUser;

  // Getters
  bool get isAuthenticated => _currentUser != null && _currentSession != null && !_currentSession!.isExpired;
  User? get currentUser => _currentUser;
  AuthSession? get currentSession => _currentSession;

  // =====================================================
  // GÉNÉRATION DE TOKENS SÉCURISÉS
  // =====================================================

  String _generateSessionToken() {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random.secure();
    return List.generate(64, (index) => chars[random.nextInt(chars.length)]).join();
  }

  // =====================================================
  // GESTION DES SESSIONS LOCALES
  // =====================================================

  Future<void> _saveSession(AuthSession session) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
      _currentSession = session;
      print('✅ Session sauvegardée localement: ${session.sessionToken.substring(0, 8)}...');
    } catch (e) {
      print('❌ Erreur sauvegarde session: $e');
    }
  }

  Future<AuthSession?> _loadSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionData = prefs.getString(_sessionKey);
      
      if (sessionData != null) {
        final session = AuthSession.fromJson(jsonDecode(sessionData));
        if (!session.isExpired) {
          print('✅ Session locale chargée: ${session.sessionToken.substring(0, 8)}...');
          return session;
        } else {
          print('⚠️ Session locale expirée, suppression...');
          await _clearSavedSession();
        }
      }
    } catch (e) {
      print('❌ Erreur chargement session: $e');
      await _clearSavedSession();
    }
    return null;
  }

  Future<void> _clearSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
      _currentSession = null;
      _currentUser = null;
      print('🗑️ Session locale supprimée');
    } catch (e) {
      print('❌ Erreur suppression session: $e');
    }
  }

  // =====================================================
  // MÉTHODES D'AUTHENTIFICATION
  // =====================================================

  Future<AuthResult> signIn(String email, String password) async {
  try {
    print('🔐 Tentative de connexion pour: $email');

    // Validation côté client
    if (email.trim().isEmpty || password.isEmpty) {
      return AuthResult(
        success: false,
        message: 'Veuillez remplir tous les champs',
      );
    }

    if (!_isValidEmail(email)) {
      return AuthResult(
        success: false,
        message: 'Format d\'email invalide',
      );
    }

    print('🔐 Appel authenticate_user avec paramètres TEXT');

    // Appel de la fonction corrigée (maintenant sans ambiguïté)
    final response = await client.rpc('authenticate_user', params: {
      'email_param': email.trim(), // Automatiquement converti en TEXT
      'password_param': password,  // Automatiquement converti en TEXT
    });

    if (response == null || response.isEmpty) {
      return AuthResult(
        success: false,
        message: 'Erreur de connexion au serveur',
      );
    }

    final result = response[0];
    final bool success = result['success'] ?? false;
    final String message = result['message'] ?? '';

    if (!success) {
      print('❌ Échec de connexion: $message');
      return AuthResult(
        success: false,
        message: message,
      );
    }

    // Créer l'utilisateur à partir des données retournées
    final userData = result['user_data'];
    final user = User.fromJson(userData);

    // Générer un token de session unique
    final sessionToken = _generateSessionToken();
    final expiresAt = DateTime.now().add(Duration(days: 30));

    // Créer la session dans la base de données
    final sessionResult = await client.rpc('create_user_session', params: {
      'user_id_param': user.id,
      'session_token_param': sessionToken,
      'device_info_param': {
        'platform': 'mobile',
        'app_version': '1.0.0',
        'device_id': await _getDeviceId(),
      },
      'ip_address_param': null,
      'user_agent_param': 'Cash Management App Flutter',
    });

    if (sessionResult == true) {
      final session = AuthSession(
        sessionToken: sessionToken,
        userId: user.id,
        expiresAt: expiresAt,
        createdAt: DateTime.now(),
      );

      // Sauvegarder la session localement
      await _saveSession(session);
      _currentUser = user;

      print('✅ Connexion réussie pour: ${user.name} (${user.accountNumber})');

      return AuthResult(
        success: true,
        user: user,
        session: session,
        message: 'Connexion réussie',
      );
    } else {
      print('❌ Erreur création de session');
      return AuthResult(
        success: false,
        message: 'Erreur lors de la création de la session',
      );
    }

  } catch (e) {
    print('❌ Erreur signIn: $e');
    
    // Log plus détaillé pour debugging
    if (e.toString().contains('Could not choose the best candidate function')) {
      print('⚠️  Conflit de surcharge de fonction détecté !');
      print('⚠️  Vérifiez que le script SQL de la Solution 3 a été exécuté.');
    }
    
    return AuthResult(
      success: false,
      message: _getReadableError(e.toString()),
    );
  }
}

// Modifications dans CustomAuthService - Méthode signUp mise à jour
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
    print('📝 Tentative d\'inscription pour: $email');

    // Validations côté client
    final validationError = _validateSignUpData(
      email: email,
      password: password,
      name: name,
      location: location,
    );

    if (validationError != null) {
      return AuthResult(success: false, message: validationError);
    }

    // Vérifier si l'email existe déjà
    final emailExists = await checkEmailExists(email.trim());
    if (emailExists) {
      return AuthResult(
        success: false,
        message: 'Cet email est déjà utilisé',
      );
    }

    print('📝 Appel create_user_account avec paramètres TEXT');

    // Appel de la fonction corrigée
    final response = await client.rpc('create_user_account', params: {
      'email_param': email.trim(),        // TEXT
      'password_param': password,         // TEXT
      'name_param': name.trim(),          // TEXT
      'location_param': location.trim(),  // TEXT
      'is_trusted_company_param': isTrustedCompany, // BOOLEAN
      'phone_param': phone?.trim(),       // TEXT ou NULL
      'latitude_param': latitude,         // DECIMAL ou NULL
      'longitude_param': longitude,       // DECIMAL ou NULL
    });

    if (response == null || response.isEmpty) {
      return AuthResult(
        success: false,
        message: 'Erreur lors de la création du compte',
      );
    }

    final result = response[0];
    final bool success = result['success'] ?? false;
    final String message = result['message'] ?? '';

    if (!success) {
      print('❌ Échec de l\'inscription: $message');
      return AuthResult(
        success: false,
        message: message,
      );
    }

    // Créer l'utilisateur à partir des données retournées
    final userData = result['user_data'];
    final user = User.fromJson(userData);

    print('✅ Inscription réussie pour: ${user.name}');

    // Connexion automatique après inscription
    final signInResult = await signIn(email, password);
    
    if (signInResult.success) {
      print('✅ Connexion automatique réussie après inscription');
      return AuthResult(
        success: true,
        user: signInResult.user,
        session: signInResult.session,
        message: 'Compte créé et connexion réussie',
      );
    } else {
      return AuthResult(
        success: true,
        user: user,
        message: 'Compte créé avec succès. Veuillez vous connecter.',
      );
    }

  } catch (e) {
    print('❌ Erreur signUp: $e');
    
    // Log plus détaillé pour debugging
    if (e.toString().contains('Could not choose the best candidate function')) {
      print('⚠️  Conflit de surcharge de fonction détecté sur create_user_account !');
      print('⚠️  Vérifiez que le script SQL de la Solution 3 a été exécuté.');
    }
    
    return AuthResult(
      success: false,
      message: _getReadableError(e.toString()),
    );
  }
}

  Future<void> signOut() async {
    try {
      if (_currentSession != null) {
        print('👋 Déconnexion en cours...');
        
        // Invalider la session dans la base de données
        await client.rpc('logout_user', params: {
          'session_token_param': _currentSession!.sessionToken,
        });
        
        print('✅ Session invalidée côté serveur');
      }

      // Nettoyer localement
      await _clearSavedSession();
      
      print('👋 Déconnexion complète réussie');
    } catch (e) {
      print('❌ Erreur signOut: $e');
      // Nettoyer localement même en cas d'erreur serveur
      await _clearSavedSession();
    }
  }

  Future<bool> checkAuthStatus() async {
    try {
      print('🔍 Vérification du statut d\'authentification...');

      // Charger la session sauvegardée
      final savedSession = await _loadSavedSession();
      if (savedSession == null) {
        print('❌ Aucune session locale valide');
        return false;
      }

      // Valider la session avec la base de données
      final response = await client.rpc('validate_session', params: {
        'session_token_param': savedSession.sessionToken,
      });

      if (response == null || response.isEmpty) {
        print('❌ Aucune réponse de validation de session');
        await _clearSavedSession();
        return false;
      }

      final result = response[0];
      final bool isValid = result['is_valid'] ?? false;

      if (!isValid) {
        print('❌ Session invalide côté serveur');
        await _clearSavedSession();
        return false;
      }

      // Restaurer l'utilisateur à partir des données de session
      final userData = result['user_data'];
      _currentUser = User.fromJson(userData);
      _currentSession = savedSession;

      print('✅ Session valide pour: ${_currentUser!.name} (${_currentUser!.accountNumber})');
      return true;

    } catch (e) {
      print('❌ Erreur checkAuthStatus: $e');
      await _clearSavedSession();
      return false;
    }
  }

  Future<bool> refreshUser() async {
    if (_currentSession == null) {
      print('⚠️ Aucune session pour rafraîchir l\'utilisateur');
      return false;
    }

    try {
      final response = await client.rpc('validate_session', params: {
        'session_token_param': _currentSession!.sessionToken,
      });

      if (response != null && response.isNotEmpty) {
        final result = response[0];
        final bool isValid = result['is_valid'] ?? false;

        if (isValid) {
          final userData = result['user_data'];
          _currentUser = User.fromJson(userData);
          print('✅ Données utilisateur rafraîchies: ${_currentUser!.balance} FCFA');
          return true;
        }
      }

      print('❌ Échec du rafraîchissement utilisateur');
      return false;
    } catch (e) {
      print('❌ Erreur refreshUser: $e');
      return false;
    }
  }

  Future<bool> checkEmailExists(String email) async {
    try {
      final response = await client
          .from('users')
          .select('email')
          .eq('email', email.trim().toLowerCase())
          .maybeSingle();

      final exists = response != null;
      print('📧 Email $email ${exists ? "existe déjà" : "disponible"}');
      return exists;
    } catch (e) {
      print('❌ Erreur checkEmailExists: $e');
      return false;
    }
  }

  // =====================================================
  // MÉTHODES UTILITAIRES PRIVÉES
  // =====================================================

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

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(email.trim());
  }

  String _getReadableError(String error) {
    if (error.contains('Email ou mot de passe incorrect')) {
      return 'Identifiants incorrects. Vérifiez votre email et mot de passe.';
    } else if (error.contains('Compte verrouillé') || error.contains('Trop de tentatives')) {
      return 'Compte temporairement verrouillé suite à trop de tentatives. Réessayez plus tard.';
    } else if (error.contains('Cet email est déjà utilisé')) {
      return 'Un compte existe déjà avec cet email. Essayez de vous connecter.';
    } else if (error.contains('Format d\'email invalide')) {
      return 'Format d\'email invalide. Vérifiez votre saisie.';
    } else if (error.contains('au moins 6 caractères')) {
      return 'Le mot de passe doit contenir au moins 6 caractères.';
    } else if (error.contains('champs obligatoires')) {
      return 'Veuillez remplir tous les champs obligatoires.';
    } else if (error.contains('Session expirée')) {
      return 'Votre session a expiré. Veuillez vous reconnecter.';
    } else if (error.contains('Supabase non initialisé')) {
      return 'Problème de connexion. Vérifiez votre connexion internet.';
    } else if (error.contains('connection') || error.contains('network')) {
      return 'Problème de réseau. Vérifiez votre connexion internet.';
    } else {
      return 'Une erreur inattendue s\'est produite. Réessayez plus tard.';
    }
  }

  Future<String> _getDeviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      String? deviceId = prefs.getString('device_id');
      
      if (deviceId == null) {
        deviceId = _uuid.v4();
        await prefs.setString('device_id', deviceId);
      }
      
      return deviceId;
    } catch (e) {
      return _uuid.v4();
    }
  }

  // =====================================================
  // NETTOYAGE
  // =====================================================

  Future<void> cleanup() async {
    await _clearSavedSession();
  }

  void dispose() {
    _currentUser = null;
    _currentSession = null;
  }

  // =====================================================
  // MÉTHODES DE MONITORING
  // =====================================================

  Future<Map<String, dynamic>> getAuthStats() async {
    try {
      final response = await client
          .from('auth_monitoring')
          .select();

      final stats = <String, dynamic>{};
      for (final row in response) {
        stats[row['metric']] = row['value'];
      }

      return stats;
    } catch (e) {
      print('❌ Erreur getAuthStats: $e');
      return {};
    }
  }

  Future<bool> cleanupExpiredSessions() async {
    try {
      final result = await client.rpc('cleanup_expired_sessions');
      print('🧹 Sessions nettoyées: $result');
      return true;
    } catch (e) {
      print('❌ Erreur cleanupExpiredSessions: $e');
      return false;
    }
  }

// Méthode helper pour tester la connection
Future<bool> testDatabaseConnection() async {
  try {
    print('🔍 Test de connection à la base de données...');
    
    // Test simple de la fonction
    final response = await client.rpc('authenticate_user', params: {
      'email_param': 'test@test.com',
      'password_param': 'invalidpassword',
    });
    
    print('✅ Connection à la base de données OK');
    print('   Réponse reçue (même si échec d\'auth): ${response != null}');
    
    return true;
  } catch (e) {
    print('❌ Erreur de connection: $e');
    
    if (e.toString().contains('Could not choose the best candidate function')) {
      print('❌ PROBLÈME: Conflit de surcharge de fonction toujours présent !');
      print('   👉 Exécutez le script SQL de la Solution 3 dans Supabase');
      return false;
    }
    
    return false;
  }
}

// Message d'erreur amélioré

}