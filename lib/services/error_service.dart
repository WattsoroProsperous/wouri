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