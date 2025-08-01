import 'package:cash_management_app/utils/app_constants.dart';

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
    // Validation du nom du bénéficiaire
    if (beneficiaryName.trim().isEmpty) {
      return 'Le nom du bénéficiaire est requis';
    }
    if (beneficiaryName.trim().length < 2) {
      return 'Le nom du bénéficiaire doit contenir au moins 2 caractères';
    }

    // Validation du montant
    if (amount <= 0) {
      return 'Le montant doit être supérieur à 0';
    }
    if (amount > AppConstants.maxTransactionAmount) {
      return 'Le montant ne peut pas dépasser ${AppConstants.maxTransactionAmount.toStringAsFixed(0)} FCFA';
    }

    // Note: Pour les paiements tiers, on ne vérifie pas le solde ici car 
    // le débit se fait seulement quand le merchant commence le traitement

    // Validation de la description
    if (description.trim().isEmpty) {
      return 'La description est requise';
    }
    if (description.trim().length < 10) {
      return 'La description doit contenir au moins 10 caractères';
    }

    return null; // Validation réussie
  }

  
}