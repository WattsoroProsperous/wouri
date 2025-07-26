import 'package:cash_management_app/models/data_model.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../services/database_service.dart';
import '../services/custom_auth_service.dart'; // NOUVEAU SERVICE

// =====================================================
// AUTH PROVIDER AMÉLIORÉ AVEC SYSTÈME PERSONNALISÉ
// =====================================================

class AuthProvider with ChangeNotifier {
  final CustomAuthService _authService = CustomAuthService();
  final DatabaseService _databaseService = DatabaseService();
  
  DatabaseService get databaseService => _databaseService;
  CustomAuthService get authService => _authService;

  User? _currentUser;
  AuthSession? _currentSession;
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _sessionWatcher;

  // Getters
  User? get currentUser => _currentUser;
  AuthSession? get currentSession => _currentSession;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _authService.isAuthenticated && _currentUser != null;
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
  // MÉTHODES D'AUTHENTIFICATION
  // =====================================================

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      // Validation des entrées
      if (email.trim().isEmpty || password.isEmpty) {
        _setError('Veuillez remplir tous les champs');
        return false;
      }

      if (!_isValidEmail(email)) {
        _setError('Format d\'email invalide');
        return false;
      }

      print('🔐 Tentative de connexion: $email');

      // Utiliser le service d'authentification personnalisé
      final result = await _authService.signIn(email.trim(), password);

      if (result.success && result.user != null) {
        _currentUser = result.user;
        _currentSession = result.session;
        
        // Démarrer la surveillance de session
        _startSessionWatcher();
        
        print('✅ Connexion réussie: ${_currentUser!.name}');
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Erreur de connexion');
        return false;
      }

    } catch (e) {
      print('❌ Erreur signIn: $e');
      _setError(_getReadableError(e.toString()));
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required String location,
    required bool isTrustedCompany,
    String? phone,
    double? latitude,
    double? longitude,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Validations
      final validationError = _validateSignUpData(
        email: email,
        password: password,
        name: name,
        location: location,
      );

      if (validationError != null) {
        _setError(validationError);
        return false;
      }

      // Vérifier si l'email existe déjà
      final emailExists = await _authService.checkEmailExists(email.trim());
      if (emailExists) {
        _setError('Cet email est déjà utilisé');
        return false;
      }

      print('📝 Tentative d\'inscription: $email');

      // Utiliser le service d'authentification personnalisé
      final result = await _authService.signUp(
        email: email.trim(),
        password: password,
        name: name.trim(),
        location: location.trim(),
        isTrustedCompany: isTrustedCompany,
        phone: phone?.trim(),
        latitude: latitude,
        longitude: longitude,
      );

      if (result.success && result.user != null) {
        _currentUser = result.user;
        _currentSession = result.session;
        
        // Démarrer la surveillance de session si connecté
        if (_currentSession != null) {
          _startSessionWatcher();
        }
        
        print('✅ Inscription réussie: ${_currentUser!.name}');
        _setLoading(false);
        notifyListeners();
        return true;
      } else {
        _setError(result.message ?? 'Erreur lors de la création du compte');
        return false;
      }

    } catch (e) {
      print('❌ Erreur signUp: $e');
      _setError(_getReadableError(e.toString()));
      return false;
    }
  }

  Future<void> signOut() async {
    _setLoading(true);

    try {
      // Arrêter la surveillance de session
      _stopSessionWatcher();
      
      await _authService.signOut();
      
      _currentUser = null;
      _currentSession = null;
      _clearError();
      
      print('👋 Déconnexion réussie');
    } catch (e) {
      print('❌ Erreur signOut: $e');
      _setError(_getReadableError(e.toString()));
    }

    _setLoading(false);
    notifyListeners();
  }

  Future<void> checkAuthStatus() async {
    _setLoading(true);
    _clearError();

    try {
      print('🔍 Vérification du statut d\'authentification...');
      
      final isAuthenticated = await _authService.checkAuthStatus();
      
      if (isAuthenticated) {
        _currentUser = _authService.currentUser;
        _currentSession = _authService.currentSession;
        
        // Démarrer la surveillance de session
        _startSessionWatcher();
        
        print('✅ Utilisateur connecté: ${_currentUser?.name}');
      } else {
        _currentUser = null;
        _currentSession = null;
        print('❌ Aucune session valide trouvée');
      }

    } catch (e) {
      print('❌ Erreur checkAuthStatus: $e');
      _currentUser = null;
      _currentSession = null;
      _setError(_getReadableError(e.toString()));
    }

    _setLoading (false);
    notifyListeners();
  }

  Future<void> refreshUser() async {
    if (_currentUser == null) return;

    try {
      final success = await _authService.refreshUser();
      if (success) {
        _currentUser = _authService.currentUser;
        print('✅ Données utilisateur rafraîchies: ${_currentUser!.balance} FCFA');
        notifyListeners();
      }
    } catch (e) {
      print('❌ Erreur refreshUser: $e');
    }
  }

  // =====================================================
  // MÉTHODES DE VALIDATION
  // =====================================================

  Future<bool> checkEmailAvailability(String email) async {
    try {
      return !(await _authService.checkEmailExists(email.trim()));
    } catch (e) {
      print('❌ Erreur vérification email: $e');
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
  // GESTION DES SESSIONS
  // =====================================================

  void _startSessionWatcher() {
    _sessionWatcher?.cancel();
    _sessionWatcher = Timer.periodic(Duration(minutes: 5), (_) {
      _checkSessionHealth();
    });
    print('🕐 Surveillance de session démarrée');
  }

  void _stopSessionWatcher() {
    _sessionWatcher?.cancel();
    _sessionWatcher = null;
    print('⏹️ Surveillance de session arrêtée');
  }

  Future<void> _checkSessionHealth() async {
    if (_currentSession == null) return;

    // Vérifier si la session expire bientôt (moins de 24h)
    final timeRemaining = sessionTimeRemaining;
    if (timeRemaining != null && timeRemaining.inHours < 24) {
      print('⚠️ Session expire bientôt: ${timeRemaining.inHours}h restantes');
      await extendSession();
    }

    // Vérifier si la session est expirée
    if (_currentSession!.isExpired) {
      print('❌ Session expirée, déconnexion automatique');
      await signOut();
    }
  }

  Future<void> extendSession() async {
    if (_currentUser == null || _currentSession == null) return;

    try {
      // Vérifier que la session est toujours valide
      final isValid = await _authService.checkAuthStatus();
      if (isValid) {
        _currentSession = _authService.currentSession;
        print('✅ Session étendue');
        notifyListeners();
      }
    } catch (e) {
      print('❌ Erreur extension session: $e');
    }
  }

  // =====================================================
  // MÉTHODES UTILITAIRES
  // =====================================================

  void _setLoading(bool loading) {
    _isLoading = loading;
    if (!loading) notifyListeners();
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

  // =====================================================
  // NETTOYAGE
  // =====================================================

  @override
  void dispose() {
    _stopSessionWatcher();
    _authService.dispose();
    super.dispose();
  }
}

// =====================================================
// USER PROVIDER (INCHANGÉ - FONCTIONNE AVEC LE NOUVEAU SYSTÈME)
// =====================================================

class UserProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  User? _user;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription<User?>? _subscription;

  User? get user => _user;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;

  void startWatching(String accountNumber) {
    if (_isWatching) return;
    
    _subscription?.cancel();
    _isWatching = true;
    _errorMessage = null;
    notifyListeners();

    _subscription = _databaseService.watchUser(accountNumber).listen(
      (user) {
        _user = user;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = 'Erreur temps réel utilisateur: ${error.toString()}';
        print('Erreur stream user: $error');
        notifyListeners();
        
        // Tentative de reconnexion après 5 secondes
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching) {
            print('Tentative de reconnexion du stream utilisateur...');
            startWatching(accountNumber);
          }
        });
      },
    );
  }

  void stopWatching() {
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

// =====================================================
// CASH REQUESTS PROVIDER (INCHANGÉ)
// =====================================================

class CashRequestsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<CashRequest> _cashRequests = [];
  bool _isLoading = false;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription? _subscription;
  String? _currentUserAccount;
  String? _currentMerchantId;

  List<CashRequest> get cashRequests => _cashRequests;
  bool get isLoading => _isLoading;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;

  List<CashRequest> getPendingRequestsForMerchant(String merchantId) {
    return _cashRequests.where((req) => 
      req.merchantId == merchantId && 
      req.status == 'matched'
    ).toList();
  }

  List<CashRequest> getReadyRequestsForUser(String userAccount) {
    return _cashRequests.where((req) => 
      req.userAccount == userAccount && 
      (req.status == 'validated' || req.status == 'qr_generated') && 
      req.qrCode != null
    ).toList();
  }

  Future<void> loadCashRequests({String? userAccount, String? merchantId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _cashRequests = await _databaseService.getCashRequests(
        userAccount: userAccount,
        merchantId: merchantId,
      );
    } catch (e) {
      _errorMessage = 'Erreur chargement demandes: ${e.toString()}';
      print('Erreur loadCashRequests: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void startWatching({String? userAccount, String? merchantId}) {
    // Sauvegarder les paramètres pour la reconnexion
    _currentUserAccount = userAccount;
    _currentMerchantId = merchantId;
    
    _subscription?.cancel();
    _isWatching = true;
    _errorMessage = null;
    notifyListeners();

    print('Démarrage du stream cash requests pour user: $userAccount, merchant: $merchantId');

    _subscription = _databaseService.watchCashRequests(
      userAccount: userAccount,
      merchantId: merchantId,
    ).listen(
      (requests) {
        print('Reçu ${requests.length} demandes de cash via stream');
        _cashRequests = requests;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = 'Erreur temps réel: ${error.toString()}';
        print('Erreur stream cash requests: $error');
        notifyListeners();
        
        // Tentative de reconnexion après 5 secondes
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching) {
            print('Tentative de reconnexion du stream cash requests...');
            startWatching(userAccount: _currentUserAccount, merchantId: _currentMerchantId);
          }
        });
      },
    );
  }

  void stopWatching() {
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    _currentUserAccount = null;
    _currentMerchantId = null;
    notifyListeners();
  }

  void restartWatching() {
    if (_currentUserAccount != null || _currentMerchantId != null) {
      print('Redémarrage du stream cash requests...');
      startWatching(userAccount: _currentUserAccount, merchantId: _currentMerchantId);
    }
  }

  Future<bool> addCashRequest(CashRequest request) async {
    try {
      final success = await _databaseService.addCashRequest(request);
      if (success) {
        print('Demande de cash ajoutée avec succès: ${request.id}');
        // La mise à jour se fera via le stream en temps réel
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Erreur ajout demande: ${e.toString()}';
      print('Erreur addCashRequest: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCashRequestStatus(
    String requestId,
    String status, {
    String? qrCode,
    String? trustedPersonName,
    String? trustedPersonPhone,
    double? adjustedAmount,
    DateTime? pickupDate,
    String? merchantNotes,
  }) async {
    try {
      final success = await _databaseService.updateCashRequestStatus(
        requestId,
        status,
        qrCode: qrCode,
        trustedPersonName: trustedPersonName,
        trustedPersonPhone: trustedPersonPhone,
        adjustedAmount: adjustedAmount,
        pickupDate: pickupDate,
        merchantNotes: merchantNotes,
      );
      
      if (success) {
        print('Statut mis à jour: $requestId -> $status');
      }
      
      return success;
    } catch (e) {
      _errorMessage = 'Erreur mise à jour: ${e.toString()}';
      print('Erreur updateCashRequestStatus: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeCashTransaction(String requestId) async {
    try {
      final success = await _databaseService.completeCashTransaction(requestId);
      if (success) {
        print('Transaction complétée: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur finalisation: ${e.toString()}';
      print('Erreur completeCashTransaction: $e');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    print('Disposition du CashRequestsProvider');
    _subscription?.cancel();
    super.dispose();
  }
}

// =====================================================
// TRANSACTIONS PROVIDER (INCHANGÉ)
// =====================================================

class TransactionsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription? _subscription;
  String? _currentAccountNumber;

  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;

  Future<void> loadTransactions(String accountNumber) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transactions = await _databaseService.getTransactionsForUser(accountNumber);
      print('Chargé ${_transactions.length} transactions pour $accountNumber');
    } catch (e) {
      _errorMessage = 'Erreur chargement transactions: ${e.toString()}';
      print('Erreur loadTransactions: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void startWatching(String accountNumber) {
    _currentAccountNumber = accountNumber;
    
    _subscription?.cancel();
    _isWatching = true;
    _errorMessage = null;
    notifyListeners();

    print('Démarrage du stream transactions pour: $accountNumber');

    _subscription = _databaseService.watchTransactions(accountNumber).listen(
      (transactions) {
        print('Reçu ${transactions.length} transactions via stream');
        _transactions = transactions;
        notifyListeners();
      },
      onError: (error) {
        _errorMessage = 'Erreur temps réel: ${error.toString()}';
        print('Erreur stream transactions: $error');
        notifyListeners();
        
        // Tentative de reconnexion après 5 secondes
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching && _currentAccountNumber != null) {
            print('Tentative de reconnexion du stream transactions...');
            startWatching(_currentAccountNumber!);
          }
        });
      },
    );
  }

  void stopWatching() {
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    _currentAccountNumber = null;
    notifyListeners();
  }

  void restartWatching() {
    if (_currentAccountNumber != null) {
      print('Redémarrage du stream transactions...');
      startWatching(_currentAccountNumber!);
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    print('Disposition du TransactionsProvider');
    _subscription?.cancel();
    super.dispose();
  }
}

// =====================================================
// PAYMENT REQUESTS PROVIDER (INCHANGÉ)
// =====================================================

class PaymentRequestsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<PaymentRequest> _paymentRequests = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<PaymentRequest> get paymentRequests => _paymentRequests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadPaymentRequests({
    String? fromAccount,
    String? toAccount,
    String? merchantId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _paymentRequests = await _databaseService.getPaymentRequests(
        fromAccount: fromAccount,
        toAccount: toAccount,
        merchantId: merchantId,
      );
      print('Chargé ${_paymentRequests.length} demandes de paiement');
    } catch (e) {
      _errorMessage = 'Erreur chargement demandes paiement: ${e.toString()}';
      print('Erreur loadPaymentRequests: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addPaymentRequest(PaymentRequest request) async {
    try {
      final success = await _databaseService.addPaymentRequest(request);
      if (success) {
        print('Demande de paiement ajoutée: ${request.id}');
        await loadPaymentRequests(); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur ajout demande paiement: ${e.toString()}';
      print('Erreur addPaymentRequest: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> approvePaymentRequest(String requestId) async {
    try {
      final success = await _databaseService.approvePaymentRequest(requestId);
      if (success) {
        print('Demande de paiement approuvée: $requestId');
        await loadPaymentRequests(); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur approbation paiement: ${e.toString()}';
      print('Erreur approvePaymentRequest: $e');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

// =====================================================
// CONTACTS PROVIDER (INCHANGÉ)
// =====================================================

class ContactsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<Contact> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Contact> get contacts => _contacts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadContacts(String userAccount) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _contacts = await _databaseService.getContacts(userAccount);
      print('Chargé ${_contacts.length} contacts');
    } catch (e) {
      _errorMessage = 'Erreur chargement contacts: ${e.toString()}';
      print('Erreur loadContacts: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addContact(Contact contact) async {
    try {
      final success = await _databaseService.addContact(contact);
      if (success) {
        print('Contact ajouté: ${contact.name}');
        await loadContacts(contact.userAccount); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur ajout contact: ${e.toString()}';
      print('Erreur addContact: $e');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

// =====================================================
// NOTIFICATIONS PROVIDER (INCHANGÉ)
// =====================================================

class NotificationsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<AppNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<AppNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  Future<void> loadNotifications(String userAccount) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _notifications = await _databaseService.getNotifications(userAccount);
      print('Chargé ${_notifications.length} notifications (${unreadCount} non lues)');
    } catch (e) {
      _errorMessage = 'Erreur chargement notifications: ${e.toString()}';
      print('Erreur loadNotifications: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      final success = await _databaseService.markNotificationAsRead(notificationId);
      if (success) {
        // Mettre à jour localement
        final index = _notifications.indexWhere((n) => n.id == notificationId);
        if (index != -1) {
          _notifications[index] = AppNotification(
            id: _notifications[index].id,
            userAccount: _notifications[index].userAccount,
            title: _notifications[index].title,
            message: _notifications[index].message,
            type: _notifications[index].type,
            relatedId: _notifications[index].relatedId,
            isRead: true,
            priority: _notifications[index].priority,
            createdAt: _notifications[index].createdAt,
            readAt: DateTime.now(),
          );
          notifyListeners();
          print('Notification marquée comme lue: $notificationId');
        }
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur marquage notification: ${e.toString()}';
      print('Erreur markAsRead: $e');
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

// =====================================================
// MERCHANT STATS PROVIDER (INCHANGÉ)
// =====================================================

class MerchantStatsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  Map<String, dynamic> _stats = {};
  bool _isLoading = false;
  String? _errorMessage;
  Timer? _refreshTimer;

  Map<String, dynamic> get stats => _stats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get pendingRequests => _stats['pending_requests'] ?? 0;
  int get totalProcessed => _stats['total_processed'] ?? 0;
  double get totalAmountProcessed => (_stats['total_amount_processed'] ?? 0.0).toDouble();
  double get balance => (_stats['balance'] ?? 0.0).toDouble();

  Future<void> loadStats(String merchantAccount) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _stats = await _databaseService.getMerchantDashboardStats(merchantAccount);
      print('Stats marchand chargées: $pendingRequests demandes en attente, balance: $balance');
    } catch (e) {
      _errorMessage = 'Erreur chargement statistiques: ${e.toString()}';
      print('Erreur loadStats: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  void startAutoRefresh(String merchantAccount, {Duration interval = const Duration(minutes: 1)}) {
    print('Démarrage de l\'actualisation automatique des stats (${interval.inSeconds}s)');
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(interval, (_) {
      loadStats(merchantAccount);
    });
  }

  void stopAutoRefresh() {
    print('Arrêt de l\'actualisation automatique des stats');
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    print('Disposition du MerchantStatsProvider');
    _refreshTimer?.cancel();
    super.dispose();
  }
}

// =====================================================
// PROVIDER MANAGER (INCHANGÉ)
// =====================================================

class ProviderManager {
  static final ProviderManager _instance = ProviderManager._internal();
  factory ProviderManager() => _instance;
  ProviderManager._internal();

  bool _isConnected = true;
  Timer? _healthCheckTimer;

  bool get isConnected => _isConnected;

  void startHealthCheck(List<dynamic> providers) {
    _healthCheckTimer?.cancel();
    _healthCheckTimer = Timer.periodic(Duration(minutes: 2), (_) {
      _checkProvidersHealth(providers);
    });
  }

  void stopHealthCheck() {
    _healthCheckTimer?.cancel();
  }

  void _checkProvidersHealth(List<dynamic> providers) {
    print('Vérification de l\'état des providers...');
    
    for (final provider in providers) {
      if (provider is CashRequestsProvider && provider.isWatching) {
        if (provider.errorMessage != null) {
          print('Redémarrage du CashRequestsProvider suite à une erreur');
          provider.restartWatching();
        }
      } else if (provider is TransactionsProvider && provider.isWatching) {
        if (provider.errorMessage != null) {
          print('Redémarrage du TransactionsProvider suite à une erreur');
          provider.restartWatching();
        }
      }
    }
  }

  void dispose() {
    stopHealthCheck();
  }
}