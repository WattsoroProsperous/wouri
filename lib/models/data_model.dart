// =====================================================
// MODÈLES DE DONNÉES OPTIMISÉS POUR LA NOUVELLE DB
// =====================================================

import 'package:uuid/uuid.dart';

// =====================================================
// USER MODEL (MIS À JOUR)
// =====================================================

class User {
  final String id;
  final String phone; // ⭐ MAINTENANT OBLIGATOIRE ET IDENTIFIANT PRINCIPAL
  final String? email; // ⭐ MAINTENANT OPTIONNEL
  final String name;
  final String accountNumber;
  final bool isTrustedCompany;
  final double balance;
  final String location;
  final double? latitude;
  final double? longitude;
  final String? adminCode;
  final String? bankAccountNumber;
  final String? bankName;
  final bool isActive;
  final bool emailVerified;
  final bool profileCompleted;
  final int profileCompletionReminderCount;
  final DateTime? lastProfileReminder;
  final DateTime? lastLoginAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Propriétés temporaires pour les calculs (non stockées en DB)
  double? distanceFromUser;
  double? tempScore;
  String? selectionMethod;

  User({
    required this.id,
    required this.phone, // ⭐ OBLIGATOIRE
    this.email, // ⭐ OPTIONNEL
    required this.name,
    required this.accountNumber,
    required this.isTrustedCompany,
    required this.balance,
    required this.location,
    this.latitude,
    this.longitude,
    this.adminCode,
    this.bankAccountNumber,
    this.bankName,
    this.isActive = true,
    this.emailVerified = false,
    this.profileCompleted = false,
    this.profileCompletionReminderCount = 0,
    this.lastProfileReminder,
    this.lastLoginAt,
    required this.createdAt,
    required this.updatedAt,
    this.distanceFromUser,
    this.tempScore,
    this.selectionMethod,
  });

  // ⭐ NOUVEAU : Getter pour identifier si l'utilisateur a un email
  bool get hasEmail => email != null && email!.isNotEmpty;

  // ⭐ NOUVEAU : Getter pour afficher l'identifiant principal
  String get primaryIdentifier => phone;

  // ⭐ NOUVEAU : Getter pour afficher l'identifiant secondaire
  String? get secondaryIdentifier => hasEmail ? email : null;

  // ⭐ NOUVEAU : Formatage du numéro de téléphone pour l'affichage
  String get displayPhone {
    if (phone.startsWith('+225')) {
      final number = phone.substring(4);
      if (number.length >= 8) {
        return '${number.substring(0, 2)} ${number.substring(2, 4)} ${number.substring(4, 6)} ${number.substring(6)}';
      }
    }
    return phone;
  }

  // Description de distance pour affichage
  String get distanceDescription {
    if (distanceFromUser == null) return 'Distance inconnue';
    if (distanceFromUser! < 1) {
      return '${(distanceFromUser! * 1000).toInt()} m';
    } else if (distanceFromUser! < 10) {
      return '${distanceFromUser!.toStringAsFixed(1)} km';
    } else {
      return '${distanceFromUser!.toInt()} km';
    }
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] ?? '',
      phone: json['phone'] ?? '', // ⭐ OBLIGATOIRE
      email: json['email'], // ⭐ PEUT ÊTRE NULL
      name: json['name'] ?? '',
      accountNumber: json['account_number'] ?? '',
      isTrustedCompany: json['is_trusted_company'] ?? false,
      balance: (json['balance'] ?? 0.0).toDouble(),
      location: json['location'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      adminCode: json['admin_code'],
      bankAccountNumber: json['bank_account_number'],
      bankName: json['bank_name'],
      isActive: json['is_active'] ?? true,
      emailVerified: json['email_verified'] ?? false,
      profileCompleted: json['profile_completed'] ?? false,
      profileCompletionReminderCount: json['profile_completion_reminder_count'] ?? 0,
      lastProfileReminder: json['last_profile_reminder'] != null
          ? DateTime.parse(json['last_profile_reminder'])
          : null,
      lastLoginAt: json['last_login_at'] != null
          ? DateTime.parse(json['last_login_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone, // ⭐ OBLIGATOIRE
      'email': email, // ⭐ PEUT ÊTRE NULL
      'name': name,
      'account_number': accountNumber,
      'is_trusted_company': isTrustedCompany,
      'balance': balance,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'admin_code': adminCode,
      'bank_account_number': bankAccountNumber,
      'bank_name': bankName,
      'is_active': isActive,
      'email_verified': emailVerified,
      'profile_completed': profileCompleted,
      'profile_completion_reminder_count': profileCompletionReminderCount,
      'last_profile_reminder': lastProfileReminder?.toIso8601String(),
      'last_login_at': lastLoginAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  User copyWith({
    String? id,
    String? phone,
    String? email,
    String? name,
    String? accountNumber,
    bool? isTrustedCompany,
    double? balance,
    String? location,
    double? latitude,
    double? longitude,
    String? adminCode,
    String? bankAccountNumber,
    String? bankName,
    bool? isActive,
    bool? emailVerified,
    bool? profileCompleted,
    int? profileCompletionReminderCount,
    DateTime? lastProfileReminder,
    DateTime? lastLoginAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? distanceFromUser,
    double? tempScore,
    String? selectionMethod,
  }) {
    return User(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      name: name ?? this.name,
      accountNumber: accountNumber ?? this.accountNumber,
      isTrustedCompany: isTrustedCompany ?? this.isTrustedCompany,
      balance: balance ?? this.balance,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      adminCode: adminCode ?? this.adminCode,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankName: bankName ?? this.bankName,
      isActive: isActive ?? this.isActive,
      emailVerified: emailVerified ?? this.emailVerified,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      profileCompletionReminderCount: profileCompletionReminderCount ?? this.profileCompletionReminderCount,
      lastProfileReminder: lastProfileReminder ?? this.lastProfileReminder,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      distanceFromUser: distanceFromUser ?? this.distanceFromUser,
      tempScore: tempScore ?? this.tempScore,
      selectionMethod: selectionMethod ?? this.selectionMethod,
    );
  }
}
// =====================================================
// TRUSTED CONTACT MODEL (NOUVEAU)
// =====================================================

class TrustedContact {
  final String id;
  final String userAccount;
  final String contactName;
  final String phoneNumber;
  final bool isVerified;
  final String? verificationCode;
  final DateTime? verificationExpiresAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  TrustedContact({
    required this.id,
    required this.userAccount,
    required this.contactName,
    required this.phoneNumber,
    this.isVerified = false,
    this.verificationCode,
    this.verificationExpiresAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TrustedContact.fromJson(Map<String, dynamic> json) {
    return TrustedContact(
      id: json['id'],
      userAccount: json['user_account'],
      contactName: json['contact_name'],
      phoneNumber: json['phone_number'],
      isVerified: json['is_verified'] ?? false,
      verificationCode: json['verification_code'],
      verificationExpiresAt: json['verification_expires_at'] != null
          ? DateTime.parse(json['verification_expires_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'contact_name': contactName,
      'phone_number': phoneNumber,
      'is_verified': isVerified,
      'verification_code': verificationCode,
      'verification_expires_at': verificationExpiresAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

// =====================================================
// CASH REQUEST MODEL (MIS À JOUR)
// =====================================================

class CashRequest {
  final String id;
  final String userAccount;
  final String type; // 'deposit' ou 'withdrawal'
  final double amount;
  final double? adjustedAmount;

  // Merchant assigné
  final String? merchantAccount;
  final String? merchantName;
  final String? merchantLocation;
  final double? merchantLatitude;
  final double? merchantLongitude;

  // QR Code et validation
  final String? qrCode;
  final DateTime? qrGeneratedAt;
  final DateTime? qrExpiresAt;

  // Personne de confiance (partage QR optionnel)
  final String? sharedWithContactId;
  final DateTime? sharedAt;

  // Dates et notes marchand
  final DateTime? pickupDate;
  final String? merchantNotes;

  // Statuts selon workflow
  final String status; // 'pending', 'matched', 'qr_generated', 'validated', 'completed', 'cancelled', 'rejected'

  // Gestion des annulations
  final bool canBeCancelled;
  final String? cancelledBy;
  final String? cancellationReason;

  // Options spéciales
  final bool canExceedBalance;

  // Métadonnées
  final Map<String, dynamic>? metadata;

  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  CashRequest({
    required this.id,
    required this.userAccount,
    required this.type,
    required this.amount,
    this.adjustedAmount,
    this.merchantAccount,
    this.merchantName,
    this.merchantLocation,
    this.merchantLatitude,
    this.merchantLongitude,
    this.qrCode,
    this.qrGeneratedAt,
    this.qrExpiresAt,
    this.sharedWithContactId,
    this.sharedAt,
    this.pickupDate,
    this.merchantNotes,
    this.status = 'pending',
    this.canBeCancelled = true,
    this.cancelledBy,
    this.cancellationReason,
    this.canExceedBalance = false,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  // Montant final effectif
  double get finalAmount => adjustedAmount ?? amount;

  // Vérifie si la demande a expiré
  bool get isExpired {
    if (qrExpiresAt == null) return false;
    return DateTime.now().isAfter(qrExpiresAt!);
  }

  // Vérifie si la demande peut être annulée
  bool get canBeActuallyCancelled {
    if (!canBeCancelled) return false;
    if (status == 'completed' || status == 'cancelled') return false;
    return true;
  }

  factory CashRequest.fromJson(Map<String, dynamic> json) {
    return CashRequest(
      id: json['id'],
      userAccount: json['user_account'],
      type: json['request_type'],
      amount: (json['amount'] as num).toDouble(),
      adjustedAmount: (json['adjusted_amount'] as num?)?.toDouble(),
      merchantAccount: json['merchant_account'],
      merchantName: json['merchant_name'],
      merchantLocation: json['merchant_location'],
      merchantLatitude: (json['merchant_latitude'] as num?)?.toDouble(),
      merchantLongitude: (json['merchant_longitude'] as num?)?.toDouble(),
      qrCode: json['qr_code'],
      qrGeneratedAt: json['qr_generated_at'] != null
          ? DateTime.parse(json['qr_generated_at'])
          : null,
      qrExpiresAt: json['qr_expires_at'] != null
          ? DateTime.parse(json['qr_expires_at'])
          : null,
      sharedWithContactId: json['shared_with_contact_id'],
      sharedAt: json['shared_at'] != null
          ? DateTime.parse(json['shared_at'])
          : null,
      pickupDate: json['pickup_date'] != null
          ? DateTime.parse(json['pickup_date'])
          : null,
      merchantNotes: json['merchant_notes'],
      status: json['status'] ?? 'pending',
      canBeCancelled: json['can_be_cancelled'] ?? true,
      cancelledBy: json['cancelled_by'],
      cancellationReason: json['cancellation_reason'],
      canExceedBalance: json['can_exceed_balance'] ?? false,
      metadata: json['metadata'] != null 
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'request_type': type,
      'amount': amount,
      'adjusted_amount': adjustedAmount,
      'merchant_account': merchantAccount,
      'merchant_name': merchantName,
      'merchant_location': merchantLocation,
      'merchant_latitude': merchantLatitude,
      'merchant_longitude': merchantLongitude,
      'qr_code': qrCode,
      'qr_generated_at': qrGeneratedAt?.toIso8601String(),
      'qr_expires_at': qrExpiresAt?.toIso8601String(),
      'shared_with_contact_id': sharedWithContactId,
      'shared_at': sharedAt?.toIso8601String(),
      'pickup_date': pickupDate?.toIso8601String(),
      'merchant_notes': merchantNotes,
      'status': status,
      'can_be_cancelled': canBeCancelled,
      'cancelled_by': cancelledBy,
      'cancellation_reason': cancellationReason,
      'can_exceed_balance': canExceedBalance,
      'metadata': metadata,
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
    String? merchantAccount,
    String? merchantName,
    String? merchantLocation,
    double? merchantLatitude,
    double? merchantLongitude,
    String? qrCode,
    DateTime? qrGeneratedAt,
    DateTime? qrExpiresAt,
    String? sharedWithContactId,
    DateTime? sharedAt,
    DateTime? pickupDate,
    String? merchantNotes,
    String? status,
    bool? canBeCancelled,
    String? cancelledBy,
    String? cancellationReason,
    bool? canExceedBalance,
    Map<String, dynamic>? metadata,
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
      merchantAccount: merchantAccount ?? this.merchantAccount,
      merchantName: merchantName ?? this.merchantName,
      merchantLocation: merchantLocation ?? this.merchantLocation,
      merchantLatitude: merchantLatitude ?? this.merchantLatitude,
      merchantLongitude: merchantLongitude ?? this.merchantLongitude,
      qrCode: qrCode ?? this.qrCode,
      qrGeneratedAt: qrGeneratedAt ?? this.qrGeneratedAt,
      qrExpiresAt: qrExpiresAt ?? this.qrExpiresAt,
      sharedWithContactId: sharedWithContactId ?? this.sharedWithContactId,
      sharedAt: sharedAt ?? this.sharedAt,
      pickupDate: pickupDate ?? this.pickupDate,
      merchantNotes: merchantNotes ?? this.merchantNotes,
      status: status ?? this.status,
      canBeCancelled: canBeCancelled ?? this.canBeCancelled,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      canExceedBalance: canExceedBalance ?? this.canExceedBalance,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

// =====================================================
// THIRD PARTY PAYMENT REQUEST MODEL (NOUVEAU)
// =====================================================

class ThirdPartyPaymentRequest {
  final String id;
  final String userAccount;
  final String beneficiaryName;
  final String? beneficiaryPhone;
  final String? beneficiaryEmail;
  final String? beneficiaryAccount;
  final double amount;
  final String description;
  final String? reference;
  final String? paymentType; // ⭐ NOUVEAU
  final String status;
  final String? merchantAccount;
  final String? merchantName;
  final bool balanceDebited;
  final DateTime? debitedAt;
  final DateTime? creditedBackAt;
  final String? merchantNotes;
  final String? rejectionReason;
  final DateTime? processingDeadline; // ⭐ NOUVEAU
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  ThirdPartyPaymentRequest({
    required this.id,
    required this.userAccount,
    required this.beneficiaryName,
    this.beneficiaryPhone,
    this.beneficiaryEmail,
    this.beneficiaryAccount,
    required this.amount,
    required this.description,
    this.reference,
    this.paymentType, // ⭐ NOUVEAU
    required this.status,
    this.merchantAccount,
    this.merchantName,
    this.balanceDebited = false,
    this.debitedAt,
    this.creditedBackAt,
    this.merchantNotes,
    this.rejectionReason,
    this.processingDeadline, // ⭐ NOUVEAU
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  factory ThirdPartyPaymentRequest.fromJson(Map<String, dynamic> json) {
    return ThirdPartyPaymentRequest(
      id: json['id'] ?? '',
      userAccount: json['user_account'] ?? '',
      beneficiaryName: json['beneficiary_name'] ?? '',
      beneficiaryPhone: json['beneficiary_phone'],
      beneficiaryEmail: json['beneficiary_email'],
      beneficiaryAccount: json['beneficiary_account'],
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] ?? '',
      reference: json['reference'],
      paymentType: json['payment_type'], // ⭐ NOUVEAU
      status: json['status'] ?? 'pending',
      merchantAccount: json['merchant_account'],
      merchantName: json['merchant_name'],
      balanceDebited: json['balance_debited'] ?? false,
      debitedAt: json['debited_at'] != null ? DateTime.parse(json['debited_at']) : null,
      creditedBackAt: json['credited_back_at'] != null ? DateTime.parse(json['credited_back_at']) : null,
      merchantNotes: json['merchant_notes'],
      rejectionReason: json['rejection_reason'],
      processingDeadline: json['processing_deadline'] != null ? DateTime.parse(json['processing_deadline']) : null, // ⭐ NOUVEAU
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'beneficiary_name': beneficiaryName,
      'beneficiary_phone': beneficiaryPhone,
      'beneficiary_email': beneficiaryEmail,
      'beneficiary_account': beneficiaryAccount,
      'amount': amount,
      'description': description,
      'reference': reference,
      'payment_type': paymentType, // ⭐ NOUVEAU
      'status': status,
      'merchant_account': merchantAccount,
      'merchant_name': merchantName,
      'balance_debited': balanceDebited,
      'debited_at': debitedAt?.toIso8601String(),
      'credited_back_at': creditedBackAt?.toIso8601String(),
      'merchant_notes': merchantNotes,
      'rejection_reason': rejectionReason,
      'processing_deadline': processingDeadline?.toIso8601String(), // ⭐ NOUVEAU
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  ThirdPartyPaymentRequest copyWith({
    String? id,
    String? userAccount,
    String? beneficiaryName,
    String? beneficiaryPhone,
    String? beneficiaryEmail,
    String? beneficiaryAccount,
    double? amount,
    String? description,
    String? reference,
    String? paymentType,
    String? status,
    String? merchantAccount,
    String? merchantName,
    bool? balanceDebited,
    DateTime? debitedAt,
    DateTime? creditedBackAt,
    String? merchantNotes,
    String? rejectionReason,
    DateTime? processingDeadline,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return ThirdPartyPaymentRequest(
      id: id ?? this.id,
      userAccount: userAccount ?? this.userAccount,
      beneficiaryName: beneficiaryName ?? this.beneficiaryName,
      beneficiaryPhone: beneficiaryPhone ?? this.beneficiaryPhone,
      beneficiaryEmail: beneficiaryEmail ?? this.beneficiaryEmail,
      beneficiaryAccount: beneficiaryAccount ?? this.beneficiaryAccount,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      reference: reference ?? this.reference,
      paymentType: paymentType ?? this.paymentType,
      status: status ?? this.status,
      merchantAccount: merchantAccount ?? this.merchantAccount,
      merchantName: merchantName ?? this.merchantName,
      balanceDebited: balanceDebited ?? this.balanceDebited,
      debitedAt: debitedAt ?? this.debitedAt,
      creditedBackAt: creditedBackAt ?? this.creditedBackAt,
      merchantNotes: merchantNotes ?? this.merchantNotes,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      processingDeadline: processingDeadline ?? this.processingDeadline,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

// =====================================================
// BANK TRANSFER REQUEST MODEL (NOUVEAU)
// =====================================================

class BankTransferRequest {
  final String id;
  final String userAccount;
  final String bankName;
  final String bankAccountNumber;
  final String accountHolderName;
  final double amount;
  final double fees;
  final double totalAmount;
  final String status;
  final String? merchantAccount;
  final String? merchantName;
  final bool balanceDebited;
  final DateTime? debitedAt;
  final DateTime? creditedBackAt;
  final String? bankReference;
  final String? bankReceiptUrl;
  final String? merchantNotes;
  final String? rejectionReason;
  final DateTime? processingDeadline; // ⭐ NOUVEAU
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  BankTransferRequest({
    required this.id,
    required this.userAccount,
    required this.bankName,
    required this.bankAccountNumber,
    required this.accountHolderName,
    required this.amount,
    required this.fees,
    required this.totalAmount,
    required this.status,
    this.merchantAccount,
    this.merchantName,
    this.balanceDebited = false,
    this.debitedAt,
    this.creditedBackAt,
    this.bankReference,
    this.bankReceiptUrl,
    this.merchantNotes,
    this.rejectionReason,
    this.processingDeadline, // ⭐ NOUVEAU
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  factory BankTransferRequest.fromJson(Map<String, dynamic> json) {
    return BankTransferRequest(
      id: json['id'] ?? '',
      userAccount: json['user_account'] ?? '',
      bankName: json['bank_name'] ?? '',
      bankAccountNumber: json['bank_account_number'] ?? '',
      accountHolderName: json['account_holder_name'] ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      fees: (json['fees'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] ?? 'pending',
      merchantAccount: json['merchant_account'],
      merchantName: json['merchant_name'],
      balanceDebited: json['balance_debited'] ?? false,
      debitedAt: json['debited_at'] != null ? DateTime.parse(json['debited_at']) : null,
      creditedBackAt: json['credited_back_at'] != null ? DateTime.parse(json['credited_back_at']) : null,
      bankReference: json['bank_reference'],
      bankReceiptUrl: json['bank_receipt_url'],
      merchantNotes: json['merchant_notes'],
      rejectionReason: json['rejection_reason'],
      processingDeadline: json['processing_deadline'] != null ? DateTime.parse(json['processing_deadline']) : null, // ⭐ NOUVEAU
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'account_holder_name': accountHolderName,
      'amount': amount,
      'fees': fees,
      'total_amount': totalAmount,
      'status': status,
      'merchant_account': merchantAccount,
      'merchant_name': merchantName,
      'balance_debited': balanceDebited,
      'debited_at': debitedAt?.toIso8601String(),
      'credited_back_at': creditedBackAt?.toIso8601String(),
      'bank_reference': bankReference,
      'bank_receipt_url': bankReceiptUrl,
      'merchant_notes': merchantNotes,
      'rejection_reason': rejectionReason,
      'processing_deadline': processingDeadline?.toIso8601String(), // ⭐ NOUVEAU
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'completed_at': completedAt?.toIso8601String(),
    };
  }

  BankTransferRequest copyWith({
    String? id,
    String? userAccount,
    String? bankName,
    String? bankAccountNumber,
    String? accountHolderName,
    double? amount,
    double? fees,
    double? totalAmount,
    String? status,
    String? merchantAccount,
    String? merchantName,
    bool? balanceDebited,
    DateTime? debitedAt,
    DateTime? creditedBackAt,
    String? bankReference,
    String? bankReceiptUrl,
    String? merchantNotes,
    String? rejectionReason,
    DateTime? processingDeadline,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) {
    return BankTransferRequest(
      id: id ?? this.id,
      userAccount: userAccount ?? this.userAccount,
      bankName: bankName ?? this.bankName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      accountHolderName: accountHolderName ?? this.accountHolderName,
      amount: amount ?? this.amount,
      fees: fees ?? this.fees,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      merchantAccount: merchantAccount ?? this.merchantAccount,
      merchantName: merchantName ?? this.merchantName,
      balanceDebited: balanceDebited ?? this.balanceDebited,
      debitedAt: debitedAt ?? this.debitedAt,
      creditedBackAt: creditedBackAt ?? this.creditedBackAt,
      bankReference: bankReference ?? this.bankReference,
      bankReceiptUrl: bankReceiptUrl ?? this.bankReceiptUrl,
      merchantNotes: merchantNotes ?? this.merchantNotes,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      processingDeadline: processingDeadline ?? this.processingDeadline,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

// =====================================================
// TRANSACTION MODEL (MIS À JOUR)
// =====================================================

class Transaction {
  final String id;
  final String fromAccount;
  final String toAccount;
  final double amount;
  final String transactionType; // 'cash_deposit', 'cash_withdrawal', 'third_party_payment', 'bank_transfer', 'internal_transfer', 'fee'
  final String? description;
  final String status; // 'pending', 'completed', 'failed', 'cancelled'
  final String? referenceId; // Référence vers la demande source
  final String? referenceType; // 'cash_request', 'third_party_payment', 'bank_transfer', etc.
  final Map<String, dynamic>? metadata; // Données supplémentaires flexibles
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaction({
    required this.id,
    required this.fromAccount,
    required this.toAccount,
    required this.amount,
    required this.transactionType,
    this.description,
    this.status = 'pending',
    this.referenceId,
    this.referenceType,
    this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      fromAccount: json['from_account'],
      toAccount: json['to_account'],
      amount: (json['amount'] as num).toDouble(),
      transactionType: json['transaction_type'],
      description: json['description'],
      status: json['status'] ?? 'pending',
      referenceId: json['reference_id'],
      referenceType: json['reference_type'],
      metadata: json['metadata'] != null 
          ? Map<String, dynamic>.from(json['metadata'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_account': fromAccount,
      'to_account': toAccount,
      'amount': amount,
      'transaction_type': transactionType,
      'description': description,
      'status': status,
      'reference_id': referenceId,
      'reference_type': referenceType,
      'metadata': metadata,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

// =====================================================
// NOTIFICATION MODEL (MIS À JOUR)
// =====================================================

class AppNotification {
  final String id;
  final String userAccount;
  final String title;
  final String message;
  final String type; // 'cash_request', 'payment_request', 'transaction', 'system', etc.
  final String? relatedId; // ID de l'objet lié
  final String? relatedType; // Type d'objet lié
  final bool isRead;
  final String priority; // 'low', 'normal', 'high', 'urgent'
  final Map<String, dynamic>? actions; // Actions possibles (boutons dans l'UI)
  final DateTime createdAt;
  final DateTime? readAt;

  AppNotification({
    required this.id,
    required this.userAccount,
    required this.title,
    required this.message,
    required this.type,
    this.relatedId,
    this.relatedType,
    this.isRead = false,
    this.priority = 'normal',
    this.actions,
    required this.createdAt,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'],
      userAccount: json['user_account'],
      title: json['title'],
      message: json['message'],
      type: json['notification_type'],
      relatedId: json['related_id'],
      relatedType: json['related_type'],
      isRead: json['is_read'] ?? false,
      priority: json['priority'] ?? 'normal',
      actions: json['actions'] != null 
          ? Map<String, dynamic>.from(json['actions'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'])
          : null,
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
      'related_type': relatedType,
      'is_read': isRead,
      'priority': priority,
      'actions': actions,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
    };
  }
}

// =====================================================
// AUTH SESSION MODEL (NOUVEAU)
// =====================================================

class AuthSession {
  final String id;
  final String userAccount;
  final DateTime createdAt;
  final DateTime expiresAt;
  final DateTime? lastAccessAt;
  final String? deviceInfo;
  final String? ipAddress;

  AuthSession({
    required this.id,
    required this.userAccount,
    required this.createdAt,
    required this.expiresAt,
    this.lastAccessAt,
    this.deviceInfo,
    this.ipAddress,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  
  Duration get timeRemaining {
    final now = DateTime.now();
    if (now.isAfter(expiresAt)) return Duration.zero;
    return expiresAt.difference(now);
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      id: json['id'],
      userAccount: json['user_account'],
      createdAt: DateTime.parse(json['created_at']),
      expiresAt: DateTime.parse(json['expires_at']),
      lastAccessAt: json['last_access_at'] != null
          ? DateTime.parse(json['last_access_at'])
          : null,
      deviceInfo: json['device_info'],
      ipAddress: json['ip_address'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_account': userAccount,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt.toIso8601String(),
      'last_access_at': lastAccessAt?.toIso8601String(),
      'device_info': deviceInfo,
      'ip_address': ipAddress,
    };
  }
}

// =====================================================
// AUTH RESULT MODEL (NOUVEAU)
// =====================================================

class AuthResult {
  final bool success;
  final User? user;
  final AuthSession? session;
  final String? message;
  final String? errorCode;

  AuthResult({
    required this.success,
    this.user,
    this.session,
    this.message,
    this.errorCode,
  });

  factory AuthResult.success({
    required User user,
    AuthSession? session,
    String? message,
  }) {
    return AuthResult(
      success: true,
      user: user,
      session: session,
      message: message,
    );
  }

  factory AuthResult.failure({
    required String message,
    String? errorCode,
  }) {
    return AuthResult(
      success: false,
      message: message,
      errorCode: errorCode,
    );
  }
}

// =====================================================
// LEGACY MODELS (POUR COMPATIBILITÉ)
// =====================================================

// Contact (ancien modèle pour compatibilité)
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
      id: json['id'],
      userAccount: json['user_account'],
      name: json['contact_name'],
      phoneNumber: json['phone_number'],
      accountNumber: json['account_number'],
      isFavorite: json['is_favorite'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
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

// PaymentRequest (ancien modèle pour compatibilité)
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
    this.status = 'pending',
    this.merchantId,
    this.expiresAt,
    required this.createdAt,
    required this.updatedAt,
    this.processedAt,
  });

  factory PaymentRequest.fromJson(Map<String, dynamic> json) {
    return PaymentRequest(
      id: json['id'],
      fromAccount: json['from_account'],
      toAccount: json['to_account'],
      amount: (json['amount'] as num).toDouble(),
      description: json['description'],
      status: json['status'] ?? 'pending',
      merchantId: json['merchant_id'],
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      processedAt: json['processed_at'] != null
          ? DateTime.parse(json['processed_at'])
          : null,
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

// TransferRequest (ancien modèle pour compatibilité)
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
    this.status = 'pending',
    this.bankReference,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.processedAt,
  });

  factory TransferRequest.fromJson(Map<String, dynamic> json) {
    return TransferRequest(
      id: json['id'],
      userAccount: json['user_account'],
      bankName: json['bank_name'],
      bankAccountNumber: json['bank_account_number'],
      amount: (json['amount'] as num).toDouble(),
      fees: (json['fees'] as num?)?.toDouble() ?? 500.0,
      status: json['status'] ?? 'pending',
      bankReference: json['bank_reference'],
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      processedAt: json['processed_at'] != null
          ? DateTime.parse(json['processed_at'])
          : null,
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