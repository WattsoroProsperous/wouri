

// Modèle User mis à jour pour Supabase
class User {
  final String id;
  final String email;
  final String name;
  final String accountNumber;
  final bool isTrustedCompany;
  final double balance;
  final String location;
  final double? latitude;
  final double? longitude;
  final String? adminCode;
  final String? phone;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  double? distanceFromUser; // Distance en km depuis l'utilisateur
  double? tempScore; // Score temporaire pour la sélection
  Map<String, dynamic>? performanceStats;
  DateTime? lastLoginAt;
  bool? emailVerified; 
  int? failedLoginAttempts;
  DateTime? lockedUntil;
  String? selectionMethod;

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.accountNumber,
    required this.isTrustedCompany,
    required this.balance,
    required this.location,
    this.latitude,
    this.longitude,
    this.adminCode,
    this.phone,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
     this.distanceFromUser,
    this.tempScore,
    this.performanceStats, 
    this.emailVerified, 
    this.lastLoginAt, 
    this.failedLoginAttempts, 
    this.lockedUntil,
    this.selectionMethod,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      email: json['email'] as String,
      name: json['name'] as String,
      accountNumber: json['account_number'] as String,
      isTrustedCompany: json['is_trusted_company'] as bool? ?? false,
      balance: (json['balance'] as num?)?.toDouble() ?? 0.0,
      location: json['location'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      phone: json['phone'] as String?,
      adminCode: json['admin_code'] as String?,
      emailVerified: json['email_verified'] as bool? ?? false,
      isActive: json['is_active'] as bool? ?? true,
      lastLoginAt: json['last_login_at'] != null 
          ? DateTime.parse(json['last_login_at']) 
          : null,
      failedLoginAttempts: json['failed_login_attempts'] as int? ?? 0,
      lockedUntil: json['locked_until'] != null 
          ? DateTime.parse(json['locked_until']) 
          : null,
      createdAt: json['created_at'] != null 
          ? DateTime.parse(json['created_at']) 
          : DateTime.now(),
      updatedAt: json['updated_at'] != null 
          ? DateTime.parse(json['updated_at']) 
          : DateTime.now(),
      
      // Nouveaux champs
      distanceFromUser: (json['distance_km'] as num?)?.toDouble(),
      tempScore: (json['temp_score'] as num?)?.toDouble(),
      performanceStats: json['performance_stats'] as Map<String, dynamic>?,
    );
  }

  // Méthode pour convertir en JSON avec les nouveaux champs
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'id': id,
      'email': email,
      'name': name,
      'account_number': accountNumber,
      'is_trusted_company': isTrustedCompany,
      'balance': balance,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'phone': phone,
      'admin_code': adminCode,
      'email_verified': emailVerified,
      'is_active': isActive,
      'last_login_at': lastLoginAt?.toIso8601String(),
      'failed_login_attempts': failedLoginAttempts,
      'locked_until': lockedUntil?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };

    // Ajouter les champs temporaires s'ils existent
    if (distanceFromUser != null) {
      data['distance_km'] = distanceFromUser;
    }
    if (tempScore != null) {
      data['temp_score'] = tempScore;
    }
    if (performanceStats != null) {
      data['performance_stats'] = performanceStats;
    }

    return data;
  }

  // Méthode utilitaire pour vérifier si le marchand est proche
  bool get isNearby => distanceFromUser != null && distanceFromUser! <= 5.0;

  // Méthode utilitaire pour obtenir une description de la distance
  String get distanceDescription {
    if (distanceFromUser == null) return 'Distance inconnue';
    
    if (distanceFromUser! < 1) {
      return '${(distanceFromUser! * 1000).round()}m';
    } else {
      return '${distanceFromUser!.toStringAsFixed(1)}km';
    }
  }

  // Méthode pour vérifier la capacité du marchand pour un montant
  bool canHandleAmount(double amount) {
    if (!isTrustedCompany || !isActive) return false;
    
    // Le marchand doit avoir au moins 20% du montant en réserve
    final minimumBalance = amount * 0.2;
    return balance >= minimumBalance;
  }

  // Méthode pour obtenir un score de fiabilité basé sur les stats
  double get reliabilityScore {
    if (performanceStats == null) return 3.0; // Score neutre par défaut
    
    final successRate = performanceStats!['response_rate'] as double? ?? 100.0;
    final totalProcessed = performanceStats!['total_requests_handled'] as int? ?? 0;
    
    // Calculer un score basé sur le taux de succès et l'expérience
    double score = 3.0; // Base
    
    // Bonus/malus basé sur le taux de succès
    score += (successRate - 80) / 20; // +1 pour 100%, -1 pour 60%
    
    // Bonus pour l'expérience (nombre de transactions)
    if (totalProcessed > 100) score += 0.5;
    if (totalProcessed > 500) score += 0.5;
    
    return (score.clamp(1.0, 5.0) * 10).round() / 10; // Arrondir à 1 décimale
  }

  // Méthode pour créer une copie avec des champs modifiés
  User copyWith({
    String? id,
    String? email,
    String? name,
    String? accountNumber,
    bool? isTrustedCompany,
    double? balance,
    String? location,
    double? latitude,
    double? longitude,
    String? phone,
    String? adminCode,
    bool? emailVerified,
    bool? isActive,
    DateTime? lastLoginAt,
    int? failedLoginAttempts,
    DateTime? lockedUntil,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? distanceFromUser,
    double? tempScore,
    Map<String, dynamic>? performanceStats,
    String? selectionMethod,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      accountNumber: accountNumber ?? this.accountNumber,
      isTrustedCompany: isTrustedCompany ?? this.isTrustedCompany,
      balance: balance ?? this.balance,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      phone: phone ?? this.phone,
      adminCode: adminCode ?? this.adminCode,
      emailVerified: emailVerified ?? this.emailVerified,
      isActive: isActive ?? this.isActive,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      distanceFromUser: distanceFromUser ?? this.distanceFromUser,
      tempScore: tempScore ?? this.tempScore,
      performanceStats: performanceStats ?? this.performanceStats,
      selectionMethod: selectionMethod ?? this.selectionMethod,
    );
  }
}

// Modèle Transaction mis à jour
class Transaction {
  final String id;
  final String fromAccount;
  final String toAccount;
  final double amount;
  final String type;
  final String description;
  final String status;
  final String? referenceId;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaction({
    required this.id,
    required this.fromAccount,
    required this.toAccount,
    required this.amount,
    required this.type,
    required this.description,
    required this.status,
    this.referenceId,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      fromAccount: json['from_account'] as String,
      toAccount: json['to_account'] as String,
      amount: (json['amount'] as num).toDouble(),
      type: json['transaction_type'] as String,
      description: json['description'] as String? ?? '',
      status: json['status'] as String,
      referenceId: json['reference_id'] as String?,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_account': fromAccount,
      'to_account': toAccount,
      'amount': amount,
      'transaction_type': type,
      'description': description,
      'status': status,
      'reference_id': referenceId,
      'metadata': metadata,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

// Modèle CashRequest mis à jour
class CashRequest {
  final String id;
  final String userAccount;
  final String type;
  final double amount;
  final double? adjustedAmount;
  final String? merchantId;
  final String? merchantName;
  final String? merchantLocation;
  final double? merchantLatitude;
  final double? merchantLongitude;
  final String status;
  final bool canExceedBalance;
  final String? trustedPersonName;
  final String? trustedPersonPhone;
  final String? qrCode;
  final DateTime? pickupDate;
  final String? merchantNotes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  CashRequest({
    required this.id,
    required this.userAccount,
    required this.type,
    required this.amount,
    this.adjustedAmount,
    this.merchantId,
    this.merchantName,
    this.merchantLocation,
    this.merchantLatitude,
    this.merchantLongitude,
    required this.status,
    required this.canExceedBalance,
    this.trustedPersonName,
    this.trustedPersonPhone,
    this.qrCode,
    this.pickupDate,
    this.merchantNotes,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt, required Map<String, Object?> metadata,
  });

  double get finalAmount => adjustedAmount ?? amount;

  factory CashRequest.fromJson(Map<String, dynamic> json) {
    return CashRequest(
      id: json['id'] as String,
      userAccount: json['user_account'] as String,
      type: json['request_type'] as String,
      amount: (json['amount'] as num).toDouble(),
      adjustedAmount: (json['adjusted_amount'] as num?)?.toDouble(),
      merchantId: json['merchant_id'] as String?,
      merchantName: json['merchant_name'] as String?,
      merchantLocation: json['merchant_location'] as String?,
      merchantLatitude: (json['merchant_latitude'] as num?)?.toDouble(),
      merchantLongitude: (json['merchant_longitude'] as num?)?.toDouble(),
      status: json['status'] as String,
      canExceedBalance: json['can_exceed_balance'] as bool? ?? false,
      trustedPersonName: json['trusted_person_name'] as String?,
      trustedPersonPhone: json['trusted_person_phone'] as String?,
      qrCode: json['qr_code'] as String?,
      pickupDate: json['pickup_date'] != null ? DateTime.parse(json['pickup_date'] as String) : null,
      merchantNotes: json['merchant_notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at'] as String) : null, metadata: {},
    );
  }

  get metadata => null;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'request_type': type,
      'amount': amount,
      'adjusted_amount': adjustedAmount,
      'merchant_id': merchantId,
      'merchant_name': merchantName,
      'merchant_location': merchantLocation,
      'merchant_latitude': merchantLatitude,
      'merchant_longitude': merchantLongitude,
      'status': status,
      'can_exceed_balance': canExceedBalance,
      'trusted_person_name': trustedPersonName,
      'trusted_person_phone': trustedPersonPhone,
      'qr_code': qrCode,
      'pickup_date': pickupDate?.toIso8601String(),
      'merchant_notes': merchantNotes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  CashRequest copyWith({
    String? id,
    String? userAccount,
    String? type,
    double? amount,
    double? adjustedAmount,
    String? merchantId,
    String? merchantName,
    String? merchantLocation,
    double? merchantLatitude,
    double? merchantLongitude,
    String? status,
    bool? canExceedBalance,
    String? trustedPersonName,
    String? trustedPersonPhone,
    String? qrCode,
    DateTime? pickupDate,
    String? merchantNotes,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return CashRequest(
      id: id ?? this.id,
      userAccount: userAccount ?? this.userAccount,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      adjustedAmount: adjustedAmount ?? this.adjustedAmount,
      merchantId: merchantId ?? this.merchantId,
      merchantName: merchantName ?? this.merchantName,
      merchantLocation: merchantLocation ?? this.merchantLocation,
      merchantLatitude: merchantLatitude ?? this.merchantLatitude,
      merchantLongitude: merchantLongitude ?? this.merchantLongitude,
      status: status ?? this.status,
      canExceedBalance: canExceedBalance ?? this.canExceedBalance,
      trustedPersonName: trustedPersonName ?? this.trustedPersonName,
      trustedPersonPhone: trustedPersonPhone ?? this.trustedPersonPhone,
      qrCode: qrCode ?? this.qrCode,
      pickupDate: pickupDate ?? this.pickupDate,
      merchantNotes: merchantNotes ?? this.merchantNotes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt, metadata: {},
    );
  }
}

// Modèle PaymentRequest mis à jour
class PaymentRequest {
  final String id;
  final String fromAccount;
  final String toAccount;
  final double amount;
  final String description;
  final String status;
  final String? merchantId;
  final DateTime? expiresAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? processedAt;

  PaymentRequest({
    required this.id,
    required this.fromAccount,
    required this.toAccount,
    required this.amount,
    required this.description,
    required this.status,
    this.merchantId,
    this.expiresAt,
    required this.createdAt,
    required this.updatedAt,
    this.processedAt,
  });

  factory PaymentRequest.fromJson(Map<String, dynamic> json) {
    return PaymentRequest(
      id: json['id'] as String,
      fromAccount: json['from_account'] as String,
      toAccount: json['to_account'] as String,
      amount: (json['amount'] as num).toDouble(),
      description: json['description'] as String,
      status: json['status'] as String,
      merchantId: json['merchant_id'] as String?,
      expiresAt: json['expires_at'] != null ? DateTime.parse(json['expires_at'] as String) : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      processedAt: json['processed_at'] != null ? DateTime.parse(json['processed_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_account': fromAccount,
      'to_account': toAccount,
      'amount': amount,
      'description': description,
      'status': status,
      'merchant_id': merchantId,
      'expires_at': expiresAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'processed_at': processedAt?.toIso8601String(),
    };
  }
}

// Modèle TransferRequest mis à jour
class TransferRequest {
  final String id;
  final String userAccount;
  final String bankName;
  final String bankAccountNumber;
  final double amount;
  final double fees;
  final String status;
  final String? bankReference;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? processedAt;

  TransferRequest({
    required this.id,
    required this.userAccount,
    required this.bankName,
    required this.bankAccountNumber,
    required this.amount,
    this.fees = 500.0,
    required this.status,
    this.bankReference,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.processedAt,
    // SUPPRIMÉ: required String accountNumber, - cette ligne était en trop
  });

  factory TransferRequest.fromJson(Map<String, dynamic> json) {
    return TransferRequest(
      id: json['id'] as String,
      userAccount: json['user_account'] as String,
      bankName: json['bank_name'] as String,
      bankAccountNumber: json['bank_account_number'] as String,
      amount: (json['amount'] as num).toDouble(),
      fees: (json['fees'] as num?)?.toDouble() ?? 500.0,
      status: json['status'] as String,
      bankReference: json['bank_reference'] as String?,
      notes: json['notes'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      processedAt: json['processed_at'] != null ? DateTime.parse(json['processed_at'] as String) : null,
      // SUPPRIMÉ: accountNumber: '', - cette ligne était en trop
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'amount': amount,
      'fees': fees,
      'status': status,
      'bank_reference': bankReference,
      'notes': notes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'processed_at': processedAt?.toIso8601String(),
    };
  }
}

// Modèle Contact mis à jour
class Contact {
  final String id;
  final String userAccount;
  final String name;
  final String phoneNumber;
  final String? accountNumber;
  final bool isFavorite;
  final DateTime createdAt;
  final DateTime updatedAt;

  Contact({
    required this.id,
    required this.userAccount,
    required this.name,
    required this.phoneNumber,
    this.accountNumber,
    this.isFavorite = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Contact.fromJson(Map<String, dynamic> json) {
    return Contact(
      id: json['id'] as String,
      userAccount: json['user_account'] as String,
      name: json['contact_name'] as String,
      phoneNumber: json['phone_number'] as String,
      accountNumber: json['account_number'] as String?,
      isFavorite: json['is_favorite'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'contact_name': name,
      'phone_number': phoneNumber,
      'account_number': accountNumber,
      'is_favorite': isFavorite,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

// Modèle Notification
class AppNotification {
  final String id;
  final String userAccount;
  final String title;
  final String message;
  final String type;
  final String? relatedId;
  final bool isRead;
  final String priority;
  final DateTime createdAt;
  final DateTime? readAt;

  AppNotification({
    required this.id,
    required this.userAccount,
    required this.title,
    required this.message,
    required this.type,
    this.relatedId,
    this.isRead = false,
    this.priority = 'normal',
    required this.createdAt,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      userAccount: json['user_account'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      type: json['notification_type'] as String,
      relatedId: json['related_id'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      priority: json['priority'] as String? ?? 'normal',
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: json['read_at'] != null ? DateTime.parse(json['read_at'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'title': title,
      'message': message,
      'notification_type': type,
      'related_id': relatedId,
      'is_read': isRead,
      'priority': priority,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
    };
  }
}

class AuthSession {
  final String sessionToken;
  final String userId;
  final DateTime expiresAt;
  final DateTime createdAt;

  AuthSession({
    required this.sessionToken,
    required this.userId,
    required this.expiresAt,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'session_token': sessionToken,
    'user_id': userId,
    'expires_at': expiresAt.toIso8601String(),
    'created_at': createdAt.toIso8601String(),
  };

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    sessionToken: json['session_token'],
    userId: json['user_id'],
    expiresAt: DateTime.parse(json['expires_at']),
    createdAt: DateTime.parse(json['created_at']),
  );

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class AuthResult {
  final bool success;
  final User? user;
  final String? message;
  final AuthSession? session;

  AuthResult({
    required this.success,
    this.user,
    this.message,
    this.session,
  });
}