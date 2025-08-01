class AppConstants {
  // Version de l'application
  static const String appVersion = '2.0.0';
  static const String databaseVersion = '2.0';
  
  // Limites financières
  static const double maxTransactionAmount = 1000000.0; // 1M FCFA
  static const double minTransactionAmount = 100.0; // 100 FCFA
  static const double defaultWithdrawalFee = 0.0;
  static const double defaultBankTransferFee = 500.0;
  static const double defaultThirdPartyPaymentFee = 0.0;
  
  // Durées et délais
  static const Duration qrCodeValidityDuration = Duration(minutes: 30);
  static const Duration sessionValidityDuration = Duration(days: 30);
  static const Duration processingDeadlineDuration = Duration(days: 3);
  static const Duration notificationDisplayDuration = Duration(seconds: 5);
  static const Duration authTokenRefreshInterval = Duration(hours: 12);
  static const int bankTransferProcessingDays = 3;
  static const int thirdPartyPaymentProcessingDays = 3;
  //static const int qrCodeExpirationMinutes = 15;
  static const int requestCancellationTimeoutHours = 24;
  
  // Distances (en kilomètres)
  static const List<double> merchantSearchRadii = [2.0, 5.0, 10.0, 25.0, 50.0];
  static const double maxMerchantDistance = 100.0;
  static const double preferredMerchantDistance = 10.0;
  
  // Seuils de capacité financière
  static const double withdrawalCapacityRatio = 1.05; // 105% du montant demandé
  static const double depositCapacityRatio = 0.15; // 15% du montant demandé
  static const double merchantMinimumBalance = 1000.0; // 1000 FCFA minimum
  
  // Codes de statut
  static const List<String> validCashRequestStatuses = [
    'pending',
    'matched', 
    'qr_generated',
    'validated',
    'completed',
    'cancelled',
    'rejected'
  ];
  
  static const List<String> thirdPartyPaymentStatuses = [
    'pending',
    'assigned',
    'processing',
    'completed',
    'rejected',
    'cancelled'
  ];
  
  static const List<String> bankTransferStatuses = [
    'pending',
    'assigned',
    'processing',
    'completed',
    'rejected',
    'cancelled'
  ];
  
  // Types de paiement tiers
  static const Map<String, String> paymentTypes = {
    'utility': 'Facture (Eau, Électricité, Internet)',
    'education': 'Frais scolaires / Formation',
    'healthcare': 'Frais médicaux / Pharmacie',
    'shopping': 'Achat en ligne / E-commerce',
    'service': 'Service professionnel',
    'other': 'Autre paiement',
  };
  
  static const List<String> validTransactionStatuses = [
    'pending',
    'completed',
    'failed',
    'cancelled'
  ];
  
  // Types de transactions
  static const List<String> validTransactionTypes = [
    'cash_deposit',
    'cash_withdrawal',
    'third_party_payment',
    'bank_transfer',
    'internal_transfer',
    'fee'
  ];
  
  // Priorités de notification
  static const List<String> validNotificationPriorities = [
    'low',
    'normal',
    'high',
    'urgent'
  ];
  
  // Messages par défaut
  static const String defaultErrorMessage = 'Une erreur inattendue s\'est produite.';
  static const String defaultSuccessMessage = 'Opération réussie.';
  static const String noInternetMessage = 'Vérifiez votre connexion internet.';
  static const String serverErrorMessage = 'Erreur serveur. Réessayez plus tard.';
  static const int apiSuccessCode = 200;
  static const int apiErrorCode = 400;
  static const int apiUnauthorizedCode = 401;
  static const int apiNotFoundCode = 404;
  static const int apiServerErrorCode = 500;
  // Paramètres de l'interface utilisateur
  static const int maxRecentTransactions = 50;
  static const int maxNotificationsToShow = 100;
  static const int itemsPerPage = 20;
  static const Duration animationDuration = Duration(milliseconds: 300);
  static const Duration debounceDelay = Duration(milliseconds: 500);
  
  // Paramètres de sécurité
  static const int maxLoginAttempts = 5;
  static const Duration loginCooldownDuration = Duration(minutes: 15);
  static const int passwordMinLength = 6;
  static const int adminCodeLength = 4;
  static const int verificationCodeLength = 6;
  
  // Formats et patterns
  static const String phonePattern = r'^\+?[1-9]\d{1,14}$';
  static const String emailPattern = r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$';
  static const String accountNumberPattern = r'^[A-Z]{3}\d{9,12}$';
  static const String qrCodePrefix = 'CMA_';
  
  // Clés de stockage local
  static const String storageKeyPrefix = 'cash_management_v2_';
  static const String userPreferencesKey = '${storageKeyPrefix}user_prefs';
  static const String themePreferencesKey = '${storageKeyPrefix}theme';
  static const String languagePreferencesKey = '${storageKeyPrefix}language';
  static const String notificationPreferencesKey = '${storageKeyPrefix}notifications';
  
 // Configurations géographiques
  static const double defaultSearchRadiusKm = 10.0;
  static const double maxSearchRadiusKm = 50.0;
  static const List<String> ivoirianCities = [
    'Abidjan',
    'Bouaké',
    'Daloa',
    'Yamoussoukro',
    'Korhogo',
    'San-Pédro',
    'Man',
    'Divo',
    'Gagnoa',
    'Abengourou',
    'Agnibilékrou',
    'Bondoukou',
    'Grand-Bassam',
    'Sassandra',
    'Séguéla',
    'Odienné',
    'Danané',
    'Issia',
    'Soubré',
    'Tabou',
    'Cocody',
    'Plateau',
    'Adjamé',
    'Yopougon',
    'Marcory',
    'Treichville',
    'Koumassi',
    'Port-Bouët',
    'Abobo',
    'Anyama',
  ];
  
  // URLs et endpoints (à adapter selon votre configuration)
  static const String baseApiUrl = 'https://your-supabase-url.supabase.co';
  static const String supportEmail = 'support@cashmanagement.ci';
  static const String supportPhone = '+225 07 00 00 00 00';
  
  // Versions et configurations app
  static const String minSupportedApiVersion = '1.0';
  static const bool enableDebugLogs = true; // À désactiver en production
  static const bool enableAnalytics = false; // À configurer selon besoins
  
  // Méthodes utilitaires
  static String formatCurrency(double amount) {
    return '${amount.toStringAsFixed(0)} FCFA';
  }
  
  static String getPaymentTypeLabel(String paymentType) {
    return paymentTypes[paymentType] ?? 'Type inconnu';
  }
  
  static bool isValidAmount(double amount) {
    return amount >= minTransactionAmount && amount <= maxTransactionAmount;
  }
  
  static bool isValidPhoneNumber(String phone) {
    final regex = RegExp(phonePattern);
    return regex.hasMatch(phone.trim());
  }
  
  static bool isValidEmail(String email) {
    final regex = RegExp(emailPattern);
    return regex.hasMatch(email.trim());
  }
  
  static Duration getProcessingDeadline() {
    return Duration(days: thirdPartyPaymentProcessingDays);
  }
  
}

// =====================================================
// CONFIGURATION DES FONCTIONNALITÉS
// =====================================================

class FeatureConfig {
  // Fonctionnalités activées/désactivées
  static const bool enableRealTimeUpdates = true;
  static const bool enablePushNotifications = true;
  static const bool enableBiometricAuth = true;
  static const bool enableOfflineMode = false;
  static const bool enableAnalytics = true;
  static const bool enableErrorReporting = true;
  
  // Fonctionnalités expérimentales
  static const bool enableExperimentalFeatures = false;
  static const bool enableBetaQRScanner = false;
  static const bool enableAdvancedAnalytics = false;
  
  // Paramètres de performance
  static const bool enableImageOptimization = true;
  static const bool enableDatabaseCaching = true;
  static const bool enableNetworkOptimization = true;
  
  // Debug et développement
  static const bool enableDebugMode = false; // À désactiver en production
  static const bool enableVerboseLogging = false;
  static const bool enablePerformanceMonitoring = true;
}

// =====================================================
// CONFIGURATION DES MESSAGES
// =====================================================

class AppMessages {
  // Messages de succès
  static const Map<String, String> successMessages = {
    'login': 'Connexion réussie !',
    'signup': 'Compte créé avec succès !',
    'logout': 'Déconnexion réussie.',
    'cash_request_created': 'Demande créée avec succès !',
    'transaction_completed': 'Transaction effectuée avec succès !',
    'qr_generated': 'QR code généré avec succès !',
    'profile_updated': 'Profil mis à jour avec succès !',
    'contact_added': 'Contact ajouté avec succès !',
  };
  
  // Messages d'erreur
  static const Map<String, String> errorMessages = {
    'invalid_credentials': 'Email ou mot de passe incorrect.',
    'email_already_exists': 'Cet email est déjà utilisé.',
    'insufficient_funds': 'Solde insuffisant.',
    'merchant_not_found': 'Aucun marchand disponible.',
    'qr_expired': 'Le QR code a expiré.',
    'transaction_failed': 'Échec de la transaction.',
    'network_error': 'Problème de connexion internet.',
    'server_error': 'Erreur serveur. Réessayez plus tard.',
    'invalid_amount': 'Montant invalide.',
    'invalid_email': 'Format d\'email invalide.',
    'invalid_phone': 'Numéro de téléphone invalide.',
    'account_disabled': 'Compte désactivé.',
    'session_expired': 'Session expirée. Reconnectez-vous.',
  };
  
  // Messages d'information
  static const Map<String, String> infoMessages = {
    'profile_incomplete': 'Complétez votre profil pour une meilleure expérience.',
    'qr_scan_instructions': 'Scannez le QR code pour valider la transaction.',
    'waiting_merchant': 'En attente de validation par le marchand.',
    'processing_request': 'Traitement en cours...',
    'backup_recommended': 'Sauvegardez vos informations importantes.',
  };
  
  // Messages de confirmation
  static const Map<String, String> confirmationMessages = {
    'logout_confirm': 'Êtes-vous sûr de vouloir vous déconnecter ?',
    'cancel_request_confirm': 'Êtes-vous sûr de vouloir annuler cette demande ?',
    'delete_contact_confirm': 'Êtes-vous sûr de vouloir supprimer ce contact ?',
    'transaction_confirm': 'Confirmez-vous cette transaction ?',
  };
}

// =====================================================
// CONFIGURATION DES COULEURS ET THÈMES
// =====================================================

class AppThemeConfig {
  // Couleurs principales
  static const Map<String, int> primaryColors = {
    'primary': 0xFF2563EB,      // Bleu
    'success': 0xFF10B981,      // Vert
    'warning': 0xFFF59E0B,      // Orange
    'error': 0xFFEF4444,        // Rouge
    'info': 0xFF3B82F6,         // Bleu clair
  };
  
  // Couleurs de surface
  static const Map<String, int> surfaceColors = {
    'background': 0xFFF8FAFC,   // Gris très clair
    'surface': 0xFFFFFFFF,      // Blanc
    'surfaceVariant': 0xFFF1F5F9, // Gris clair
  };
  
  // Couleurs de texte
  static const Map<String, int> textColors = {
    'textPrimary': 0xFF1E293B,   // Gris foncé
    'textSecondary': 0xFF64748B, // Gris moyen
    'textDisabled': 0xFF94A3B8,  // Gris clair
  };
  
  // Paramètres de bordure et ombre
  static const double defaultBorderRadius = 12.0;
  static const double cardElevation = 4.0;
  static const double buttonElevation = 2.0;
}

// =====================================================
// CONFIGURATION DES ANIMATIONS
// =====================================================

class AnimationConfig {
  // Durées d'animation
  static const Duration fastAnimation = Duration(milliseconds: 150);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 500);
  
  // Courbes d'animation
  static const String defaultCurve = 'easeInOut';
  static const String bounceCurve = 'bounceInOut';
  static const String elasticCurve = 'elasticInOut';
  
  // Paramètres de transition
  static const Duration pageTransitionDuration = Duration(milliseconds: 250);
  static const Duration dialogTransitionDuration = Duration(milliseconds: 200);
  static const Duration snackBarDuration = Duration(seconds: 4);
}

// =====================================================
// UTILITAIRES DE CONFIGURATION
// =====================================================

class ConfigUtils {
  static bool get isDebugMode {
    return FeatureConfig.enableDebugMode;
  }
  
  static bool get isProduction {
    return !FeatureConfig.enableDebugMode;
  }
  
  static String getVersionString() {
    return 'v${AppConstants.appVersion}';
  }
  
  static String getFullVersionString() {
    return 'Cash Management ${AppConstants.appVersion} (DB ${AppConstants.databaseVersion})';
  }
  
  static Duration getQRValidityDuration() {
    return AppConstants.qrCodeValidityDuration;
  }
  
  static double getMaxTransactionAmount() {
    return AppConstants.maxTransactionAmount;
  }
  
  static List<double> getMerchantSearchRadii() {
    return AppConstants.merchantSearchRadii;
  }
  
  static bool isValidAmount(double amount) {
    return amount >= AppConstants.minTransactionAmount && 
           amount <= AppConstants.maxTransactionAmount;
  }
  
  static bool isValidStatus(String status, String type) {
    switch (type) {
      case 'cash_request':
        return AppConstants.validCashRequestStatuses.contains(status);
      case 'third_party_payment':
        return AppConstants.thirdPartyPaymentStatuses.contains(status);
      case 'bank_transfer':
        return AppConstants.bankTransferStatuses.contains(status);
      case 'transaction':
        return AppConstants.validTransactionStatuses.contains(status);
      default:
        return false;
    }
  }
  
  static String getErrorMessage(String errorCode) {
    return AppMessages.errorMessages[errorCode] ?? AppConstants.defaultErrorMessage;
  }
  
  static String getSuccessMessage(String operationType) {
    return AppMessages.successMessages[operationType] ?? AppConstants.defaultSuccessMessage;
  }
}

// =====================================================
// CONFIGURATION ENVIRONNEMENT
// =====================================================

enum Environment { development, staging, production }

class EnvironmentConfig {
  static const Environment currentEnvironment = Environment.development; // À changer selon l'environnement
  
  static String get environmentName {
    switch (currentEnvironment) {
      case Environment.development:
        return 'Development';
      case Environment.staging:
        return 'Staging';
      case Environment.production:
        return 'Production';
    }
  }
  
  static bool get isDevelopment => currentEnvironment == Environment.development;
  static bool get isStaging => currentEnvironment == Environment.staging;
  static bool get isProduction => currentEnvironment == Environment.production;
  
  static String get supabaseUrl {
    switch (currentEnvironment) {
      case Environment.development:
        return 'YOUR_DEV_SUPABASE_URL';
      case Environment.staging:
        return 'YOUR_STAGING_SUPABASE_URL';
      case Environment.production:
        return 'YOUR_PROD_SUPABASE_URL';
    }
  }
  
  static String get supabaseKey {
    switch (currentEnvironment) {
      case Environment.development:
        return 'YOUR_DEV_SUPABASE_KEY';
      case Environment.staging:
        return 'YOUR_STAGING_SUPABASE_KEY';
      case Environment.production:
        return 'YOUR_PROD_SUPABASE_KEY';
    }
  }
  
  static Map<String, dynamic> get config {
    return {
      'environment': environmentName,
      'debug_mode': FeatureConfig.enableDebugMode,
      'app_version': AppConstants.appVersion,
      'database_version': AppConstants.databaseVersion,
      'features': {
        'realtime_updates': FeatureConfig.enableRealTimeUpdates,
        'push_notifications': FeatureConfig.enablePushNotifications,
        'biometric_auth': FeatureConfig.enableBiometricAuth,
        'analytics': FeatureConfig.enableAnalytics,
      },
    };
  }
}