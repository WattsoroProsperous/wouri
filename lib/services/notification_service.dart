import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/services/database_service.dart';
import 'package:uuid/uuid.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final DatabaseService _databaseService = DatabaseService();

  Future<void> sendCashRequestNotification({
    required String userAccount,
    required String merchantAccount,
    required String requestType,
    required double amount,
    required String requestId,
  }) async {
    try {
      // Notification pour le client
      await _databaseService.addNotification(AppNotification(
        id: const Uuid().v4(),
        userAccount: userAccount,
        title: requestType == 'deposit' 
            ? 'QR Code généré !' 
            : 'Demande envoyée !',
        message: requestType == 'deposit'
            ? 'Votre QR code de dépôt de ${amount.toStringAsFixed(0)} FCFA est prêt. Rendez-vous chez le marchand.'
            : 'Votre demande de retrait de ${amount.toStringAsFixed(0)} FCFA a été envoyée. Vous recevrez un QR code une fois validée.',
        type: 'cash_request',
        relatedId: requestId,
        relatedType: 'cash_request',
        priority: 'normal',
        createdAt: DateTime.now(),
      ));

      // Notification pour le marchand (seulement pour les retraits)
      if (requestType == 'withdrawal') {
        await _databaseService.addNotification(AppNotification(
          id: const Uuid().v4(),
          userAccount: merchantAccount,
          title: 'Nouvelle demande de retrait',
          message: 'Demande de retrait de ${amount.toStringAsFixed(0)} FCFA reçue. Veuillez générer le QR code.',
          type: 'cash_request',
          relatedId: requestId,
          relatedType: 'cash_request',
          priority: 'high',
          createdAt: DateTime.now(),
        ));
      }

    } catch (e) {
      print('❌ Erreur notification: $e');
    }
  }

  Future<void> sendTransactionCompletedNotification({
    required String userAccount,
    required String merchantAccount,
    required String transactionType,
    required double amount,
    required String transactionId,
  }) async {
    try {
      // Notification pour le client
      await _databaseService.addNotification(AppNotification(
        id: const Uuid().v4(),
        userAccount: userAccount,
        title: 'Transaction réussie !',
        message: '${transactionType == 'deposit' ? 'Dépôt' : 'Retrait'} de ${amount.toStringAsFixed(0)} FCFA effectué avec succès.',
        type: 'transaction',
        relatedId: transactionId,
        relatedType: 'transaction',
        priority: 'normal',
        createdAt: DateTime.now(),
      ));

      // Notification pour le marchand
      await _databaseService.addNotification(AppNotification(
        id: const Uuid().v4(),
        userAccount: merchantAccount,
        title: 'Transaction traitée',
        message: '${transactionType == 'deposit' ? 'Dépôt' : 'Retrait'} de ${amount.toStringAsFixed(0)} FCFA traité.',
        type: 'transaction',
        relatedId: transactionId,
        relatedType: 'transaction',
        priority: 'low',
        createdAt: DateTime.now(),
      ));

    } catch (e) {
      print('❌ Erreur notification transaction: $e');
    }
  }

   Future<void> sendThirdPartyPaymentNotification({
    required String userAccount,
    required String beneficiaryName,
    required double amount,
    required String description,
    required String requestId,
  }) async {
    try {
      await _databaseService.addNotification(AppNotification(
        id: Uuid().v4(),
        userAccount: userAccount,
        title: '📋 Demande de paiement créée',
        message: 'Votre demande de paiement de ${amount.toStringAsFixed(0)} FCFA pour $beneficiaryName a été créée et sera traitée par un marchand.',
        type: 'third_party_payment_created',
        priority: 'normal',
        relatedId: requestId,
        relatedType: 'third_party_payment',
        createdAt: DateTime.now(),
      ));
      print('✅ Notification de paiement tiers envoyée');
    } catch (e) {
      print('⚠️ Erreur envoi notification: $e');
    }
  }

  Future<void> sendBankTransferNotification({
    required String userAccount,
    required String bankName,
    required double amount,
    required String requestId,
  }) async {
    try {
      // Notification pour le client
      await _databaseService.addNotification(AppNotification(
        id: const Uuid().v4(),
        userAccount: userAccount,
        title: 'Demande de virement envoyée !',
        message: 'Votre demande de virement de ${amount.toStringAsFixed(0)} FCFA vers $bankName a été envoyée. Traitement sous 3 jours ouvrables.',
        type: 'bank_transfer',
        relatedId: requestId,
        relatedType: 'bank_transfer',
        priority: 'normal',
        createdAt: DateTime.now(),
      ));

    } catch (e) {
      print('❌ Erreur notification virement bancaire: $e');
    }
  }

  Future<void> sendMerchantAssignmentNotification({
    required String merchantAccount,
    required String requestType,
    required double amount,
    required String clientName,
    required String requestId,
  }) async {
    try {
      String title = '';
      String message = '';
      String priority = 'normal';

      switch (requestType) {
        case 'third_party_payment':
          title = 'Nouvelle demande de paiement tiers';
          message = 'Demande de paiement de ${amount.toStringAsFixed(0)} FCFA pour $clientName. Veuillez traiter sous 3 jours.';
          priority = 'high';
          break;
        case 'bank_transfer':
          title = 'Nouvelle demande de virement';
          message = 'Demande de virement de ${amount.toStringAsFixed(0)} FCFA pour $clientName. Veuillez traiter sous 3 jours.';
          priority = 'high';
          break;
        case 'withdrawal':
          title = 'Nouvelle demande de retrait';
          message = 'Demande de retrait de ${amount.toStringAsFixed(0)} FCFA de $clientName. Veuillez générer le QR code.';
          priority = 'high';
          break;
      }

      if (title.isNotEmpty) {
        await _databaseService.addNotification(AppNotification(
          id: const Uuid().v4(),
          userAccount: merchantAccount,
          title: title,
          message: message,
          type: requestType,
          relatedId: requestId,
          relatedType: requestType,
          priority: priority,
          createdAt: DateTime.now(),
        ));
      }

    } catch (e) {
      print('❌ Erreur notification assignation marchand: $e');
    }
  }

  Future<void> sendStatusUpdateNotification({
    required String userAccount,
    required String requestType,
    required String status,
    required double amount,
    required String requestId,
    String? additionalMessage,
  }) async {
    try {
      String title = '';
      String message = '';
      String priority = 'normal';

      switch (status) {
        case 'processing':
          title = 'Demande en traitement';
          message = 'Votre demande de ${amount.toStringAsFixed(0)} FCFA est maintenant en cours de traitement.';
          break;
        case 'completed':
          title = 'Demande terminée !';
          message = 'Votre demande de ${amount.toStringAsFixed(0)} FCFA a été traitée avec succès.';
          priority = 'high';
          break;
        case 'rejected':
          title = 'Demande rejetée';
          message = 'Votre demande de ${amount.toStringAsFixed(0)} FCFA a été rejetée.${additionalMessage != null ? ' Motif: $additionalMessage' : ''}';
          priority = 'high';
          break;
        case 'cancelled':
          title = 'Demande annulée';
          message = 'Votre demande de ${amount.toStringAsFixed(0)} FCFA a été annulée.';
          break;
      }

      if (title.isNotEmpty) {
        await _databaseService.addNotification(AppNotification(
          id: const Uuid().v4(),
          userAccount: userAccount,
          title: title,
          message: message,
          type: requestType,
          relatedId: requestId,
          relatedType: requestType,
          priority: priority,
          createdAt: DateTime.now(),
        ));
      }

    } catch (e) {
      print('❌ Erreur notification mise à jour statut: $e');
    }
  }

  
}

// =====================================================
// VALIDATION SERVICE (NOUVEAU)
// =====================================================

class ValidationService {
  static bool isValidAmount(double amount) {
    return amount > 0 && amount <= 1000000; // Maximum 1M FCFA
  }

  static bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  static bool isValidPhone(String phone) {
    return RegExp(r'^\+?[1-9]\d{1,14}$').hasMatch(phone.replaceAll(RegExp(r'[\s-]'), ''));
  }

  static bool isValidBankAccount(String bankAccount) {
    return bankAccount.isNotEmpty && bankAccount.length >= 10;
  }

  static String? validateCashRequest({
    required double amount,
    required String requestType,
    required double userBalance,
    bool canExceedBalance = false,
  }) {
    if (!isValidAmount(amount)) {
      return 'Montant invalide. Doit être entre 1 et 1,000,000 FCFA.';
    }

    if (requestType == 'withdrawal' && !canExceedBalance && amount > userBalance) {
      return 'Solde insuffisant. Solde actuel: ${userBalance.toStringAsFixed(0)} FCFA.';
    }

    return null; // Validation réussie
  }

  static String? validateThirdPartyPayment({
    required String beneficiaryName,
    required double amount,
    required String description,
    required double userBalance,
  }) {
    if (beneficiaryName.trim().isEmpty) {
      return 'Nom du bénéficiaire requis.';
    }

    if (!isValidAmount(amount)) {
      return 'Montant invalide.';
    }

    if (description.trim().isEmpty) {
      return 'Description du paiement requise.';
    }

    if (amount > userBalance) {
      return 'Solde insuffisant.';
    }

    return null; // Validation réussie
  }

  static String? validateBankTransfer({
    required String bankName,
    required String bankAccountNumber,
    required String accountHolderName,
    required double amount,
    required double userBalance,
  }) {
    if (bankName.trim().isEmpty) {
      return 'Nom de la banque requis.';
    }

    if (!isValidBankAccount(bankAccountNumber)) {
      return 'Numéro de compte bancaire invalide.';
    }

    if (accountHolderName.trim().isEmpty) {
      return 'Nom du titulaire du compte requis.';
    }

    if (!isValidAmount(amount)) {
      return 'Montant invalide.';
    }

    final totalAmount = amount + 500; // Frais de virement
    if (totalAmount > userBalance) {
      return 'Solde insuffisant (frais de 500 FCFA inclus).';
    }

    return null; // Validation réussie
  }
}

// =====================================================
// ERROR HANDLER SERVICE (NOUVEAU)
// =====================================================

class ErrorHandlerService {
  static String getReadableError(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('network') || errorString.contains('connection')) {
      return 'Problème de connexion internet. Vérifiez votre connexion.';
    }

    if (errorString.contains('timeout')) {
      return 'Délai d\'attente dépassé. Veuillez réessayer.';
    }

    if (errorString.contains('invalid credentials') || errorString.contains('email ou mot de passe')) {
      return 'Email ou mot de passe incorrect.';
    }

    if (errorString.contains('email already exists') || errorString.contains('déjà utilisé')) {
      return 'Cet email est déjà utilisé. Essayez de vous connecter.';
    }

    if (errorString.contains('insufficient funds') || errorString.contains('solde insuffisant')) {
      return 'Solde insuffisant pour effectuer cette opération.';
    }

    if (errorString.contains('merchant not found') || errorString.contains('marchand non trouvé')) {
      return 'Aucun marchand disponible pour traiter cette demande.';
    }

    if (errorString.contains('qr expired') || errorString.contains('expiré')) {
      return 'Le QR code a expiré. Veuillez générer un nouveau code.';
    }

    if (errorString.contains('already processed') || errorString.contains('déjà traité')) {
      return 'Cette transaction a déjà été traitée.';
    }

    // Erreur générique pour les cas non prévus
    return 'Une erreur inattendue s\'est produite. Veuillez réessayer.';
  }

  static void logError(String operation, dynamic error, {Map<String, dynamic>? context}) {
    print('❌ Erreur [$operation]: $error');
    if (context != null) {
      print('   Contexte: $context');
    }
    
    // Ici vous pourriez envoyer l'erreur à un service de monitoring
    // comme Sentry, Firebase Crashlytics, etc.
  }


  
}