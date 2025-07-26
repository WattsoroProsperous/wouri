import 'package:cash_management_app/models/data_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

import '../config/supabase_config.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  SupabaseClient? _client;
  SupabaseClient get client {
    if (_client == null) {
      try {
        _client = SupabaseConfig.client;
      } catch (e) {
        print('⚠️ Erreur accès client Supabase: $e');
        throw Exception('Supabase non initialisé. Veuillez initialiser Supabase avant d\'utiliser DatabaseService.');
      }
    }
    return _client!;
  }

  final Uuid _uuid = const Uuid();

  // Méthode pour vérifier si Supabase est disponible
  bool get isSupabaseAvailable {
    try {
      _client ??= SupabaseConfig.client;
      return _client != null;
    } catch (e) {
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
      return null;
    }
  }

  // =====================================================
  // AUTHENTIFICATION
  // =====================================================

  Future<User?> signInWithEmailAndPassword(String email, String password) async {
    return await _safeSupabaseOperation<User?>(() async {
      final response = await client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user != null) {
        return await getUserByEmail(email);
      }
      return null;
    }, operationName: 'connexion');
  }

  Future<User?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required String location,
    required bool isTrustedCompany,
    String? phone,
    double? latitude,
    double? longitude,
  }) async {
    return await _safeSupabaseOperation<User?>(() async {
      final response = await client.auth.signUp(
        email: email,
        password: password,
      );

      if (response.user != null) {
        final accountNumber = _generateAccountNumber(isTrustedCompany);
        
        final newUser = User(
          id: response.user!.id,
          email: email,
          name: name,
          accountNumber: accountNumber,
          isTrustedCompany: isTrustedCompany,
          balance: isTrustedCompany ? 50000.0 : 1000.0,
          location: location,
          latitude: latitude,
          longitude: longitude,
          phone: phone,
          adminCode: isTrustedCompany ? '1234' : null,
          isActive: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        await client.from('users').insert(newUser.toJson());

        // Créer une notification de bienvenue
        await addNotification(AppNotification(
          id: _uuid.v4(),
          userAccount: accountNumber,
          title: isTrustedCompany ? 'Bienvenue marchand !' : 'Bienvenue !',
          message: isTrustedCompany 
              ? 'Votre compte marchand a été créé avec succès. Vous pouvez maintenant accepter des demandes de cash.'
              : 'Votre compte a été créé avec succès. Vous pouvez maintenant effectuer des retraits et dépôts.',
          type: 'welcome',
          priority: 'normal',
          createdAt: DateTime.now(),
        ));

        return newUser;
      }
      return null;
    }, operationName: 'inscription');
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

  
  Future<User?> findBestMerchantForWithdrawal(String userLocation, double amount) async {
    return await _safeSupabaseOperation<User?>(() async {
      final response = await client.rpc(
        'find_best_merchant_for_withdrawal',    
        params: {
          'user_location_param': userLocation,
          'amount_param': amount,
        },
      );

      if (response.isNotEmpty) {
        final data = response[0];
        return User(
          id: _uuid.v4(),
          email: '',
          name: data['name'],
          accountNumber: data['account_number'],
          isTrustedCompany: true,
          balance: (data['balance'] as num).toDouble(),
          location: data['location'],
          latitude: (data['latitude'] as num?)?.toDouble(),
          longitude: (data['longitude'] as num?)?.toDouble(),
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
      return null;
    }, operationName: 'findBestMerchantForWithdrawal');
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
  // GESTION DES DEMANDES DE CASH
  // =====================================================

  Future<bool> addCashRequest(CashRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('cash_requests').insert(request.toJson());

      // Créer une transaction dans l'historique
      await _addTransactionToHistory(
        fromAccount: request.type == 'withdrawal' ? request.userAccount : (request.merchantId ?? 'SYSTEM'),
        toAccount: request.type == 'deposit' ? request.userAccount : (request.merchantId ?? 'SYSTEM'),
        amount: request.amount,
        type: request.type,
        description: '${request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} chez ${request.merchantName ?? 'Merchant'}',
        status: 'pending',
        referenceId: request.id,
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

      // Mettre à jour la transaction correspondante
      await _updateTransactionForCashRequest(request);
      return true;
    }, operationName: 'updateCashRequest');

    return result ?? false;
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
    final result = await _safeSupabaseOperation<bool>(() async {
      final updateData = <String, dynamic>{
        'status': status,
      };

      if (qrCode != null) updateData['qr_code'] = qrCode;
      if (trustedPersonName != null) updateData['trusted_person_name'] = trustedPersonName;
      if (trustedPersonPhone != null) updateData['trusted_person_phone'] = trustedPersonPhone;
      if (adjustedAmount != null) updateData['adjusted_amount'] = adjustedAmount;
      if (pickupDate != null) updateData['pickup_date'] = pickupDate.toIso8601String();
      if (merchantNotes != null) updateData['merchant_notes'] = merchantNotes;

      await client
          .from('cash_requests')
          .update(updateData)
          .eq('id', requestId);

      // Mettre à jour le statut de la transaction
      await _updateTransactionStatus(requestId, _mapCashStatusToTransactionStatus(status));
      return true;
    }, operationName: 'updateCashRequestStatus');

    return result ?? false;
  }

  Future<bool> completeCashTransaction(String requestId) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      // Utiliser la fonction PostgreSQL pour traiter la transaction
      final result = await client.rpc(
        'process_cash_transaction',
        params: {'request_id_param': requestId},
      );

      return result == true;
    }, operationName: 'completeCashTransaction');

    return result ?? false;
  }

  Future<List<CashRequest>> getCashRequests({
    String? userAccount,
    String? merchantId,
    String? status,
  }) async {
    final result = await _safeSupabaseOperation<List<CashRequest>>(() async {
      var query = client.from('cash_requests').select();

      if (userAccount != null) query = query.eq('user_account', userAccount);
      if (merchantId != null) query = query.eq('merchant_id', merchantId);
      if (status != null) query = query.eq('status', status);

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((data) => CashRequest.fromJson(data))
          .toList();
    }, operationName: 'getCashRequests');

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
    required String type,
    required String description,
    required String status,
    String? referenceId,
  }) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      final transaction = Transaction(
        id: _uuid.v4(),
        fromAccount: fromAccount,
        toAccount: toAccount,
        amount: amount,
        type: type,
        description: description,
        status: status,
        referenceId: referenceId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await client.from('transactions').insert(transaction.toJson());
      return true;
    }, operationName: '_addTransactionToHistory');

    return result ?? false;
  }

  Future<bool> _updateTransactionStatus(String referenceId, String status) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client
          .from('transactions')
          .update({'status': status})
          .eq('reference_id', referenceId);
      return true;
    }, operationName: '_updateTransactionStatus');

    return result ?? false;
  }

  Future<bool> _updateTransactionForCashRequest(CashRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      final finalAmount = request.finalAmount;
      String description = request.adjustedAmount != null
          ? '${request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} chez ${request.merchantName} (ajusté à ${finalAmount.toStringAsFixed(0)} FCFA)'
          : '${request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} chez ${request.merchantName}';

      await client
          .from('transactions')
          .update({
            'amount': finalAmount,
            'description': description,
            'status': _mapCashStatusToTransactionStatus(request.status),
          })
          .eq('reference_id', request.id);

      return true;
    }, operationName: '_updateTransactionForCashRequest');

    return result ?? false;
  }

  String _mapCashStatusToTransactionStatus(String cashStatus) {
    switch (cashStatus) {
      case 'pending':
        return 'en attente';
      case 'matched':
        return 'assigné';
      case 'qr_generated':
      case 'validated':
        return 'prêt';
      case 'completed':
        return 'terminé';
      case 'rejected':
        return 'rejeté';
      default:
        return 'en cours';
    }
  }

  // =====================================================
  // GESTION DES DEMANDES DE PAIEMENT
  // =====================================================

  Future<bool> addPaymentRequest(PaymentRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('payment_requests').insert(request.toJson());
      return true;
    }, operationName: 'addPaymentRequest');

    return result ?? false;
  }

  Future<bool> approvePaymentRequest(String requestId) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      // Récupérer la demande
      final response = await client
          .from('payment_requests')
          .select()
          .eq('id', requestId)
          .single();

      final request = PaymentRequest.fromJson(response);

      // Mettre à jour les soldes
      final fromUser = await getUserByAccountNumber(request.fromAccount);
      final toUser = await getUserByAccountNumber(request.toAccount);

      if (fromUser != null && toUser != null) {
        await updateUserBalance(fromUser.accountNumber, fromUser.balance - request.amount);
        await updateUserBalance(toUser.accountNumber, toUser.balance + request.amount);

        // Marquer comme approuvée
        await client
            .from('payment_requests')
            .update({
              'status': 'approved',
              'processed_at': DateTime.now().toIso8601String(),
            })
            .eq('id', requestId);

        // Ajouter à l'historique
        await _addTransactionToHistory(
          fromAccount: request.fromAccount,
          toAccount: request.toAccount,
          amount: request.amount,
          type: 'payment',
          description: request.description,
          status: 'completed',
        );

        return true;
      }
      return false;
    }, operationName: 'approvePaymentRequest');

    return result ?? false;
  }

  Future<List<PaymentRequest>> getPaymentRequests({
    String? fromAccount,
    String? toAccount,
    String? merchantId,
  }) async {
    final result = await _safeSupabaseOperation<List<PaymentRequest>>(() async {
      var query = client.from('payment_requests').select();

      if (fromAccount != null) query = query.eq('from_account', fromAccount);
      if (toAccount != null) query = query.eq('to_account', toAccount);
      if (merchantId != null) query = query.eq('merchant_id', merchantId);

      final response = await query.order('created_at', ascending: false);

      return (response as List)
          .map((data) => PaymentRequest.fromJson(data))
          .toList();
    }, operationName: 'getPaymentRequests');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES DEMANDES DE VIREMENT
  // =====================================================

  Future<bool> addTransferRequest(TransferRequest request) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('transfer_requests').insert(request.toJson());
      return true;
    }, operationName: 'addTransferRequest');

    return result ?? false;
  }

  Future<List<TransferRequest>> getTransferRequests(String userAccount) async {
    final result = await _safeSupabaseOperation<List<TransferRequest>>(() async {
      final response = await client
          .from('transfer_requests')
          .select()
          .eq('user_account', userAccount)
          .order('created_at', ascending: false);

      return (response as List)
          .map((data) => TransferRequest.fromJson(data))
          .toList();
    }, operationName: 'getTransferRequests');

    return result ?? [];
  }

  // =====================================================
  // GESTION DES CONTACTS
  // =====================================================

  Future<bool> addContact(Contact contact) async {
    final result = await _safeSupabaseOperation<bool>(() async {
      await client.from('contacts').insert(contact.toJson());
      return true;
    }, operationName: 'addContact');

    return result ?? false;
  }

  Future<List<Contact>> getContacts(String userAccount) async {
    final result = await _safeSupabaseOperation<List<Contact>>(() async {
      final response = await client
          .from('contacts')
          .select()
          .eq('user_account', userAccount)
          .order('contact_name');

      return (response as List)
          .map((data) => Contact.fromJson(data))
          .toList();
    }, operationName: 'getContacts');

    return result ?? [];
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
    String? merchantId,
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
        } else if (merchantId != null) {
          allRequests = allRequests
              .where((request) => request.merchantId == merchantId)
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


}