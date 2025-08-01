import 'dart:async';

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/providers/transaction_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;

import '../services/custom_auth_service.dart';
import '../services/database_service.dart';

// =====================================================
// AUTH PROVIDER AVEC SYSTÈME PERSONNALISÉ AMÉLIORÉ
// =====================================================





// =====================================================
// USER PROVIDER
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
// CASH REQUESTS PROVIDER (MIS À JOUR)
// =====================================================

class CashRequestsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  final AuthProvider _authProvider = AuthProvider();
  SupabaseClient get _supabase => Supabase.instance.client;
  final CashRequestExpirationService _expirationService = CashRequestExpirationService();
  List<CashRequest> _cashRequests = [];
  bool _isLoading = false;
  bool _isWatching = false;
  String? _errorMessage;
  StreamSubscription? _subscription;
  String? _currentUserAccount;
  String? _currentMerchantAccount;
  // ⭐ AJOUT CRITIQUE : Flag pour éviter les opérations sur un provider disposé
  bool _isDisposed = false;


  List<CashRequest> get cashRequests => _cashRequests;
  bool get isLoading => _isLoading;
  bool get isWatching => _isWatching;
  String? get errorMessage => _errorMessage;

    void setLoading(bool loading) {
    if (_isDisposed) return; // 🛡️ Protection
    _isLoading = loading;
    notifyListeners();
  }

 void setError(String error) {
    if (_isDisposed) return; // 🛡️ Protection
    _errorMessage = error;
    notifyListeners();
  }

  List<CashRequest> getPendingRequestsForMerchant(String merchantAccount) {
    return _cashRequests.where((req) => 
      req.merchantAccount == merchantAccount && 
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

  Future<void> loadCashRequests({String? userAccount, String? merchantAccount}) async {
    if (_isDisposed) return; // 🛡️ Protection
    _isLoading = true;
    _errorMessage = null;
   if (!_isDisposed) notifyListeners();

    try {
      _cashRequests = await _databaseService.getCashRequests(
        userAccount: userAccount,
        merchantAccount: merchantAccount,
      );
    } catch (e) {
      _errorMessage = 'Erreur chargement demandes: ${e.toString()}';
      print('Erreur loadCashRequests: $e');
    }

   if (!_isDisposed) {
      _isLoading = false;
      notifyListeners();
    }
  }
  Future<bool> updateCashRequestStatus(
    String requestId,
    String newStatus, {
    String? qrCode,
    double? adjustedAmount,
    DateTime? pickupDate,
    String? merchantNotes,
    String? merchantAccount,      // ⭐ AJOUT
    String? merchantName,         // ⭐ AJOUT
    String? merchantLocation,     // ⭐ AJOUT
    required String cancellationReason,
  }) async {

     if (_isDisposed) return false; // 🛡️ Protection
    try {
      setLoading(true);
      
      final success = await _databaseService.updateCashRequestStatus(
        requestId,
        newStatus,
        qrCode: qrCode,
        adjustedAmount: adjustedAmount,
        pickupDate: pickupDate,
        merchantNotes: merchantNotes,
        merchantAccount: merchantAccount,      // ⭐ AJOUT
        merchantName: merchantName,           // ⭐ AJOUT
        merchantLocation: merchantLocation,   // ⭐ AJOUT
        cancellationReason: cancellationReason,
      );
      
      if (success && !_isDisposed) {
        // Recharger les demandes pour avoir les données à jour
        await loadCashRequests(
          merchantAccount: _currentMerchantAccount,
          userAccount: _currentUserAccount,
        );
      }
      
      return success;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur mise à jour statut: $e');
      }
      if (!_isDisposed) {
        setError('Erreur lors de la mise à jour');
      }
      return false;
    } finally {
      if (!_isDisposed) {
        setLoading(false);
      }
    }
  
  }


  // ⭐ MODIFICATION : startWatching avec protection
  void startWatching({String? userAccount, String? merchantAccount, required String merchantId}) {
    if (_isDisposed) return; // 🛡️ Protection critique
    
    // Sauvegarder les paramètres pour la reconnexion
    _currentUserAccount = userAccount;
    _currentMerchantAccount = merchantAccount;
    
    // ⭐ AMÉLIORATION : Arrêter proprement l'ancien watcher
    stopWatching();
    
    _isWatching = true;
    _errorMessage = null;
    if (!_isDisposed) notifyListeners();

    print('Démarrage du stream cash requests pour user: $userAccount, merchant: $merchantAccount');

    _subscription = _databaseService.watchCashRequests(
      userAccount: userAccount,
      merchantAccount: merchantAccount,
    ).listen(
      (requests) {
        if (_isDisposed) return; // 🛡️ Protection dans le callback
        
        print('Reçu ${requests.length} demandes de cash via stream');
        _cashRequests = requests;
        notifyListeners();
      },
      onError: (error) {
        if (_isDisposed) return; // 🛡️ Protection dans l'erreur
        
        _errorMessage = 'Erreur temps réel: ${error.toString()}';
        print('Erreur stream cash requests: $error');
        notifyListeners();
        
        // Tentative de reconnexion avec protection
        Future.delayed(Duration(seconds: 5), () {
          if (_isWatching && !_isDisposed) {
            print('Tentative de reconnexion du stream cash requests...');
            startWatching(
              userAccount: _currentUserAccount, 
              merchantAccount: _currentMerchantAccount, 
              merchantId: ''
            );
          }
        });
      },
    );

    // Démarrer le service d'expiration
    if (!_isDisposed) {
      _expirationService.startExpirationWatcher();
    }
  }


  // ⭐ NOUVELLE MÉTHODE CRITIQUE : stopWatching propre
  void stopWatching() {
    print('🛑 Arrêt du watcher CashRequests');
    
    _subscription?.cancel();
    _subscription = null;
    _isWatching = false;
    
    // Ne pas réinitialiser les comptes si on veut permettre la reconnexion
    // _currentUserAccount = null;
    // _currentMerchantAccount = null;
    
    if (!_isDisposed) notifyListeners();
  }

  // ⭐ MODIFICATION : restartWatching avec protection
  void restartWatching() {
    if (_isDisposed) return; // 🛡️ Protection
    
    if (_currentUserAccount != null || _currentMerchantAccount != null) {
      print('Redémarrage du stream cash requests...');
      startWatching(
        userAccount: _currentUserAccount, 
        merchantAccount: _currentMerchantAccount, 
        merchantId: ''
      );
    }
  }


  // Autres méthodes avec protection similaire...
  Future<bool> addCashRequest(CashRequest request) async {
    if (_isDisposed) return false;
    
    try {
      final success = await _databaseService.addCashRequest(request);
      if (success && !_isDisposed) {
        print('Demande de cash ajoutée avec succès: ${request.id}');
        return true;
      }
      return success;
    } catch (e) {
      if (!_isDisposed) {
        _errorMessage = 'Erreur ajout demande: ${e.toString()}';
        print('Erreur addCashRequest: $e');
        notifyListeners();
      }
      return false;
    }
  }

  void clearError() {
    if (_isDisposed) return;
    _errorMessage = null;
    notifyListeners();
  }
  Future<bool> loadAllCashRequests() async {
  try {
    setLoading(true);
    
    if (kDebugMode) {
      print('🔄 Chargement de TOUTES les demandes cash');
    }
    
    final requests = await _databaseService.getAllCashRequests(); // ⭐ NOUVELLE MÉTHODE DB
    
    if (requests != null) {
      _cashRequests = requests;
      if (kDebugMode) {
        print('✅ ${requests.length} demandes chargées (toutes)');
      }
      notifyListeners();
      return true;
    }
    
    return false;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur chargement toutes demandes: $e');
    }
    setError('Erreur lors du chargement des demandes');
    return false;
  } finally {
    setLoading(false);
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

  // Dans votre CashRequestsProvider, ajoutez cette méthode optimisée :
 Future<bool> completeCashTransactionOptimized(String requestId) async {
   if (_isDisposed) return false; // 🛡️ Protection
    try {
      if (kDebugMode) {
        print('🔒 Appel fonction SQL optimisée pour: $requestId');
      }

      final user = _authProvider.currentUser;
       if (user == null || _isDisposed) {
        if (kDebugMode) {
          print('❌ Utilisateur non connecté ou provider disposé');
        }
        return false;
      }

      // ⭐ CORRECTION : Appel RPC avec gestion d'erreur
      final response = await _supabase.rpc(
        'process_cash_request_qr_scan',
        params: {
          'request_id_param': requestId,
          'merchant_account_param': user.accountNumber,
        },
      ).timeout(
        Duration(seconds: 10), // Timeout de sécurité
        onTimeout: () {
          throw TimeoutException('Timeout lors du traitement SQL');
        },
      );
       
      if (_isDisposed) return false; 

      if (kDebugMode) {
        print('📡 Réponse SQL reçue: $response');
      }

      // ⭐ AMÉLIORATION : Vérification de la réponse
      if (response == null) {
        if (kDebugMode) {
          print('❌ Réponse SQL nulle');
        }
        return false;
      }

      final result = response as Map<String, dynamic>;
      final success = result['success'] as bool? ?? false;

      if (success && !_isDisposed) {
        if (kDebugMode) {
          print('✅ Transaction SQL réussie');
          print('📊 Détails: $result');
        }
        
        // Rafraîchir les données locales
        await loadCashRequests(merchantAccount: user.accountNumber);
        if (!_isDisposed) notifyListeners();
        return true;
      } else {
        final error = result['error'] as String? ?? 'Erreur inconnue';
        if (kDebugMode) {
          print('❌ Erreur SQL: $error');
        }
        if (!_isDisposed) {
          _errorMessage = 'Erreur de traitement: $error';
          notifyListeners();
        }
        return false;
      }

    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('⏰ Timeout: $e');
      }
      if (!_isDisposed) {
        _errorMessage = 'Délai d\'attente dépassé';
        notifyListeners();
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('💥 Exception completeCashTransactionOptimized: $e');
      }
     if (!_isDisposed) {
        _errorMessage = 'Erreur système: $e';
        notifyListeners();
      }
      return false;
    }
  }



  @override
void dispose() {
    print('🧹 Nettoyage du CashRequestsProvider...');
    
    // ⭐ CRITIQUE : Marquer comme disposé EN PREMIER
    _isDisposed = true;
    
    // Arrêter le watcher
    stopWatching();
    
    // Arrêter le service d'expiration
    try {
      _expirationService.stopExpirationWatcher();
    } catch (e) {
      print('⚠️ Erreur arrêt expiration service: $e');
    }
    
    // Nettoyer les références
    _cashRequests.clear();
    _currentUserAccount = null;
    _currentMerchantAccount = null;
    _errorMessage = null;
    
    super.dispose();
    print('✅ CashRequestsProvider nettoyé');
  }
}
class ThirdPartyPaymentProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<ThirdPartyPaymentRequest> _paymentRequests = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<ThirdPartyPaymentRequest> get paymentRequests => _paymentRequests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ⭐ NOUVELLES MÉTHODES UTILISANT LES FONCTIONS POSTGRESQL

  /// Commencer le traitement d'un paiement tiers (débite client, crédite merchant)
  Future<bool> startProcessing(String requestId, String merchantAccount) async {
    try {
      final success = await _databaseService.startThirdPartyPaymentProcessing(requestId, merchantAccount);
      if (success) {
        await loadThirdPartyPaymentRequests(merchantAccount: merchantAccount);
        print('✅ Traitement paiement tiers démarré: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur démarrage traitement: ${e.toString()}';
      print('❌ Erreur startProcessing: $e');
      notifyListeners();
      return false;
    }
  }

  /// Terminer un paiement tiers avec succès
  Future<bool> completePayment(String requestId, String merchantAccount) async {
    try {
      final success = await _databaseService.completeThirdPartyPayment(requestId, merchantAccount);
      if (success) {
        await loadThirdPartyPaymentRequests(merchantAccount: merchantAccount);
        print('✅ Paiement tiers terminé: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur finalisation paiement: ${e.toString()}';
      print('❌ Erreur completePayment: $e');
      notifyListeners();
      return false;
    }
  }

  /// Rejeter un paiement tiers (avec remboursement si nécessaire)
  Future<bool> rejectPayment(String requestId, String merchantAccount, String rejectionReason) async {
    try {
      final success = await _databaseService.rejectThirdPartyPayment(requestId, merchantAccount, rejectionReason);
      if (success) {
        await loadThirdPartyPaymentRequests(merchantAccount: merchantAccount);
        print('✅ Paiement tiers rejeté: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur rejet paiement: ${e.toString()}';
      print('❌ Erreur rejectPayment: $e');
      notifyListeners();
      return false;
    }
  }

  /// Annuler un paiement tiers (avec remboursement automatique)
  Future<bool> cancelPayment(String requestId, String merchantAccount, String cancellationReason) async {
    try {
      final success = await _databaseService.cancelThirdPartyPayment(requestId, merchantAccount, cancellationReason);
      if (success) {
        await loadThirdPartyPaymentRequests(merchantAccount: merchantAccount);
        print('✅ Paiement tiers annulé: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur annulation paiement: ${e.toString()}';
      print('❌ Erreur cancelPayment: $e');
      notifyListeners();
      return false;
    }
  }

  // ⭐ MÉTHODE DE COMPATIBILITÉ (mise à jour pour utiliser les nouvelles fonctions)
  @override
  Future<bool> updateThirdPartyPaymentStatus(
    String requestId,
    String status, {
    String? rejectionReason,
    String? merchantNotes,
  }) async {
    try {
      final success = await _databaseService.updateThirdPartyPaymentStatus(
        requestId,
        status,
        rejectionReason: rejectionReason,
        merchantNotes: merchantNotes,
      );
      
      if (success) {
        print('✅ Statut paiement tiers mis à jour: $requestId -> $status');
        await loadThirdPartyPaymentRequests(); // Recharger la liste
      }
      
      return success;
    } catch (e) {
      _errorMessage = 'Erreur mise à jour paiement tiers: ${e.toString()}';
      print('❌ Erreur updateThirdPartyPaymentStatus: $e');
      notifyListeners();
      return false;
    }
  }

  // Les autres méthodes restent identiques...
  Future<void> loadThirdPartyPaymentRequests({
    String? userAccount,
    String? merchantAccount,
    String? status,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _paymentRequests = await _databaseService.getThirdPartyPaymentRequests(
        userAccount: userAccount,
        merchantAccount: merchantAccount,
        status: status,
      );
      print('✅ Chargé ${_paymentRequests.length} demandes de paiement tiers');
    } catch (e) {
      _errorMessage = 'Erreur chargement demandes paiement tiers: ${e.toString()}';
      print('❌ Erreur loadThirdPartyPaymentRequests: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addThirdPartyPaymentRequest(ThirdPartyPaymentRequest request) async {
    try {
      final success = await _databaseService.addThirdPartyPaymentRequest(request);
      if (success) {
        print('✅ Demande de paiement tiers ajoutée: ${request.id}');
        await loadThirdPartyPaymentRequests(); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur ajout demande paiement tiers: ${e.toString()}';
      print('❌ Erreur addThirdPartyPaymentRequest: $e');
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
// MÉTHODES MISES À JOUR POUR BankTransferProvider
// =====================================================

class BankTransferProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<BankTransferRequest> _transferRequests = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<BankTransferRequest> get transferRequests => _transferRequests;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // ⭐ NOUVELLES MÉTHODES UTILISANT LES FONCTIONS POSTGRESQL

  /// Commencer le traitement d'un virement bancaire (débite client, crédite merchant)
  Future<bool> startProcessing(String requestId, String merchantAccount) async {
    try {
      final success = await _databaseService.startBankTransferProcessing(requestId, merchantAccount);
      if (success) {
        await loadBankTransferRequests(merchantAccount: merchantAccount);
        print('✅ Traitement virement démarré: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur démarrage traitement: ${e.toString()}';
      print('❌ Erreur startProcessing: $e');
      notifyListeners();
      return false;
    }
  }

  /// Terminer un virement bancaire avec succès
  Future<bool> completeTransfer(
    String requestId, 
    String merchantAccount, {
    String? bankReference,
    String? bankReceiptUrl,
  }) async {
    try {
      final success = await _databaseService.completeBankTransfer(
        requestId, 
        merchantAccount,
        bankReference: bankReference,
        bankReceiptUrl: bankReceiptUrl,
      );
      if (success) {
        await loadBankTransferRequests(merchantAccount: merchantAccount);
        print('✅ Virement bancaire terminé: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur finalisation virement: ${e.toString()}';
      print('❌ Erreur completeTransfer: $e');
      notifyListeners();
      return false;
    }
  }

  /// Rejeter un virement bancaire (avec remboursement si nécessaire)
  Future<bool> rejectTransfer(String requestId, String merchantAccount, String rejectionReason) async {
    try {
      final success = await _databaseService.rejectBankTransfer(requestId, merchantAccount, rejectionReason);
      if (success) {
        await loadBankTransferRequests(merchantAccount: merchantAccount);
        print('✅ Virement bancaire rejeté: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur rejet virement: ${e.toString()}';
      print('❌ Erreur rejectTransfer: $e');
      notifyListeners();
      return false;
    }
  }

  /// Annuler un virement bancaire (avec remboursement automatique)
  Future<bool> cancelTransfer(String requestId, String merchantAccount, String cancellationReason) async {
    try {
      final success = await _databaseService.cancelBankTransfer(requestId, merchantAccount, cancellationReason);
      if (success) {
        await loadBankTransferRequests(merchantAccount: merchantAccount);
        print('✅ Virement bancaire annulé: $requestId');
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur annulation virement: ${e.toString()}';
      print('❌ Erreur cancelTransfer: $e');
      notifyListeners();
      return false;
    }
  }

  // ⭐ MÉTHODE DE COMPATIBILITÉ (mise à jour pour utiliser les nouvelles fonctions)
  @override
  Future<bool> updateBankTransferStatus(
    String requestId,
    String status, {
    String? bankReference,
    String? bankReceiptUrl,
    String? rejectionReason,
    String? merchantNotes,
  }) async {
    try {
      final success = await _databaseService.updateBankTransferStatus(
        requestId,
        status,
        bankReference: bankReference,
        bankReceiptUrl: bankReceiptUrl,
        rejectionReason: rejectionReason,
        merchantNotes: merchantNotes,
      );
      
      if (success) {
        print('✅ Statut virement bancaire mis à jour: $requestId -> $status');
        await loadBankTransferRequests(); // Recharger la liste
      }
      
      return success;
    } catch (e) {
      _errorMessage = 'Erreur mise à jour virement: ${e.toString()}';
      print('❌ Erreur updateBankTransferStatus: $e');
      notifyListeners();
      return false;
    }
  }

  // Les autres méthodes restent identiques...
  Future<void> loadBankTransferRequests({
    String? userAccount,
    String? merchantAccount,
    String? status,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _transferRequests = await _databaseService.getBankTransferRequests(
        userAccount: userAccount,
        merchantAccount: merchantAccount,
        status: status,
      );
      print('✅ Chargé ${_transferRequests.length} demandes de virement bancaire');
    } catch (e) {
      _errorMessage = 'Erreur chargement demandes virement: ${e.toString()}';
      print('❌ Erreur loadBankTransferRequests: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addBankTransferRequest(BankTransferRequest request) async {
    try {
      final success = await _databaseService.addBankTransferRequest(request);
      if (success) {
        print('✅ Demande de virement bancaire ajoutée: ${request.id}');
        await loadBankTransferRequests(); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur ajout demande virement: ${e.toString()}';
      print('❌ Erreur addBankTransferRequest: $e');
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
// TRUSTED CONTACTS PROVIDER (NOUVEAU)
// =====================================================

class TrustedContactsProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  
  List<TrustedContact> _contacts = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<TrustedContact> get contacts => _contacts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadTrustedContacts(String userAccount) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _contacts = await _databaseService.getTrustedContacts(userAccount);
      print('Chargé ${_contacts.length} contacts de confiance');
    } catch (e) {
      _errorMessage = 'Erreur chargement contacts: ${e.toString()}';
      print('Erreur loadTrustedContacts: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> addTrustedContact(TrustedContact contact) async {
    try {
      final success = await _databaseService.addTrustedContact(contact);
      if (success) {
        print('Contact de confiance ajouté: ${contact.contactName}');
        await loadTrustedContacts(contact.userAccount); // Recharger la liste
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erreur ajout contact: ${e.toString()}';
      print('Erreur addTrustedContact: $e');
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
// TRANSACTIONS PROVIDER (MIS À JOUR)
// =====================================================


// =====================================================
// NOTIFICATIONS PROVIDER (MIS À JOUR)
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
      print('Chargé ${_notifications.length} notifications ($unreadCount non lues)');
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
// MERCHANT STATS PROVIDER (MIS À JOUR)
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
// PROVIDER MANAGER (MIS À JOUR)
// =====================================================

class ProviderManager {
  static final ProviderManager _instance = ProviderManager._internal();
  factory ProviderManager() => _instance;
  ProviderManager._internal();

  final bool _isConnected = true;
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