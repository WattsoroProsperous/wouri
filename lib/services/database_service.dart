import 'package:cash_management_app/models/data_model.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  SupabaseClient get client {
    try {
      return Supabase.instance.client;
    } catch (e) {
      print('⚠️ Erreur accès client Supabase: $e');
      throw Exception('Supabase non initialisé. Veuillez initialiser Supabase avant d\'utiliser DatabaseService.');
    }
  }

  final Uuid _uuid = const Uuid();

  // Méthode pour vérifier si Supabase est disponible
  bool get isSupabaseAvailable {
    try {
      final supabaseClient = Supabase.instance.client;
      // Test basique pour vérifier que le client est fonctionnel
      return supabaseClient.auth != null;
    } catch (e) {
      print('⚠️ Supabase non disponible: $e');
      return false;
    }
  }
  // Wrapper sécurisé pour les opérations Supabase
  Future<T?> _safeSupabaseOperation<T>(
    Future<T> Function() operation, {
    String? operationName,
  }) async {
    try {
      if (!isSupabaseAvailable) {
        print('⚠️ Supabase non disponible pour: ${operationName ?? "opération"}');
        return null;
      }
      return await operation();
    } catch (e) {
      print('❌ Erreur ${operationName ?? "opération"}: $e');
      // ⭐ AJOUT: Plus de détails sur l'erreur
      if (e.toString().contains('not initialized') || e.toString().contains('initialize')) {
        print('💡 Suggestion: Attendez que Supabase soit complètement initialisé');
      }
      return null;
    }
  }

  // ⭐ NOUVELLE MÉTHODE: Attendre que Supabase soit prêt
  Future<bool> waitForSupabase({int maxAttempts = 10}) async {
    for (int i = 0; i < maxAttempts; i++) {
      if (isSupabaseAvailable) {
        print('✅ Supabase prêt après ${i + 1} tentative(s)');
        return true;
      }
      print('⏳ Attente de Supabase... tentative ${i + 1}/$maxAttempts');
      await Future.delayed(Duration(milliseconds: 500));
    }
    print('❌ Supabase non disponible après $maxAttempts tentatives');
    return false;
  }

  // =====================================================
  // AUTHENTIFICATION
  // =====================================================

  Future<User?> signInWithPhone(String phone, String password) async {
  return await _safeSupabaseOperation<User?>(() async {
    print('🔐 Authentification par téléphone: $phone');

    // Appeler la fonction PostgreSQL d'authentification par téléphone
    final response = await client.rpc('authenticate_user_by_phone',params:  {
      'phone_number': phone,
      'user_password': password,
    });

    if (response == null || response.isEmpty) {
      throw Exception('Réponse invalide du serveur');
    }

    final result = response[0];
    final isAuthenticated = result['is_authenticated'] as bool;

    if (!isAuthenticated) {
      final errorMessage = result['error_message'] as String?;
      throw Exception(errorMessage ?? 'Échec de l\'authentification');
    }

    // Récupérer les données utilisateur
    final userData = result['user_data'];
    if (userData == null) {
      throw Exception('Données utilisateur non trouvées');
    }

    final user = User.fromJson(Map<String, dynamic>.from(userData));
    print('✅ Connexion par téléphone réussie: ${user.name}');
    return user;

  }, operationName: 'signInWithPhone');
}

/// Inscription avec numéro de téléphone
Future<User?> signUpWithPhone({
  required String phone,
  required String password,
  required String name,
  required String location,
  required bool isTrustedCompany,
  String? email,
}) async {
  return await _safeSupabaseOperation<User?>(() async {
    print('📝 Inscription par téléphone: $phone');

    // Appeler la fonction PostgreSQL de création d'utilisateur par téléphone
    final response = await client.rpc('create_user_with_phone', params: {
      'phone_number': phone,
      'user_password': password,
      'user_name': name,
      'user_location': location,
      'is_merchant': isTrustedCompany,
      'user_email': email,
    });

    if (response == null || response.isEmpty) {
      throw Exception('Réponse invalide du serveur');
    }

    final result = response[0];
    final isCreated = result['is_created'] as bool;

    if (!isCreated) {
      final errorMessage = result['error_message'] as String?;
      throw Exception(errorMessage ?? 'Échec de la création du compte');
    }

    // Récupérer les données utilisateur
    final userData = result['user_data'];
    if (userData == null) {
      throw Exception('Données utilisateur non trouvées');
    }

    final user = User.fromJson(Map<String, dynamic>.from(userData));

    // Créer une notification de bienvenue
    await addNotification(AppNotification(
      id: _uuid.v4(),
      userAccount: user.accountNumber,
      title: isTrustedCompany ? 'Bienvenue marchand !' : 'Bienvenue !',
      message: isTrustedCompany 
          ? 'Votre compte marchand a été créé avec succès. Vous pouvez maintenant accepter des demandes de cash.'
          : 'Votre compte a été créé avec succès. Vous pouvez maintenant effectuer des retraits et dépôts.',
      type: 'welcome',
      priority: 'normal',
      createdAt: DateTime.now(),
    ));

    print('✅ Inscription par téléphone réussie: ${user.name}');
    return user;

  }, operationName: 'signUpWithPhone');
}

/// Vérifier si un numéro de téléphone existe déjà
Future<bool> checkPhoneExists(String phone) async {
  final result = await _safeSupabaseOperation<bool>(() async {
    final response = await client.rpc('check_phone_exists', params: {
      'phone_number': phone,
    });

    return response as bool? ?? false;
  }, operationName: 'checkPhoneExists');
  
  return result ?? false;
}

Future<User?> createUser({
  required String phone,
  required String password,
  required String name,
  required String location,
  required bool isTrustedCompany,
  String? email,
}) async {
  return await signUpWithPhone(
    phone: phone,
    password: password,
    name: name,
    location: location,
    isTrustedCompany: isTrustedCompany,
    email: email,
  );
}

/// Récupérer un utilisateur par son numéro de téléphone
Future<User?> getUserByPhone(String phone) async {
  return await _safeSupabaseOperation<User?>(() async {
    final response = await client
        .from('users')
        .select()
        .eq('phone', phone)
        .eq('is_active', true)
        .maybeSingle();

    if (response != null) {
      return User.fromJson(response);
    }
    return null;
  }, operationName: 'getUserByPhone');
}

/// Mettre à jour le profil utilisateur (téléphone + email optionnel)
Future<bool> updateUserProfile({
  required String accountNumber,
  String? phone,
  String? email,
  String? name,
  String? location,
  String? bankAccountNumber,
  String? bankName,
}) async {
  final result = await _safeSupabaseOperation<bool>(() async {
    final updateData = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (phone != null) updateData['phone'] = phone;
    if (email != null) updateData['email'] = email.isEmpty ? null : email;
    if (name != null) updateData['name'] = name;
    if (location != null) updateData['location'] = location;
    if (bankAccountNumber != null) updateData['bank_account_number'] = bankAccountNumber;
    if (bankName != null) updateData['bank_name'] = bankName;

    // Vérifier si le profil est maintenant complet
    final currentUser = await getUserByAccountNumber(accountNumber);
    if (currentUser != null) {
      final phoneComplete = phone != null || currentUser.phone.isNotEmpty;
      final nameComplete = name != null || currentUser.name.isNotEmpty;
      final locationComplete = location != null || currentUser.location.isNotEmpty;
      final bankComplete = (bankAccountNumber != null || currentUser.bankAccountNumber != null) &&
                          (bankName != null || currentUser.bankName != null);

      updateData['profile_completed'] = phoneComplete && nameComplete && locationComplete && bankComplete;
    }

    await client
        .from('users')
        .update(updateData)
        .eq('account_number', accountNumber);

    return true;
  }, operationName: 'updateUserProfile');

  return result ?? false;
}


  Future<bool> signOut() async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.auth.signOut();
      return true;
    }, operationName: 'déconnexion');
    
    return result ?? false;
  }

  Future<User?> getCurrentUser() async {
    return await _safeSupabaseOperation<User?>(() async {
      final authUser = client.auth.currentUser;
      if (authUser == null) return null;

      final response = await client
          .from('users')
          .select()
          .eq('id', authUser.id)
          .single();

      return User.fromJson(response);
    }, operationName: 'récupération utilisateur courant');
  }

  Future<bool> checkEmailExists(String email) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      final response = await client
          .from('users')
          .select('email')
          .eq('email', email)
          .maybeSingle();

      return response != null;
    }, operationName: 'vérification email');
    
    return result ?? false;
  }

  String _generateAccountNumber(bool isTrustedCompany) {
    final prefix = isTrustedCompany ? 'MER' : 'USR';
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
    final random = (1000 + (9999 - 1000) * (DateTime.now().microsecond / 1000000)).round();
    return '$prefix$timestamp$random';
  }

  // =====================================================
  // GESTION DES UTILISATEURS
  // =====================================================

  Future<User?> getUserByEmail(String email) async {
    return await _safeSupabaseOperation<User?>(() async {
      final response = await client
          .from('users')
          .select()
          .eq('email', email)
          .eq('is_active', true)
          .single();

      return User.fromJson(response);
    }, operationName: 'getUserByEmail');
  }

  Future<User?> getUserByAccountNumber(String accountNumber) async {
    return await _safeSupabaseOperation<User?>(() async {
      final response = await client
          .from('users')
          .select()
          .eq('account_number', accountNumber)
          .eq('is_active', true)
          .single();

      return User.fromJson(response);
    }, operationName: 'getUserByAccountNumber');
  }


  Future<bool> updateUserBalance(String accountNumber, double newBalance) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client
          .from('users')
          .update({'balance': newBalance})
          .eq('account_number', accountNumber);
      return true;
    }, operationName: 'updateUserBalance');

    return result ?? false;
  }

  // =====================================================
  // GESTION DES PERSONNES DE CONFIANCE
  // =====================================================

  Future<bool> addTrustedContact(TrustedContact contact) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('trusted_contacts').insert(contact.toJson());
      return true;
    }, operationName: 'addTrustedContact');

    return result ?? false;
  }

  Future<List<TrustedContact>> getTrustedContacts(String userAccount) async {
    final result = await _safeSupabaseOperation<List<TrustedContact>>(() async {
      final response = await client
          .from('trusted_contacts')
          .select()
          .eq('user_account', userAccount)
          .eq('is_verified', true)
          .order('contact_name');

      return (response as List)
          .map((data) => TrustedContact.fromJson(data))
          .toList();
    }, operationName: 'getTrustedContacts');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES DEMANDES DE CASH (DÉPÔTS/RETRAITS)
  // =====================================================

  Future<bool> addCashRequest(CashRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('cash_requests').insert(request.toJson());

      // Créer une transaction dans l'historique
      await _addTransactionToHistory(
        fromAccount: request.type == 'withdrawal' ? request.userAccount : (request.merchantAccount ?? 'SYSTEM'),
        toAccount: request.type == 'deposit' ? request.userAccount : (request.merchantAccount ?? 'SYSTEM'),
        amount: request.amount,
        transactionType: 'cash_${request.type}',
        description: '${request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} ${request.merchantName != null ? 'chez ${request.merchantName}' : ''}',
        status: 'pending',
        referenceId: request.id,
        referenceType: 'cash_request',
      );

      return true;
    }, operationName: 'addCashRequest');

    return result ?? false;
  }

  Future<bool> updateCashRequest(CashRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client
          .from('cash_requests')
          .update(request.toJson())
          .eq('id', request.id);

      return true;
    }, operationName: 'updateCashRequest');

    return result ?? false;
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
  try {
    if (kDebugMode) {
      print('🔄 Mise à jour statut: $requestId → $newStatus');
      if (merchantAccount != null) {
        print('🏪 Assignation merchant: $merchantAccount');
      }
    }
    
    final updateData = <String, dynamic>{
      'status': newStatus,
      'updated_at': DateTime.now().toIso8601String(),
    };
    
    // ⭐ AJOUT: Gestion merchant
    if (merchantAccount != null) {
      updateData['merchant_account'] = merchantAccount;
    }
    if (merchantName != null) {
      updateData['merchant_name'] = merchantName;
    }
    if (merchantLocation != null) {
      updateData['merchant_location'] = merchantLocation;
    }
    
    if (qrCode != null) {
      updateData['qr_code'] = qrCode;
      updateData['qr_generated_at'] = DateTime.now().toIso8601String();
      
      // Calculer expiration (15 minutes par défaut)
      final expirationTime = DateTime.now().add(Duration(minutes: 15));
      updateData['qr_expires_at'] = expirationTime.toIso8601String();
    }
    
    if (adjustedAmount != null) {
      updateData['adjusted_amount'] = adjustedAmount;
    }
    
    if (pickupDate != null) {
      updateData['pickup_date'] = pickupDate.toIso8601String();
    }
    
    if (merchantNotes != null && merchantNotes.isNotEmpty) {
      updateData['merchant_notes'] = merchantNotes;
    }
    
    if (newStatus == 'completed') {
      updateData['completed_at'] = DateTime.now().toIso8601String();
      updateData['can_be_cancelled'] = false;
    }
    
    if (newStatus == 'cancelled' && cancellationReason.isNotEmpty) {
      updateData['cancellation_reason'] = cancellationReason;
      updateData['can_be_cancelled'] = false;
    }
    
    final response = await client
        .from('cash_requests')
        .update(updateData)
        .eq('id', requestId);
    
    if (kDebugMode) {
      print('✅ Statut mis à jour avec succès');
    }
    
    return true;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur updateCashRequestStatus: $e');
    }
    return false;
  }
}

  Future<bool> completeCashTransaction(String requestId) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      // Utiliser la fonction PostgreSQL pour traiter la transaction
      final result = await client.rpc(
        'process_cash_request_qr_scan',
        params: {
          'qr_code_param': '', // Le QR sera trouvé via l'ID
          'merchant_account_param': '', // Sera déterminé automatiquement
        },
      );

      return result != null && result['success'] == true;
    }, operationName: 'completeCashTransaction');

    return result ?? false;
  }

  // ⭐ NOUVELLE MÉTHODE: Traitement du scan QR avec la fonction PostgreSQL
  Future<Map<String, dynamic>?> processCashRequestQRScan(
    String qrCode,
    String merchantAccount,
  ) async {
    return await _safeSupabaseOperation<Map<String, dynamic>?>(() async {
      final result = await client.rpc(
        'process_cash_request_qr_scan',
        params: {
          'qr_code_param': qrCode,
          'merchant_account_param': merchantAccount,
        },
      );

      return result as Map<String, dynamic>?;
    }, operationName: 'processCashRequestQRScan');
  }

  Future<List<CashRequest>> getCashRequests({
    String? userAccount,
    String? merchantAccount,
    String? status,
  }) async {
    final result = await _safeSupabaseOperation<List<CashRequest>>(() async {
      var query = client.from('cash_requests').select();

      if (userAccount != null) query = query.eq('user_account', userAccount);
      if (merchantAccount != null) query = query.eq('merchant_account', merchantAccount);
      if (status != null) query = query.eq('status', status);

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((data) => CashRequest.fromJson(data))
          .toList();
    }, operationName: 'getCashRequests');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES PAIEMENTS TIERS
  // =====================================================
/// Méthodes mises à jour pour addThirdPartyPaymentRequest et addBankTransferRequest
Future<bool> addThirdPartyPaymentRequest(ThirdPartyPaymentRequest request) async {
  final result = await _safeSupabaseOperation<bool>(() async {
    // Insérer la demande
    await client.from('third_party_payment_requests').insert(request.toJson());

    // Créer une transaction dans l'historique (en attente)
    await _addTransactionToHistory(
      fromAccount: request.userAccount,
      toAccount: request.beneficiaryAccount ?? 'EXTERNAL',
      amount: request.amount,
      transactionType: 'third_party_payment',
      description: 'Paiement à ${request.beneficiaryName}: ${request.description}',
      status: 'pending',
      referenceId: request.id,
      referenceType: 'third_party_payment',
    );

    // Auto-assigner immédiatement
    await Future.delayed(Duration(milliseconds: 500)); // Petit délai pour éviter les conflits
    await autoAssignThirdPartyPaymentRequest(request.id);

    return true;
  }, operationName: 'addThirdPartyPaymentRequest');

  return result ?? false;
}

  Future<List<ThirdPartyPaymentRequest>> getThirdPartyPaymentRequests({
    String? userAccount,
    String? merchantAccount,
    String? status,
  }) async {
    final result = await _safeSupabaseOperation<List<ThirdPartyPaymentRequest>>(() async {
      var query = client.from('third_party_payment_requests').select();

      if (userAccount != null) query = query.eq('user_account', userAccount);
      if (merchantAccount != null) query = query.eq('merchant_account', merchantAccount);
      if (status != null) query = query.eq('status', status);

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((data) => ThirdPartyPaymentRequest.fromJson(data))
          .toList();
    }, operationName: 'getThirdPartyPaymentRequests');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES VIREMENTS BANCAIRES
  // =====================================================


  Future<List<BankTransferRequest>> getBankTransferRequests({
    String? userAccount,
    String? merchantAccount,
    String? status,
  }) async {
    final result = await _safeSupabaseOperation<List<BankTransferRequest>>(() async {
      var query = client.from('bank_transfer_requests').select();

      if (userAccount != null) query = query.eq('user_account', userAccount);
      if (merchantAccount != null) query = query.eq('merchant_account', merchantAccount);
      if (status != null) query = query.eq('status', status);

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((data) => BankTransferRequest.fromJson(data))
          .toList();
    }, operationName: 'getBankTransferRequests');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES TRANSACTIONS
  // =====================================================

  Future<List<Transaction>> getTransactionsForUser(String accountNumber) async {
    final result = await _safeSupabaseOperation<List<Transaction>>(() async {
      final response = await client
          .from('transactions')
          .select()
          .or('from_account.eq.$accountNumber,to_account.eq.$accountNumber')
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => Transaction.fromJson(data))
          .toList();
    }, operationName: 'getTransactionsForUser');

    return result ?? [];
  }

  Future<bool> _addTransactionToHistory({
    required String fromAccount,
    required String toAccount,
    required double amount,
    required String transactionType,
    required String description,
    required String status,
    String? referenceId,
    String? referenceType,
  }) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      final transaction = Transaction(
        id: _uuid.v4(),
        fromAccount: fromAccount,
        toAccount: toAccount,
        amount: amount,
        transactionType: transactionType,
        description: description,
        status: status,
        referenceId: referenceId,
        referenceType: referenceType,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await client.from('transactions').insert(transaction.toJson());
      return true;
    }, operationName: '_addTransactionToHistory');

    return result ?? false;
  }

  Future<bool> _updateTransactionStatus(String referenceId, String referenceType, String status) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client
          .from('transactions')
          .update({'status': status, 'updated_at': DateTime.now().toIso8601String()})
          .eq('reference_id', referenceId)
          .eq('reference_type', referenceType);
      return true;
    }, operationName: '_updateTransactionStatus');

    return result ?? false;
  }

  // =====================================================
  // MAPPAGE DES STATUTS
  // =====================================================

  String _mapCashStatusToTransactionStatus(String cashStatus) {
    switch (cashStatus) {
      case 'pending':
        return 'pending';
      case 'matched':
        return 'pending';
      case 'qr_generated':
        return 'pending';
      case 'validated':
        return 'pending';
      case 'completed':
        return 'completed';
      case 'rejected':
      case 'cancelled':
        return 'cancelled';
      default:
        return 'pending';
    }
  }

  String _mapThirdPartyStatusToTransactionStatus(String thirdPartyStatus) {
    switch (thirdPartyStatus) {
      case 'pending':
      case 'assigned':
        return 'pending';
      case 'processing':
        return 'pending';
      case 'completed':
        return 'completed';
      case 'rejected':
      case 'cancelled':
        return 'cancelled';
      default:
        return 'pending';
    }
  }

  String _mapBankTransferStatusToTransactionStatus(String bankTransferStatus) {
    switch (bankTransferStatus) {
      case 'pending':
      case 'assigned':
        return 'pending';
      case 'processing':
        return 'pending';
      case 'completed':
        return 'completed';
      case 'rejected':
      case 'cancelled':
        return 'cancelled';
      default:
        return 'pending';
    }
  }

  // =====================================================
  // GESTION DES NOTIFICATIONS
  // =====================================================

  Future<bool> addNotification(AppNotification notification) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('notifications').insert(notification.toJson());
      return true;
    }, operationName: 'addNotification');

    return result ?? false;
  }

  Future<List<AppNotification>> getNotifications(String userAccount) async {
    final result = await _safeSupabaseOperation<List<AppNotification>>(() async {
      final response = await client
          .from('notifications')
          .select()
          .eq('user_account', userAccount)
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => AppNotification.fromJson(data))
          .toList();
    }, operationName: 'getNotifications');

    return result ?? [];
  }

  Future<bool> markNotificationAsRead(String notificationId) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);
      return true;
    }, operationName: 'markNotificationAsRead');

    return result ?? false;
  }

  // =====================================================
  // GESTION DU CODE ADMIN
  // =====================================================

  Future<String> getAdminCode(String merchantAccount) async {
    final result = await _safeSupabaseOperation<String>(() async {
      final response = await client
          .from('users')
          .select('admin_code')
          .eq('account_number', merchantAccount)
          .single();

      return response['admin_code'] ?? '1234';
    }, operationName: 'getAdminCode');

    return result ?? '1234';
  }

  Future<bool> updateAdminCode(String merchantAccount, String newCode) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      if (newCode.length == 4 && RegExp(r'^[0-9]+$').hasMatch(newCode)) {
        await client
            .from('users')
            .update({'admin_code': newCode})
            .eq('account_number', merchantAccount);
        return true;
      }
      return false;
    }, operationName: 'updateAdminCode');

    return result ?? false;
  }

  // =====================================================
  // STATISTIQUES ET UTILITAIRES
  // =====================================================

  Future<Map<String, dynamic>> getMerchantDashboardStats(String merchantAccount) async {
    final result = await _safeSupabaseOperation<Map<String, dynamic>>(() async {
      final response = await client.rpc(
        'get_merchant_dashboard_stats',
        params: {'merchant_account': merchantAccount},
      );

      return response as Map<String, dynamic>;
    }, operationName: 'getMerchantDashboardStats');

    return result ?? {
      'pending_requests': 0,
      'total_processed': 0,
      'total_amount_processed': 0.0,
      'balance': 0.0,
    };
  }

  // =====================================================
  // ÉCOUTE EN TEMPS RÉEL - MÉTHODES CORRIGÉES
  // =====================================================

  Stream<List<CashRequest>> watchCashRequests({
    String? userAccount,
    String? merchantAccount,
  }) {
    if (!isSupabaseAvailable) {
      print('⚠️ Supabase non disponible pour watchCashRequests');
      return Stream.value([]);
    }

    try {
      return client
          .from('cash_requests')
          .stream(primaryKey: ['id'])
          .map((data) {
        List<CashRequest> allRequests = data
            .map((item) => CashRequest.fromJson(item))
            .toList();
        
        if (userAccount != null) {
          allRequests = allRequests
              .where((request) => request.userAccount == userAccount)
              .toList();
        } else if (merchantAccount != null) {
          allRequests = allRequests
              .where((request) => request.merchantAccount == merchantAccount)
              .toList();
        }
        
        return allRequests;
      }).handleError((error) {
        print('❌ Erreur stream cash requests: $error');
        return <CashRequest>[];
      });
    } catch (e) {
      print('❌ Erreur création stream cash requests: $e');
      return Stream.value([]);
    }
  }

  Stream<List<Transaction>> watchTransactions(String accountNumber) {
    if (!isSupabaseAvailable) {
      print('⚠️ Supabase non disponible pour watchTransactions');
      return Stream.value([]);
    }

    try {
      return client
          .from('transactions')
          .stream(primaryKey: ['id'])
          .map((data) {
        return data
            .where((item) => 
                item['from_account'] == accountNumber || 
                item['to_account'] == accountNumber)
            .map((item) => Transaction.fromJson(item))
            .toList();
      }).handleError((error) {
        print('❌ Erreur stream transactions: $error');
        return <Transaction>[];
      });
    } catch (e) {
      print('❌ Erreur création stream transactions: $e');
      return Stream.value([]);
    }
  }

  Stream<User?> watchUser(String accountNumber) {
    if (!isSupabaseAvailable) {
      print('⚠️ Supabase non disponible pour watchUser');
      return Stream.value(null);
    }

    try {
      return client
          .from('users')
          .stream(primaryKey: ['id'])
          .map((data) {
        final userData = data
            .where((item) => item['account_number'] == accountNumber)
            .toList();
        
        return userData.isNotEmpty ? User.fromJson(userData.first) : null;
      }).handleError((error) {
        print('❌ Erreur stream user: $error');
        return null;
      });
    } catch (e) {
      print('❌ Erreur création stream user: $e');
      return Stream.value(null);
    }
  }

  // =====================================================
  // RECHERCHE DE MARCHANDS AMÉLIORÉE
  // =====================================================

  Future<List<User>> getMerchantsNearLocation(
    String location, {
    double radiusKm = 10.0,
    double? userLatitude,
    double? userLongitude,
  }) async {
    try {
      print('🔍 Recherche de marchands près de "$location" (rayon: ${radiusKm}km)');

      // Si nous avons les coordonnées GPS de l'utilisateur, utiliser la recherche géographique
      if (userLatitude != null && userLongitude != null) {
        return await _getMerchantsByGPSCoordinates(userLatitude, userLongitude, radiusKm);
      }

      // Sinon, utiliser la recherche par nom de ville/localisation
      return await _getMerchantsByLocationName(location, radiusKm);

    } catch (e) {
      print('❌ Erreur getMerchantsNearLocation: $e');
      return [];
    }
  }

  /// Recherche par coordonnées GPS (plus précise)
  Future<List<User>> _getMerchantsByGPSCoordinates(
    double userLat, 
    double userLon, 
    double radiusKm
  ) async {
    try {
      // Utiliser une fonction PostgreSQL pour calculer la distance
      final response = await client.rpc('get_merchants_by_distance', params: {
        'user_latitude': userLat,
        'user_longitude': userLon,
        'radius_km': radiusKm,
      });

      final merchants = <User>[];
      for (final row in response) {
        final user = User.fromJson(row);
        // Ajouter la distance calculée
        user.distanceFromUser = (row['distance_km'] as num?)?.toDouble();
        merchants.add(user);
      }

      print('✅ Trouvé ${merchants.length} marchands dans un rayon de ${radiusKm}km');
      return merchants;

    } catch (e) {
      print('❌ Erreur recherche GPS: $e');
      // Fallback vers la recherche par nom
      return [];
    }
  }

  /// Recherche par nom de localisation (fallback)
  Future<List<User>> _getMerchantsByLocationName(String location, double radiusKm) async {
    try {
      final response = await client
          .from('users')
          .select()
          .eq('is_trusted_company', true)
          .eq('is_active', true)
          .ilike('location', '%$location%')
          .order('balance', ascending: false);

      final merchants = response.map((row) => User.fromJson(row)).toList();
      
      print('✅ Trouvé ${merchants.length} marchands avec localisation similaire à "$location"');
      return merchants;

    } catch (e) {
      print('❌ Erreur recherche par nom: $e');
      return [];
    }
  }

  /// Récupère tous les marchands actifs (pour fallback national)
  Future<List<User>> getAllActiveMerchants() async {
    try {
      print('🔍 Récupération de tous les marchands actifs...');

      final response = await client
          .from('users')
          .select()
          .eq('is_trusted_company', true)
          .eq('is_active', true)
          .gte('balance', 1000) // Minimum 1000 FCFA de solde
          .order('balance', ascending: false)
          .limit(50); // Limiter à 50 pour éviter de surcharger

      final merchants = response.map((row) => User.fromJson(row)).toList();
      
      print('✅ Trouvé ${merchants.length} marchands actifs au niveau national');
      return merchants;

    } catch (e) {
      print('❌ Erreur getAllActiveMerchants: $e');
      return [];
    }
  }

  /// Récupère les statistiques d'un marchand pour l'évaluation
  Future<Map<String, dynamic>> getMerchantStats(String merchantAccount) async {
    try {
      final response = await client.rpc('get_merchant_performance_stats', params: {
        'merchant_account': merchantAccount,
      });

      if (response.isNotEmpty) {
        return response[0] as Map<String, dynamic>;
      }

      return {};
    } catch (e) {
      print('❌ Erreur getMerchantStats: $e');
      return {};
    }
  }

  // Méthode de compatibilité pour l'ancien nom
Future<bool> addTransferRequest(TransferRequest request) async {
  // Convertir l'ancien TransferRequest vers le nouveau BankTransferRequest
  final bankTransferRequest = BankTransferRequest(
    id: request.id,
    userAccount: request.userAccount,
    bankName: request.bankName,
    bankAccountNumber: request.bankAccountNumber,
    accountHolderName: request.userAccount, // Utiliser le nom de l'utilisateur
    amount: request.amount,
    fees: request.fees,
    totalAmount: request.amount + request.fees,
    status: request.status,
    bankReference: request.bankReference,
    merchantNotes: request.notes,
    createdAt: request.createdAt,
    updatedAt: request.updatedAt,
    completedAt: request.processedAt,
  );
  
  return await addBankTransferRequest(bankTransferRequest);
}

Future<List<CashRequest>?> getAllCashRequests() async {
  try {
    if (kDebugMode) {
      print('🔍 Récupération de toutes les demandes cash');
    }
    
    final response = await client
        .from('cash_requests')
        .select('''
          *,
          user:users!cash_requests_user_account_fkey(name, phone, location),
          merchant:users!cash_requests_merchant_account_fkey(name, phone, location)
        ''')
        .order('created_at', ascending: false);
    
    if (response == null) return null;
    
    final List<CashRequest> requests = [];
    
    for (final item in response) {
      try {
        final request = CashRequest.fromJson(item);
        requests.add(request);
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur parsing demande ${item['id']}: $e');
        }
      }
    }
    
    if (kDebugMode) {
      print('✅ ${requests.length} demandes récupérées (toutes)');
    }
    
    return requests;
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur getAllCashRequests: $e');
    }
    return null;
  }
}

Future<bool?> autoAssignThirdPartyPaymentRequest(String requestId) async {
  return await _safeSupabaseOperation<bool>(() async {
    // Récupérer la demande
    final requestResponse = await client
        .from('third_party_payment_requests')
        .select()
        .eq('id', requestId)
        .single();

    if (requestResponse == null) return false;

    final request = ThirdPartyPaymentRequest.fromJson(requestResponse);

    // Trouver le meilleur marchand disponible
    final merchant = await findBestMerchantForRequest(
      request.userAccount, // Utiliser la localisation du client
      request.amount,
      'third_party_payment',
    );

    if (merchant == null) {
      print('⚠️ Aucun marchand disponible pour la demande $requestId');
      return false;
    }

    // Assigner le marchand
    await client
        .from('third_party_payment_requests')
        .update({
          'merchant_account': merchant.accountNumber,
          'merchant_name': merchant.name,
          'status': 'assigned',
          'processing_deadline': DateTime.now().add(Duration(days: 3)).toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', requestId);

    // Créer une notification pour le marchand
    await addNotification(AppNotification(
      id: _uuid.v4(),
      userAccount: merchant.accountNumber,
      title: '💰 Nouvelle demande de paiement tiers',
      message: 'Demande de ${request.amount.toStringAsFixed(0)} FCFA pour ${request.beneficiaryName}',
      type: 'third_party_payment_assigned',
      priority: 'normal',
      relatedId: requestId,
      relatedType: 'third_party_payment',
      createdAt: DateTime.now(),
    ));

    print('✅ Demande de paiement tiers $requestId assignée au marchand ${merchant.name}');
    return true;
  }, operationName: 'autoAssignThirdPartyPaymentRequest');
}

Future<bool?> autoAssignBankTransferRequest(String requestId) async {
  return await _safeSupabaseOperation<bool>(() async {
    // Récupérer la demande
    final requestResponse = await client
        .from('bank_transfer_requests')
        .select()
        .eq('id', requestId)
        .single();

    if (requestResponse == null) return false;

    final request = BankTransferRequest.fromJson(requestResponse);

    // Trouver le meilleur marchand disponible
    final merchant = await findBestMerchantForRequest(
      request.userAccount, // Utiliser la localisation du client
      request.totalAmount,
      'bank_transfer',
    );

    if (merchant == null) {
      print('⚠️ Aucun marchand disponible pour la demande $requestId');
      return false;
    }

    // Assigner le marchand
    await client
        .from('bank_transfer_requests')
        .update({
          'merchant_account': merchant.accountNumber,
          'merchant_name': merchant.name,
          'status': 'assigned',
          'processing_deadline': DateTime.now().add(Duration(days: 3)).toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', requestId);

    // Créer une notification pour le marchand
    await addNotification(AppNotification(
      id: _uuid.v4(),
      userAccount: merchant.accountNumber,
      title: '🏦 Nouvelle demande de virement bancaire',
      message: 'Virement de ${request.totalAmount.toStringAsFixed(0)} FCFA vers ${request.bankName}',
      type: 'bank_transfer_assigned',
      priority: 'normal',
      relatedId: requestId,
      relatedType: 'bank_transfer',
      createdAt: DateTime.now(),
    ));

    print('✅ Demande de virement $requestId assignée au marchand ${merchant.name}');
    return true;
  }, operationName: 'autoAssignBankTransferRequest');
}

Future<bool?> debitUserBalanceForProcessing(
  String userAccount,
  double amount,
  String requestId,
  String requestType,
) async {
  return await _safeSupabaseOperation<bool>(() async {
    // Récupérer l'utilisateur et vérifier son solde
    final userResponse = await client
        .from('users')
        .select('balance')
        .eq('account_number', userAccount)
        .single();

    if (userResponse == null) return false;

    final currentBalance = (userResponse['balance'] as num).toDouble();
    
    // Vérifier si le solde est suffisant
    if (currentBalance < amount) {
      print('❌ Solde insuffisant pour débiter $amount FCFA (solde: $currentBalance FCFA)');
      return false;
    }

    // Débiter le compte
    await client
        .from('users')
        .update({
          'balance': currentBalance - amount,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('account_number', userAccount);

    // Créer une transaction de débit
    await _addTransactionToHistory(
      fromAccount: userAccount,
      toAccount: 'PROCESSING_$requestType',
      amount: amount,
      transactionType: requestType,
      description: 'Débit pour traitement $requestType (ID: $requestId)',
      status: 'completed',
      referenceId: requestId,
      referenceType: requestType,
    );

    print('✅ Solde débité: $amount FCFA de $userAccount');
    return true;
  }, operationName: 'debitUserBalanceForProcessing');
}

/// Re-créditer le solde client en cas d'annulation/rejet
Future<bool?> creditUserBalanceForCancellation(
  String userAccount,
  double amount,
  String requestId,
  String requestType,
  String reason,
) async {
  return await _safeSupabaseOperation<bool>(() async {
    // Récupérer le solde actuel
    final userResponse = await client
        .from('users')
        .select('balance')
        .eq('account_number', userAccount)
        .single();

    if (userResponse == null) return false;

    final currentBalance = (userResponse['balance'] as num).toDouble();

    // Re-créditer le compte
    await client
        .from('users')
        .update({
          'balance': currentBalance + amount,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('account_number', userAccount);

    // Créer une transaction de crédit
    await _addTransactionToHistory(
      fromAccount: 'REFUND_$requestType',
      toAccount: userAccount,
      amount: amount,
      transactionType: 'refund',
      description: 'Remboursement $requestType - $reason (ID: $requestId)',
      status: 'completed',
      referenceId: requestId,
      referenceType: requestType,
    );

    // Notifier le client
    await addNotification(AppNotification(
      id: _uuid.v4(),
      userAccount: userAccount,
      title: '💸 Remboursement effectué',
      message: 'Votre solde a été re-crédité de ${amount.toStringAsFixed(0)} FCFA suite à l\'annulation de votre demande.',
      type: 'refund',
      priority: 'high',
      relatedId: requestId,
      relatedType: requestType,
      createdAt: DateTime.now(),
    ));

    print('✅ Solde re-crédité: $amount FCFA à $userAccount ($reason)');
    return true;
  }, operationName: 'creditUserBalanceForCancellation');
}

/// Fonction améliorée pour trouver le meilleur marchand selon le type de demande
Future<User?> findBestMerchantForRequest(String userAccount, double amount, String requestType) async {
  return await _safeSupabaseOperation<User?>(() async {
    // Récupérer les informations de l'utilisateur
    final userResponse = await client
        .from('users')
        .select('location, latitude, longitude')
        .eq('account_number', userAccount)
        .single();

    if (userResponse == null) return null;

    final userLocation = userResponse['location'] as String;
    final userLat = (userResponse['latitude'] as num?)?.toDouble();
    final userLng = (userResponse['longitude'] as num?)?.toDouble();

    // 1. Priorité aux marchands de la même localisation avec solde suffisant
    var merchantQuery = client
        .from('users')
        .select()
        .eq('is_trusted_company', true)
        .eq('is_active', true)
        .eq('location', userLocation);

    // Pour les retraits et virements, vérifier le solde
    if (requestType == 'withdrawal' || requestType == 'bank_transfer') {
      merchantQuery = merchantQuery.gte('balance', amount);
    }

    var merchantsResponse = await merchantQuery
        .order('balance', ascending: false)
        .limit(1);

    if (merchantsResponse.isNotEmpty) {
      final merchantData = merchantsResponse[0];
      return User(
        id: merchantData['id'],
        email: merchantData['email'] ?? '',
        name: merchantData['name'],
        accountNumber: merchantData['account_number'],
        isTrustedCompany: true,
        balance: (merchantData['balance'] as num).toDouble(),
        location: merchantData['location'],
        latitude: (merchantData['latitude'] as num?)?.toDouble(),
        longitude: (merchantData['longitude'] as num?)?.toDouble(),
        phone: merchantData['phone'] ?? '',
        createdAt: DateTime.parse(merchantData['created_at']),
        updatedAt: DateTime.parse(merchantData['updated_at']),
      );
    }

    // 2. Si pas trouvé, élargir à tous les marchands disponibles
    merchantQuery = client
        .from('users')
        .select()
        .eq('is_trusted_company', true)
        .eq('is_active', true);

    if (requestType == 'withdrawal' || requestType == 'bank_transfer') {
      merchantQuery = merchantQuery.gte('balance', amount);
    }

    merchantsResponse = await merchantQuery
        .order('balance', ascending: false)
        .limit(1);

    if (merchantsResponse.isNotEmpty) {
      final merchantData = merchantsResponse[0];
      return User(
        id: merchantData['id'],
        email: merchantData['email'] ?? '',
        name: merchantData['name'],
        accountNumber: merchantData['account_number'],
        isTrustedCompany: true,
        balance: (merchantData['balance'] as num).toDouble(),
        location: merchantData['location'],
        latitude: (merchantData['latitude'] as num?)?.toDouble(),
        longitude: (merchantData['longitude'] as num?)?.toDouble(),
        phone: merchantData['phone'] ?? '',
        createdAt: DateTime.parse(merchantData['created_at']),
        updatedAt: DateTime.parse(merchantData['updated_at']),
      );
    }

    return null;
  }, operationName: 'findBestMerchantForRequest');
}


Future<bool> addBankTransferRequest(BankTransferRequest request) async {
  final result = await _safeSupabaseOperation<bool>(() async {
    // Insérer la demande
    await client.from('bank_transfer_requests').insert(request.toJson());

    // Créer une transaction dans l'historique (en attente)
    await _addTransactionToHistory(
      fromAccount: request.userAccount,
      toAccount: 'BANK_${request.bankName}',
      amount: request.totalAmount,
      transactionType: 'bank_transfer',
      description: 'Virement vers ${request.bankName} - ${request.bankAccountNumber}',
      status: 'pending',
      referenceId: request.id,
      referenceType: 'bank_transfer',
    );

    // Auto-assigner immédiatement
    await Future.delayed(Duration(milliseconds: 500)); // Petit délai pour éviter les conflits
    await autoAssignBankTransferRequest(request.id);

    return true;
  }, operationName: 'addBankTransferRequest');

  return result ?? false;
}







/// Traiter une demande de paiement tiers avec la fonction PostgreSQL
Future<Map<String, dynamic>?> processThirdPartyPaymentSimple(
  String requestId,
  String merchantAccount,
  String actionType, {
  String? rejectionReason,
}) async {
  return await _safeSupabaseOperation<Map<String, dynamic>?>(() async {
    print('🔄 Traitement paiement tiers: $requestId, action: $actionType');
    
    final result = await client.rpc(
      'process_third_party_payment_simple',
      params: {
        'request_id_param': requestId,
        'merchant_account_param': merchantAccount,
        'action_type': actionType,
      },
    );

    print('📊 Résultat traitement paiement tiers: $result');
    
    if (result != null && result['success'] == true) {
      // Créer une notification pour le client
      final clientAccount = result['client_name'] != null ? 
          await _getUserAccountByName(result['client_name']) : null;
      
      if (clientAccount != null) {
        await _createPaymentNotification(
          clientAccount,
          actionType,
          result,
          'third_party_payment',
          rejectionReason,
        );
      }
      
      return Map<String, dynamic>.from(result);
    }
    
    return result != null ? Map<String, dynamic>.from(result) : null;
  }, operationName: 'processThirdPartyPaymentSimple');
}

/// Traiter une demande de virement bancaire avec la fonction PostgreSQL
Future<Map<String, dynamic>?> processBankTransferSimple(
  String requestId,
  String merchantAccount,
  String actionType, {
  String? bankReference,
  String? bankReceiptUrl,
  String? rejectionReason,
}) async {
  return await _safeSupabaseOperation<Map<String, dynamic>?>(() async {
    print('🔄 Traitement virement bancaire: $requestId, action: $actionType');
    
    final result = await client.rpc(
      'process_bank_transfer_simple',
      params: {
        'request_id_param': requestId,
        'merchant_account_param': merchantAccount,
        'action_type': actionType,
        'bank_reference_param': bankReference,
        'bank_receipt_url_param': bankReceiptUrl,
      },
    );

    print('📊 Résultat traitement virement: $result');
    
    if (result != null && result['success'] == true) {
      // Créer une notification pour le client
      final clientAccount = result['client_name'] != null ? 
          await _getUserAccountByName(result['client_name']) : null;
      
      if (clientAccount != null) {
        await _createPaymentNotification(
          clientAccount,
          actionType,
          result,
          'bank_transfer',
          rejectionReason,
        );
      }
      
      return Map<String, dynamic>.from(result);
    }
    
    return result != null ? Map<String, dynamic>.from(result) : null;
  }, operationName: 'processBankTransferSimple');
}

/// Méthode helper pour récupérer le compte client par nom
Future<String?> _getUserAccountByName(String userName) async {
  try {
    final response = await client
        .from('users')
        .select('account_number')
        .eq('name', userName)
        .limit(1)
        .maybeSingle();
    
    return response?['account_number'];
  } catch (e) {
    print('⚠️ Erreur récupération compte par nom: $e');
    return null;
  }
}

/// Créer des notifications appropriées selon l'action
Future<void> _createPaymentNotification(
  String userAccount,
  String actionType,
  Map<String, dynamic> result,
  String paymentType,
  String? rejectionReason,
) async {
  try {
    String title;
    String message;
    String notificationType;
    String priority = 'normal';
    
    final amount = result['amount']?.toString() ?? '0';
    final merchantName = result['merchant_name']?.toString() ?? 'Marchand';
    
    switch (actionType) {
      case 'processing':
        if (paymentType == 'third_party_payment') {
          title = '🔄 Paiement en cours de traitement';
          message = 'Votre paiement de ${amount} FCFA est en cours de traitement par $merchantName. Votre solde a été débité.';
          notificationType = 'third_party_payment_processing';
        } else {
          title = '🔄 Virement en cours de traitement';
          message = 'Votre virement de ${result['total_amount']?.toString() ?? amount} FCFA est en cours de traitement par $merchantName. Votre solde a été débité.';
          notificationType = 'bank_transfer_processing';
        }
        break;
        
      case 'completed':
        if (paymentType == 'third_party_payment') {
          title = '✅ Paiement terminé avec succès';
          message = 'Votre paiement de ${amount} FCFA pour ${result['beneficiary_name'] ?? 'le bénéficiaire'} a été effectué avec succès.';
          notificationType = 'third_party_payment_completed';
        } else {
          title = '✅ Virement terminé avec succès';
          message = 'Votre virement de ${result['total_amount']?.toString() ?? amount} FCFA vers ${result['bank_name'] ?? 'votre banque'} a été effectué avec succès.';
          notificationType = 'bank_transfer_completed';
          if (result['bank_reference'] != null) {
            message += ' Référence bancaire: ${result['bank_reference']}.';
          }
        }
        break;
        
      case 'rejected':
        title = '❌ Demande rejetée';
        message = paymentType == 'third_party_payment' 
            ? 'Votre demande de paiement de ${amount} FCFA a été rejetée.'
            : 'Votre demande de virement de ${result['total_amount']?.toString() ?? amount} FCFA a été rejetée.';
        
        if (rejectionReason != null && rejectionReason.isNotEmpty) {
          message += ' Motif: $rejectionReason.';
        }
        
        if (result['auto_rejected'] == true) {
          message += ' Votre solde était insuffisant au moment du traitement.';
        } else {
          message += ' Votre solde a été re-crédité si il avait été débité.';
        }
        
        notificationType = paymentType == 'third_party_payment' 
            ? 'third_party_payment_rejected' 
            : 'bank_transfer_rejected';
        priority = 'high';
        break;
        
      case 'cancelled':
        title = '🔙 Demande annulée';
        message = paymentType == 'third_party_payment' 
            ? 'Votre demande de paiement de ${amount} FCFA a été annulée par le marchand.'
            : 'Votre demande de virement de ${result['total_amount']?.toString() ?? amount} FCFA a été annulée par le marchand.';
        
        if (rejectionReason != null && rejectionReason.isNotEmpty) {
          message += ' Motif: $rejectionReason.';
        }
        
        message += ' Votre solde a été re-crédité.';
        
        notificationType = paymentType == 'third_party_payment' 
            ? 'third_party_payment_cancelled' 
            : 'bank_transfer_cancelled';
        priority = 'normal';
        break;
        
      default:
        return; // Pas de notification pour les autres actions
    }
    
    await addNotification(AppNotification(
      id: _uuid.v4(),
      userAccount: userAccount,
      title: title,
      message: message,
      type: notificationType,
      priority: priority,
      relatedId: result['transaction_id']?.toString(),
      relatedType: paymentType,
      createdAt: DateTime.now(),
    ));
    
    print('✅ Notification $actionType créée pour $userAccount');
  } catch (e) {
    print('⚠️ Erreur création notification: $e');
  }
}

// =====================================================
// MÉTHODES SIMPLIFIÉES POUR LES PROVIDERS
// =====================================================

/// Méthode simplifiée pour commencer le traitement d'un paiement tiers
Future<bool> startThirdPartyPaymentProcessing(String requestId, String merchantAccount) async {
  final result = await processThirdPartyPaymentSimple(requestId, merchantAccount, 'processing');
  return result?['success'] == true;
}

/// Méthode simplifiée pour terminer un paiement tiers
Future<bool> completeThirdPartyPayment(String requestId, String merchantAccount) async {
  final result = await processThirdPartyPaymentSimple(requestId, merchantAccount, 'completed');
  return result?['success'] == true;
}

/// Méthode simplifiée pour rejeter un paiement tiers
Future<bool> rejectThirdPartyPayment(
  String requestId, 
  String merchantAccount, 
  String rejectionReason,
) async {
  final result = await processThirdPartyPaymentSimple(
    requestId, 
    merchantAccount, 
    'rejected',
    rejectionReason: rejectionReason,
  );
  return result?['success'] == true;
}

/// Méthode simplifiée pour annuler un paiement tiers
Future<bool> cancelThirdPartyPayment(
  String requestId, 
  String merchantAccount, 
  String cancellationReason,
) async {
  final result = await processThirdPartyPaymentSimple(
    requestId, 
    merchantAccount, 
    'cancelled',
    rejectionReason: cancellationReason,
  );
  return result?['success'] == true;
}

/// Méthode simplifiée pour commencer le traitement d'un virement bancaire
Future<bool> startBankTransferProcessing(String requestId, String merchantAccount) async {
  final result = await processBankTransferSimple(requestId, merchantAccount, 'processing');
  return result?['success'] == true;
}

/// Méthode simplifiée pour terminer un virement bancaire
Future<bool> completeBankTransfer(
  String requestId, 
  String merchantAccount, {
  String? bankReference,
  String? bankReceiptUrl,
}) async {
  final result = await processBankTransferSimple(
    requestId, 
    merchantAccount, 
    'completed',
    bankReference: bankReference,
    bankReceiptUrl: bankReceiptUrl,
  );
  return result?['success'] == true;
}

/// Méthode simplifiée pour rejeter un virement bancaire
Future<bool> rejectBankTransfer(
  String requestId, 
  String merchantAccount, 
  String rejectionReason,
) async {
  final result = await processBankTransferSimple(
    requestId, 
    merchantAccount, 
    'rejected',
    rejectionReason: rejectionReason,
  );
  return result?['success'] == true;
}

/// Méthode simplifiée pour annuler un virement bancaire
Future<bool> cancelBankTransfer(
  String requestId, 
  String merchantAccount, 
  String cancellationReason,
) async {
  final result = await processBankTransferSimple(
    requestId, 
    merchantAccount, 
    'cancelled',
    rejectionReason: cancellationReason,
  );
  return result?['success'] == true;
}



// =====================================================

/// Nouvelle méthode updateThirdPartyPaymentStatus qui utilise les fonctions PostgreSQL




Future<bool> updateThirdPartyPaymentStatus(
  String requestId,
  String status, {
  String? rejectionReason,
  String? merchantNotes,
}) async {
  try {
    // Récupérer la demande pour obtenir le merchant account
    final request = await client
        .from('third_party_payment_requests')
        .select('merchant_account')
        .eq('id', requestId)
        .single();
    
    if (request == null || request['merchant_account'] == null) {
      print('❌ Demande ou merchant non trouvé pour: $requestId');
      return false;
    }
    
    final merchantAccount = request['merchant_account'] as String;
    
    switch (status) {
      case 'processing':
        return await startThirdPartyPaymentProcessing(requestId, merchantAccount);
      case 'completed':
        return await completeThirdPartyPayment(requestId, merchantAccount);
      case 'rejected':
        return await rejectThirdPartyPayment(requestId, merchantAccount, rejectionReason ?? 'Demande rejetée');
      case 'cancelled':
        return await cancelThirdPartyPayment(requestId, merchantAccount, rejectionReason ?? 'Demande annulée');
      default:
        print('⚠️ Statut non géré pour paiement tiers: $status');
        return false;
    }
  } catch (e) {
    print('❌ Erreur updateThirdPartyPaymentStatus: $e');
    return false;
  }
}

/// Nouvelle méthode updateBankTransferStatus qui utilise les fonctions PostgreSQL

Future<bool> updateBankTransferStatus(
  String requestId,
  String status, {
  String? bankReference,
  String? bankReceiptUrl,
  String? rejectionReason,
  String? merchantNotes,
}) async {
  try {
    // Récupérer la demande pour obtenir le merchant account
    final request = await client
        .from('bank_transfer_requests')
        .select('merchant_account')
        .eq('id', requestId)
        .single();
    
    if (request == null || request['merchant_account'] == null) {
      print('❌ Demande ou merchant non trouvé pour: $requestId');
      return false;
    }
    
    final merchantAccount = request['merchant_account'] as String;
    
    switch (status) {
      case 'processing':
        return await startBankTransferProcessing(requestId, merchantAccount);
      case 'completed':
        return await completeBankTransfer(
          requestId, 
          merchantAccount,
          bankReference: bankReference,
          bankReceiptUrl: bankReceiptUrl,
        );
      case 'rejected':
        return await rejectBankTransfer(requestId, merchantAccount, rejectionReason ?? 'Demande rejetée');
      case 'cancelled':
        return await cancelBankTransfer(requestId, merchantAccount, rejectionReason ?? 'Demande annulée');
      default:
        print('⚠️ Statut non géré pour virement bancaire: $status');
        return false;
    }
  } catch (e) {
    print('❌ Erreur updateBankTransferStatus: $e');
    return false;
  }
}
}