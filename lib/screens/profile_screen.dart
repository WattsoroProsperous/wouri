import 'dart:async';

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/services/database_service.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class ProfileScreen extends StatefulWidget {
  final User user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Profil'),
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(AppTheme.spacingXs),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: AppTheme.shadowSm,
            ),
            child: Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary, size: 20),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            _buildProfileHeader(isTablet),
            SizedBox(height: AppTheme.spacingLg),
            _buildAccountInfo(isTablet),

            // Section spéciale pour les merchants
            if (widget.user.isTrustedCompany) ...[
              SizedBox(height: AppTheme.spacingLg),
              _buildAdminCodeSection(context, isTablet),
            ],

            SizedBox(height: AppTheme.spacingLg),
            _buildLogoutButton(isTablet),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(bool isTablet) {
    return GlassCard(
      child: Column(
        children: [
          Container(
            width: isTablet ? 100 : 80,
            height: isTablet ? 100 : 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark]),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              boxShadow: AppTheme.shadowMd,
            ),
            child: Icon(
              widget.user.isTrustedCompany ? Icons.business_rounded : Icons.person_rounded,
              size: isTablet ? 50 : 40,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            widget.user.name,
            style: TextStyle(fontSize: isTablet ? 24 : 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingXs),
          Text(
            widget.user.isTrustedCompany ? '🏢 Merchant Certifié' : '👤 Utilisateur',
            style: TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w600),
          ),
          SizedBox(height: AppTheme.spacingSm),
          Text(
            widget.user.email ?? 'Non définie',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountInfo(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informations du compte',
            style: TextStyle(fontSize: isTablet ? 20 : 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          SizedBox(height: AppTheme.spacingMd),
          _buildInfoRow('Numéro de compte', widget.user.accountNumber, isMonospace: true),
          _buildInfoRow('Solde actuel', '${widget.user.balance.toStringAsFixed(0)} FCFA'),
          _buildInfoRow('Zone', widget.user.location),
          _buildInfoRow('Type de compte', widget.user.isTrustedCompany ? 'Merchant' : 'Particulier'),
          _buildInfoRow('Membre depuis', _formatDate(widget.user.createdAt)),
        ],
      ),
    );
  }

  Widget _buildAdminCodeSection(BuildContext context, bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingXs),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.warning.withOpacity(0.2), AppColors.warning.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.security_rounded, color: AppColors.warning, size: 20),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Code Admin',
                style: TextStyle(
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: AppTheme.spacingMd),
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.warning.withOpacity(0.05),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppColors.warning.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.warning, size: 16),
                    SizedBox(width: AppTheme.spacingXs),
                    Text(
                      'Code requis pour valider les retraits',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
                SizedBox(height: AppTheme.spacingXs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Code actuel:', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        '●●●●', // Masquer le code
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                          letterSpacing: 4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(height: AppTheme.spacingMd),
          AnimatedButton(
            text: 'Modifier le code admin',
            icon: Icons.edit_rounded,
            onPressed: () => _showChangeAdminCodeDialog(context),
            backgroundColor: AppColors.warning,
            width: double.infinity,
          ),
        ],
      ),
    );
  }

  // ⭐ MÉTHODE DE DÉCONNEXION SIMPLIFIÉE (backup)
  Widget _buildLogoutButton(bool isTablet) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        return AnimatedButton(
          text: 'Se déconnecter',
          icon: Icons.logout_rounded,
          onPressed: authProvider.isLoading ? null : () => _showLogoutDialog(context),
          backgroundColor: AppColors.error,
          width: double.infinity,
          isLoading: authProvider.isLoading,
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isMonospace = false}) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingSm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
                fontFamily: isMonospace ? 'monospace' : null,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showChangeAdminCodeDialog(BuildContext context) {
    final currentCodeController = TextEditingController();
    final newCodeController = TextEditingController();
    final confirmCodeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
          child: Container(
            padding: EdgeInsets.all(AppTheme.spacingXl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.warning.withOpacity(0.2), AppColors.warning.withOpacity(0.1)],
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Icon(Icons.security_rounded, size: 48, color: AppColors.warning),
                ),
                SizedBox(height: AppTheme.spacingMd),
                Text(
                  'Modifier le Code Admin',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                ),
                SizedBox(height: AppTheme.spacingLg),

                // Code actuel
                TextField(
                  controller: currentCodeController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Code actuel',
                    prefixIcon: Icon(Icons.lock_outline, color: AppColors.warning),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    counterText: '',
                  ),
                ),
                SizedBox(height: AppTheme.spacingMd),

                // Nouveau code
                TextField(
                  controller: newCodeController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Nouveau code (4 chiffres)',
                    prefixIcon: Icon(Icons.lock, color: AppColors.success),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    counterText: '',
                  ),
                ),
                SizedBox(height: AppTheme.spacingMd),

                // Confirmation
                TextField(
                  controller: confirmCodeController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    labelText: 'Confirmer le nouveau code',
                    prefixIcon: Icon(Icons.lock, color: AppColors.success),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    counterText: '',
                  ),
                ),
                SizedBox(height: AppTheme.spacingXl),

                Row(
                  children: [
                    Expanded(
                      child: AnimatedButton(
                        text: 'Annuler',
                        onPressed: () {
                          currentCodeController.dispose();
                          newCodeController.dispose();
                          confirmCodeController.dispose();
                          Navigator.pop(context);
                        },
                        backgroundColor: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: AnimatedButton(
                        text: 'Modifier',
                        onPressed: () => _changeAdminCode(
                          context,
                          currentCodeController.text,
                          newCodeController.text,
                          confirmCodeController.text,
                          currentCodeController,
                          newCodeController,
                          confirmCodeController,
                        ),
                        backgroundColor: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ⭐ MÉTHODE CORRIGÉE : Compatible avec le nouveau AuthProvider asynchrone
  Future<void> _changeAdminCode(
    BuildContext context,
    String currentCode,
    String newCode,
    String confirmCode,
    TextEditingController currentController,
    TextEditingController newController,
    TextEditingController confirmController,
  ) async {
    try {
      // Vérifications préliminaires
      if (currentCode.isEmpty || newCode.isEmpty || confirmCode.isEmpty) {
        _showErrorSnackBar('Veuillez remplir tous les champs');
        return;
      }

      if (newCode != confirmCode) {
        _showErrorSnackBar('Les nouveaux codes ne correspondent pas');
        return;
      }

      if (newCode.length != 4 || !RegExp(r'^[0-9]+$').hasMatch(newCode)) {
        _showErrorSnackBar('Le nouveau code doit contenir exactement 4 chiffres');
        return;
      }

      final authProvider = context.read<AuthProvider>();

      // ⭐ CORRECTION : Récupérer le service de manière asynchrone
      DatabaseService? databaseService;
      try {
        databaseService = await authProvider.databaseService;
      } catch (e) {
        if (kDebugMode) {
          print('❌ Erreur récupération databaseService: $e');
        }
        _showErrorSnackBar('Service non disponible. Veuillez patienter et réessayer.');
        return;
      }

      // Vérifier le code actuel
      String? correctCurrentCode;
      try {
        correctCurrentCode = await databaseService.getAdminCode(widget.user.accountNumber);
      } catch (e) {
        if (kDebugMode) {
          print('❌ Erreur getAdminCode: $e');
        }
        _showErrorSnackBar('Erreur lors de la vérification du code actuel');
        return;
      }

      if (currentCode != correctCurrentCode) {
        _showErrorSnackBar('Code actuel incorrect');
        return;
      }

      // Mettre à jour le code
      bool success = false;
      try {
        success = await databaseService.updateAdminCode(widget.user.accountNumber, newCode);
      } catch (e) {
        if (kDebugMode) {
          print('❌ Erreur updateAdminCode: $e');
        }
        _showErrorSnackBar('Erreur lors de la mise à jour du code');
        return;
      }

      if (success) {
        // Nettoyer les controllers
        currentController.dispose();
        newController.dispose();
        confirmController.dispose();

        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                SizedBox(width: AppTheme.spacingSm),
                Text('Code admin modifié avec succès'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
            margin: EdgeInsets.all(AppTheme.spacingMd),
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        _showErrorSnackBar('Erreur lors de la modification du code');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur _changeAdminCode: $e');
      }
      _showErrorSnackBar('Une erreur inattendue s\'est produite');
    }
  }

  // ⭐ MÉTHODE DE DÉCONNEXION CORRIGÉE
  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      // ⭐ AJOUT : Empêcher la fermeture accidentelle pendant la déconnexion
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        backgroundColor: AppColors.surface,
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.logout_rounded, size: 64, color: AppColors.error),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Se déconnecter',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Êtes-vous sûr de vouloir vous déconnecter ?',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingLg),
              Row(
                children: [
                  Expanded(
                    child: Consumer<AuthProvider>(
                      builder: (context, authProvider, child) {
                        return AnimatedButton(
                          text: 'Annuler',
                          onPressed: authProvider.isLoading ? null : () => Navigator.pop(context),
                          backgroundColor: AppColors.textSecondary,
                        );
                      },
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: Consumer<AuthProvider>(
                      builder: (context, authProvider, child) {
                        return AnimatedButton(
                          text: 'Déconnexion',
                          onPressed: authProvider.isLoading ? null : () => _performLogout(context),
                          backgroundColor: AppColors.error,
                          isLoading: authProvider.isLoading,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
// ⭐ NOUVELLE MÉTHODE : Gestion sécurisée de la déconnexion
  Future<void> _performLogout(BuildContext context) async {
    final authProvider = context.read<AuthProvider>();
    
    try {
      if (kDebugMode) {
        print('🚪 Début du processus de déconnexion...');
      }

      // ⭐ ÉTAPE 1 : Fermer le dialog immédiatement
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      // ⭐ ÉTAPE 2 : Afficher un indicateur de chargement global
      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => WillPopScope(
            onWillPop: () async => false, // Empêcher la fermeture
            child: Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: EdgeInsets.all(AppTheme.spacingXl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                    ),
                    SizedBox(height: AppTheme.spacingMd),
                    Text(
                      'Déconnexion en cours...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // ⭐ ÉTAPE 3 : Déconnexion avec timeout
      bool logoutSuccess = false;
      try {
        await authProvider.signOut().timeout(Duration(seconds: 10));
        logoutSuccess = true;
        if (kDebugMode) {
          print('✅ Déconnexion AuthProvider réussie');
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Erreur déconnexion normale, tentative de déconnexion forcée: $e');
        }
        
        // ⭐ FALLBACK : Déconnexion forcée si la normale échoue
        authProvider.forceSignOut(); // Méthode qu'on a ajoutée à AuthProvider
        logoutSuccess = true;
      }

      // ⭐ ÉTAPE 4 : Navigation sécurisée
      if (context.mounted && logoutSuccess) {
        // Fermer le dialog de loading
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        
        // Attendre un peu pour que l'UI se stabilise
        await Future.delayed(Duration(milliseconds: 100));
        
        if (context.mounted) {
          // Navigation avec nettoyage complet de la pile
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/login', 
            (route) => false,
          );
          
          if (kDebugMode) {
            print('✅ Navigation vers login réussie');
          }
        }
      }

    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur critique lors de la déconnexion: $e');
      }
      
      // ⭐ GESTION D'ERREUR ULTIME : Navigation forcée même en cas d'erreur
      if (context.mounted) {
        // Fermer tous les dialogs possibles
        while (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        
        // Forcer la déconnexion et la navigation
        authProvider.forceSignOut();
        
        // Navigation d'urgence
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/login',
          (route) => false,
        );
        
        // Afficher un message d'erreur
        Future.delayed(Duration(milliseconds: 500), () {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Déconnexion terminée avec des erreurs'),
                backgroundColor: AppColors.warning,
              ),
            );
          }
        });
      }
    }
  }

// ⭐ NOUVELLE MÉTHODE : Déconnexion forcée spécifique aux marchands
Future<void> _forceLogoutForMerchant(AuthProvider authProvider) async {
  if (kDebugMode) {
    print('🔧 Déconnexion forcée pour marchand');
  }
  
  try {
    // Essayer d'accéder au DatabaseService et le nettoyer si possible
    try {
      final dbService = await authProvider.databaseService;
      // Nettoyer les connexions spécifiques aux marchands si nécessaire
      if (kDebugMode) {
        print('🗄️ Service base de données accessible pour nettoyage');
      }
    } catch (dbError) {
      if (kDebugMode) {
        print('⚠️ Impossible d\'accéder au DatabaseService: $dbError');
      }
    }
    
    // Forcer la réinitialisation de l'état d'authentification
    // Note: Cette partie dépend de l'implémentation interne d'AuthProvider
    // Il faudrait ajouter une méthode forceReset() dans AuthProvider
    
  } catch (e) {
    if (kDebugMode) {
      print('❌ Erreur déconnexion forcée: $e');
    }
    rethrow;
  }
}

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 20),
            SizedBox(width: AppTheme.spacingSm),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: EdgeInsets.all(AppTheme.spacingMd),
        duration: Duration(seconds: 3),
      ),
    );
  }
}
