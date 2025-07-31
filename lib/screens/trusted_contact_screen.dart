import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../providers/app_providers.dart';
import '../services/validation_service.dart';
import '../widgets/animated_button.dart';
import '../widgets/glass_card.dart';

class TrustedContactsScreen extends StatefulWidget {
  final User user;

  const TrustedContactsScreen({
    super.key,
    required this.user,
  });

  @override
  _TrustedContactsScreenState createState() => _TrustedContactsScreenState();
}

class _TrustedContactsScreenState extends State<TrustedContactsScreen> {
  final Uuid _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrustedContactsProvider>().loadTrustedContacts(widget.user.accountNumber);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Personnes de confiance'),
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
        actions: [
          IconButton(
            onPressed: _showAddContactDialog,
            icon: Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: AppTheme.shadowSm,
              ),
              child: Icon(Icons.add_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildHeaderCard(),
          Expanded(
            child: Consumer<TrustedContactsProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  );
                }

                if (provider.errorMessage != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_rounded, size: 64, color: AppColors.error),
                        SizedBox(height: AppTheme.spacingMd),
                        Text(
                          'Erreur de chargement',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: AppTheme.spacingSm),
                        Text(
                          provider.errorMessage!,
                          style: TextStyle(color: AppColors.textSecondary),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: AppTheme.spacingLg),
                        AnimatedButton(
                          text: 'Réessayer',
                          onPressed: () => provider.loadTrustedContacts(widget.user.accountNumber),
                          backgroundColor: AppColors.primary,
                        ),
                      ],
                    ),
                  );
                }

                if (provider.contacts.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildContactsList(provider.contacts);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      margin: EdgeInsets.all(AppTheme.spacingLg),
      padding: EdgeInsets.all(AppTheme.spacingLg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary.withOpacity(0.1), AppColors.primary.withOpacity(0.05)],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_rounded,
            size: 48,
            color: AppColors.primary,
          ),
          SizedBox(height: AppTheme.spacingMd),
          Text(
            'Partage de QR Codes',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: AppTheme.spacingSm),
          Text(
            'Ajoutez des personnes de confiance pour qu\'elles puissent effectuer des dépôts ou retraits en votre nom avec vos QR codes.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(AppTheme.spacingXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingXl),
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_add_rounded,
                size: 64,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: AppTheme.spacingXl),
            Text(
              'Aucune personne de confiance',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: AppTheme.spacingSm),
            Text(
              'Ajoutez des personnes de confiance pour qu\'elles puissent vous aider avec vos transactions.',
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: AppTheme.spacingXl),
            AnimatedButton(
              text: 'Ajouter une personne',
              onPressed: _showAddContactDialog,
              backgroundColor: AppColors.primary,
              icon: Icons.add_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactsList(List<TrustedContact> contacts) {
    return ListView.builder(
      padding: EdgeInsets.all(AppTheme.spacingLg),
      itemCount: contacts.length,
      itemBuilder: (context, index) {
        final contact = contacts[index];
        return _buildContactCard(contact);
      },
    );
  }

  Widget _buildContactCard(TrustedContact contact) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingMd),
      child: GlassCard(
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingMd),
              decoration: BoxDecoration(
                color: contact.isVerified 
                    ? AppColors.success.withOpacity(0.1)
                    : AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(
                contact.isVerified ? Icons.verified_user_rounded : Icons.pending_rounded,
                color: contact.isVerified ? AppColors.success : AppColors.warning,
                size: 24,
              ),
            ),
            
            SizedBox(width: AppTheme.spacingMd),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact.contactName,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    contact.phoneNumber,
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      fontFamily: 'monospace',
                    ),
                  ),
                  SizedBox(height: AppTheme.spacing2xs),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingXs,
                      vertical: AppTheme.spacing2xs,
                    ),
                    decoration: BoxDecoration(
                      color: contact.isVerified 
                          ? AppColors.success.withOpacity(0.1)
                          : AppColors.warning.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                    child: Text(
                      contact.isVerified ? 'Vérifié' : 'En attente de vérification',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: contact.isVerified ? AppColors.success : AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            PopupMenuButton<String>(
              onSelected: (value) => _handleContactAction(value, contact),
              itemBuilder: (context) => [
                if (!contact.isVerified)
                  PopupMenuItem(
                    value: 'verify',
                    child: Row(
                      children: [
                        Icon(Icons.verified_rounded, size: 16, color: AppColors.success),
                        SizedBox(width: AppTheme.spacingXs),
                        Text('Vérifier'),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_rounded, size: 16, color: AppColors.primary),
                      SizedBox(width: AppTheme.spacingXs),
                      Text('Modifier'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_rounded, size: 16, color: AppColors.error),
                      SizedBox(width: AppTheme.spacingXs),
                      Text('Supprimer'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _handleContactAction(String action, TrustedContact contact) {
    switch (action) {
      case 'verify':
        _showVerificationDialog(contact);
        break;
      case 'edit':
        _showEditContactDialog(contact);
        break;
      case 'delete':
        _showDeleteConfirmationDialog(contact);
        break;
    }
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ajouter une personne de confiance',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: AppTheme.spacingLg),
                
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nom requis';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: AppTheme.spacingMd),
                
                TextFormField(
                  controller: phoneController,
                  decoration: InputDecoration(
                    labelText: 'Numéro de téléphone',
                    prefixIcon: Icon(Icons.phone_rounded, color: AppColors.primary),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Numéro de téléphone requis';
                    }
                    if (!ValidationService.isValidPhone(value)) {
                      return 'Numéro de téléphone invalide';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: AppTheme.spacingXl),
                
                Row(
                  children: [
                    Expanded(
                      child: AnimatedButton(
                        text: 'Annuler',
                        onPressed: () => Navigator.pop(context),
                        backgroundColor: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: Consumer<TrustedContactsProvider>(
                        builder: (context, provider, child) {
                          return AnimatedButton(
                            text: 'Ajouter',
                            onPressed: provider.isLoading ? null : () async {
                              if (formKey.currentState!.validate()) {
                                final contact = TrustedContact(
                                  id: _uuid.v4(),
                                  userAccount: widget.user.accountNumber,
                                  contactName: nameController.text.trim(),
                                  phoneNumber: phoneController.text.trim(),
                                  isVerified: false,
                                  createdAt: DateTime.now(),
                                  updatedAt: DateTime.now(),
                                );

                                final success = await provider.addTrustedContact(contact);
                                if (success) {
                                  Navigator.pop(context);
                                  _showSuccessSnackBar('Personne de confiance ajoutée');
                                } else {
                                  _showErrorSnackBar('Erreur lors de l\'ajout');
                                }
                              }
                            },
                            isLoading: provider.isLoading,
                            backgroundColor: AppColors.primary,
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
      ),
    );
  }

  void _showEditContactDialog(TrustedContact contact) {
    final nameController = TextEditingController(text: contact.contactName);
    final phoneController = TextEditingController(text: contact.phoneNumber);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        ),
        child: Container(
          padding: EdgeInsets.all(AppTheme.spacingXl),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Modifier la personne de confiance',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: AppTheme.spacingLg),
                
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_rounded, color: AppColors.primary),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nom requis';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: AppTheme.spacingMd),
                
                TextFormField(
                  controller: phoneController,
                  decoration: InputDecoration(
                    labelText: 'Numéro de téléphone',
                    prefixIcon: Icon(Icons.phone_rounded, color: AppColors.primary),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Numéro de téléphone requis';
                    }
                    if (!ValidationService.isValidPhone(value)) {
                      return 'Numéro de téléphone invalide';
                    }
                    return null;
                  },
                ),
                
                SizedBox(height: AppTheme.spacingXl),
                
                Row(
                  children: [
                    Expanded(
                      child: AnimatedButton(
                        text: 'Annuler',
                        onPressed: () => Navigator.pop(context),
                        backgroundColor: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(width: AppTheme.spacingMd),
                    Expanded(
                      child: AnimatedButton(
                        text: 'Modifier',
                        onPressed: () {
                          if (formKey.currentState!.validate()) {
                            // Ici vous pouvez implémenter la logique de modification
                            Navigator.pop(context);
                            _showSuccessSnackBar('Personne de confiance modifiée');
                          }
                        },
                        backgroundColor: AppColors.primary,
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

  void _showVerificationDialog(TrustedContact contact) {
    // Ici vous pouvez implémenter la logique de vérification SMS
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Vérification'),
        content: Text('Un SMS de vérification sera envoyé à ${contact.phoneNumber}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('SMS de vérification envoyé');
            },
            child: Text('Envoyer SMS'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmationDialog(TrustedContact contact) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer'),
        content: Text('Êtes-vous sûr de vouloir supprimer ${contact.contactName} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showSuccessSnackBar('Personne de confiance supprimée');
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}