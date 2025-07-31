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