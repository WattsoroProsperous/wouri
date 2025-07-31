import 'dart:async'; // ⭐ AJOUT : Pour Timer

import 'package:cash_management_app/providers/auth_provider.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/utils/phone_utils.dart';
import 'package:cash_management_app/widgets/animated_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> 
    with TickerProviderStateMixin {
  
  // Controllers pour la connexion
  final _loginPhoneController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  
  // Controllers pour l'inscription
  final _signupPhoneController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupConfirmPasswordController = TextEditingController();
  final _signupNameController = TextEditingController();
  final _signupLocationController = TextEditingController();
  final _signupEmailController = TextEditingController(); // Optionnel
  
  late AnimationController _animationController;
  late AnimationController _switchController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _switchAnimation;
  
  bool _isSignUpMode = false; // false = connexion, true = inscription
  bool _isUserAccount = true; // true = utilisateur, false = marchand
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  
  // ⭐ NOUVEAU : Sélection de pays
  String _selectedCountryCode = '+225'; // Côte d'Ivoire par défaut
  bool _showCountrySelector = false;
  bool _isCheckingService = false;

  // ⭐ CORRECTION : Timer pour nettoyer les opérations async
  Timer? _retryTimer;
  bool _isDisposed = false; // ⭐ CORRECTION : Flag pour éviter setState après dispose

  @override
  void initState() {
    super.initState();
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _switchController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController, 
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.4), 
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController, 
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _switchAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _switchController, curve: Curves.easeInOut),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    // ⭐ CORRECTION : Marquer comme disposed en premier
    _isDisposed = true;
    
    // ⭐ CORRECTION : Annuler le timer de retry
    _retryTimer?.cancel();
    
    _animationController.dispose();
    _switchController.dispose();
    _loginPhoneController.dispose();
    _loginPasswordController.dispose();
    _signupPhoneController.dispose();
    _signupPasswordController.dispose();
    _signupConfirmPasswordController.dispose();
    _signupNameController.dispose();
    _signupLocationController.dispose();
    _signupEmailController.dispose();
    super.dispose();
  }

  // ⭐ CORRECTION : Méthode helper pour setState sécurisé
  void _safeSetState(VoidCallback fn) {
    if (!_isDisposed && mounted) {
      setState(fn);
    }
  }

  void _switchMode(bool isSignUp) {
    if (_isSignUpMode != isSignUp) {
      _safeSetState(() {
        _isSignUpMode = isSignUp;
      });
      if (isSignUp) {
        _switchController.forward();
      } else {
        _switchController.reverse();
      }
    }
  }

  void _login() async {
    final authProvider = context.read<AuthProvider>();
    
    if (_loginPhoneController.text.isEmpty || _loginPasswordController.text.isEmpty) {
      _showErrorSnackBar('Veuillez remplir tous les champs');
      return;
    }

    // Validation avec support sous-région
    final validation = UserValidatorWestAfrica.validateSignInData(
      phone: _loginPhoneController.text.trim(),
      password: _loginPasswordController.text,
      countryCode: _selectedCountryCode,
    );

    if (!validation.isValid) {
      _showErrorSnackBar(validation.errors.first);
      return;
    }

    // Normaliser le numéro de téléphone
    final phone = PhoneUtils.normalizePhoneNumber(
      _loginPhoneController.text.trim(),
      defaultCountryCode: _selectedCountryCode,
    );

    authProvider.clearError();
    
    // ⭐ CORRECTION : Vérifier disposed avant setState
    _safeSetState(() => _isCheckingService = true);
    
    try {
      final success = await authProvider.signInWithPhone(phone, _loginPasswordController.text);

      // ⭐ CORRECTION : Vérifier mounted avant continuer
      if (!mounted || _isDisposed) return;

      if (!success && authProvider.errorMessage != null) {
        if (_isInitializationError(authProvider.errorMessage!)) {
          _showInitializationErrorDialog(authProvider.errorMessage!);
        } else {
          _showErrorSnackBar(authProvider.errorMessage!);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur login: $e');
      }
      // ⭐ CORRECTION : Vérifier mounted avant afficher erreur
      if (mounted && !_isDisposed) {
        _showErrorSnackBar('Une erreur inattendue s\'est produite. Veuillez réessayer.');
      }
    } finally {
      // ⭐ CORRECTION : setState sécurisé
      _safeSetState(() => _isCheckingService = false);
    }
  }

  void _signUp() async {
    final authProvider = context.read<AuthProvider>();
    
    // Validation avec support sous-région
    final validation = UserValidatorWestAfrica.validateSignUpData(
      phone: _signupPhoneController.text.trim(),
      password: _signupPasswordController.text,
      name: _signupNameController.text.trim(),
      location: _signupLocationController.text.trim(),
      email: _signupEmailController.text.trim().isEmpty ? null : _signupEmailController.text.trim(),
      countryCode: _selectedCountryCode,
    );

    if (!validation.isValid) {
      _showErrorSnackBar(validation.errors.first);
      return;
    }

    if (_signupPasswordController.text != _signupConfirmPasswordController.text) {
      _showErrorSnackBar('Les mots de passe ne correspondent pas');
      return;
    }

    // Normaliser le numéro de téléphone
    final phone = PhoneUtils.normalizePhoneNumber(
      _signupPhoneController.text.trim(),
      defaultCountryCode: _selectedCountryCode,
    );

    authProvider.clearError();
    
    // ⭐ CORRECTION : setState sécurisé
    _safeSetState(() => _isCheckingService = true);
    
    try {
      final success = await authProvider.signUpWithPhone(
        phone: phone,
        password: _signupPasswordController.text,
        name: _signupNameController.text.trim(),
        location: _signupLocationController.text.trim(),
        isTrustedCompany: !_isUserAccount,
        email: _signupEmailController.text.trim().isEmpty ? null : _signupEmailController.text.trim(),
      );

      // ⭐ CORRECTION : Vérifier mounted avant continuer
      if (!mounted || _isDisposed) return;

      if (success) {
        _showSuccessSnackBar(
          _isUserAccount 
            ? 'Compte utilisateur créé avec succès' 
            : 'Compte marchand créé avec succès'
        );
      } else if (authProvider.errorMessage != null) {
        if (_isInitializationError(authProvider.errorMessage!)) {
          _showInitializationErrorDialog(authProvider.errorMessage!);
        } else {
          _showErrorSnackBar(authProvider.errorMessage!);
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Erreur signup: $e');
      }
      // ⭐ CORRECTION : Vérifier mounted avant afficher erreur
      if (mounted && !_isDisposed) {
        _showErrorSnackBar('Une erreur inattendue s\'est produite. Veuillez réessayer.');
      }
    } finally {
      // ⭐ CORRECTION : setState sécurisé
      _safeSetState(() => _isCheckingService = false);
    }
  }

  void _showInitializationErrorDialog(String error) {
    // ⭐ CORRECTION : Vérifier mounted avant afficher dialog
    if (!mounted || _isDisposed) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.amber.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.hourglass_empty,
                color: AppColors.amber,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Service en initialisation',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              error,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF4A5568),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: AppColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Le service se prépare. Cela ne prend généralement que quelques secondes.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4A5568),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Attendre',
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // ⭐ CORRECTION : Timer géré et vérification mounted
              _retryTimer?.cancel(); // Annuler le timer précédent
              _retryTimer = Timer(const Duration(seconds: 2), () {
                if (mounted && !_isDisposed) {
                  if (_isSignUpMode) {
                    _signUp();
                  } else {
                    _login();
                  }
                }
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Réessayer',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ⭐ CORRECTION : Vérifier mounted dans les méthodes d'erreur
  bool _isInitializationError(String error) {
    return error.contains('Service en cours d\'initialisation') ||
           error.contains('initialization timeout') ||
           error.contains('Supabase not initialized') ||
           error.contains('Service non disponible');
  }

  void _showErrorSnackBar(String message) {
    // ⭐ CORRECTION : Vérifier mounted avant afficher SnackBar
    if (!mounted || _isDisposed) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
        backgroundColor: const Color(0xFFE53E3E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        elevation: 8,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    // ⭐ CORRECTION : Vérifier mounted avant afficher SnackBar
    if (!mounted || _isDisposed) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w500))),
          ],
        ),
        backgroundColor: const Color(0xFF38A169),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        elevation: 8,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFF7FAFC),
              const Color(0xFFEDF2F7),
              Colors.white,
            ],
            stops: const [0.0, 0.6, 1.0],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTablet ? 80.0 : 24.0,
                    vertical: 40.0,
                  ),
                  child: Container(
                    constraints: BoxConstraints(maxWidth: isTablet ? 480 : double.infinity),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildHeader(isTablet),
                        const SizedBox(height: 40),
                        _buildModeSelector(isTablet),
                        const SizedBox(height: 32),
                        _buildFormContainer(isTablet),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isTablet) {
    return Column(
      children: [
        Hero(
          tag: 'app_logo',
          child: Container(
            width: isTablet ? 88 : 72,
            height: isTablet ? 88 : 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary,
                  AppColors.primary.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.account_balance_wallet_rounded,
              size: isTablet ? 44 : 36,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Cash Management',
          style: TextStyle(
            fontSize: isTablet ? 36 : 32,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF1A202C),
            letterSpacing: -1.0,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Gérez vos transactions en toute sécurité',
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            color: const Color(0xFF718096),
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🌍', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Text(
                'Sous-région Ouest Africaine',
                style: TextStyle(
                  fontSize: 11,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModeSelector(bool isTablet) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildModeButton(
              'Connexion',
              !_isSignUpMode,
              () => _switchMode(false),
              isTablet,
            ),
          ),
          Expanded(
            child: _buildModeButton(
              'Inscription',
              _isSignUpMode,
              () => _switchMode(true),
              isTablet,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton(String text, bool isSelected, VoidCallback onTap, bool isTablet) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          vertical: isTablet ? 16 : 14,
          horizontal: 16,
        ),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          boxShadow: isSelected ? [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ] : [],
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? AppColors.primary : const Color(0xFF718096),
            letterSpacing: 0.2,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildFormContainer(bool isTablet) {
    return Container(
      padding: EdgeInsets.all(isTablet ? 40 : 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        child: _isSignUpMode 
          ? _buildSignUpForm(isTablet)
          : _buildLoginForm(isTablet),
      ),
    );
  }

  // LE RESTE DES MÉTHODES UI RESTENT IDENTIQUES - Juste remplacez setState par _safeSetState
  
  Widget _buildLoginForm(bool isTablet) {
    return Consumer<AuthProvider>(
      key: const ValueKey('login'),
      builder: (context, authProvider, child) {
        final isLoading = authProvider.isLoading || _isCheckingService;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Bienvenue',
              style: TextStyle(
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A202C),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Connectez-vous avec votre numéro de téléphone',
              style: TextStyle(
                fontSize: isTablet ? 15 : 14,
                color: const Color(0xFF718096),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            
            if (_showCountrySelector) ...[
              _buildCountrySelector(isTablet),
              const SizedBox(height: 16),
            ],
            
            _buildPhoneFieldWithCountry(
              controller: _loginPhoneController,
              label: 'Numéro de téléphone',
              isTablet: isTablet,
              showCountrySelector: true,
            ),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _loginPasswordController,
              label: 'Mot de passe',
              icon: Icons.lock_outline,
              obscureText: _obscurePassword,
              isTablet: isTablet,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: const Color(0xFF718096),
                  size: 20,
                ),
                onPressed: () => _safeSetState(() => _obscurePassword = !_obscurePassword), // ⭐ CORRECTION
              ),
            ),
            const SizedBox(height: 32),
            
            AnimatedButton(
              text: _isCheckingService 
                ? 'Vérification du service...' 
                : 'Se connecter',
              onPressed: isLoading ? null : _login,
              isLoading: isLoading,
              width: double.infinity,
              height: isTablet ? 56 : 52,
              backgroundColor: AppColors.primary,
            ),
            
            if (_isCheckingService)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Préparation du service sécurisé...',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  // ⭐ CORRECTION : Remplacer tous les autres setState par _safeSetState dans les méthodes UI
  Widget _buildSignUpForm(bool isTablet) {
    return Consumer<AuthProvider>(
      key: const ValueKey('signup'),
      builder: (context, authProvider, child) {
        final isLoading = authProvider.isLoading || _isCheckingService;
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Créer un compte',
              style: TextStyle(
                fontSize: isTablet ? 24 : 20,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1A202C),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Rejoignez notre plateforme sécurisée',
              style: TextStyle(
                fontSize: isTablet ? 15 : 14,
                color: const Color(0xFF718096),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            
            _buildAccountTypeSelector(isTablet),
            const SizedBox(height: 24),
            
            _buildCountrySelector(isTablet),
            const SizedBox(height: 16),
            
            _buildPhoneFieldWithCountry(
              controller: _signupPhoneController,
              label: 'Numéro de téléphone *',
              isTablet: isTablet,
              showCountrySelector: false,
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              controller: _signupNameController,
              label: 'Nom complet *',
              icon: Icons.person_outline,
              isTablet: isTablet,
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              controller: _signupLocationController,
              label: 'Localisation *',
              icon: Icons.location_on_outlined,
              isTablet: isTablet,
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              controller: _signupEmailController,
              label: 'Email (optionnel)',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              isTablet: isTablet,
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              controller: _signupPasswordController,
              label: 'Mot de passe *',
              icon: Icons.lock_outline,
              obscureText: _obscurePassword,
              isTablet: isTablet,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: const Color(0xFF718096),
                  size: 20,
                ),
                onPressed: () => _safeSetState(() => _obscurePassword = !_obscurePassword), // ⭐ CORRECTION
              ),
            ),
            const SizedBox(height: 16),
            
            _buildTextField(
              controller: _signupConfirmPasswordController,
              label: 'Confirmer le mot de passe *',
              icon: Icons.lock_outline,
              obscureText: _obscureConfirmPassword,
              isTablet: isTablet,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: const Color(0xFF718096),
                  size: 20,
                ),
                onPressed: () => _safeSetState(() => _obscureConfirmPassword = !_obscureConfirmPassword), // ⭐ CORRECTION
              ),
            ),
            const SizedBox(height: 32),
            
            AnimatedButton(
              text: _isCheckingService 
                ? 'Vérification du service...' 
                : (_isUserAccount ? 'Créer un compte utilisateur' : 'Créer un compte marchand'),
              onPressed: isLoading ? null : _signUp,
              isLoading: isLoading,
              width: double.infinity,
              height: isTablet ? 56 : 52,
              backgroundColor: _isUserAccount ? AppColors.primary : AppColors.amber,
            ),
            
            if (_isCheckingService)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _isUserAccount ? AppColors.primary : AppColors.amber
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Préparation du service sécurisé...',
                      style: TextStyle(
                        fontSize: 11,
                        color: _isUserAccount ? AppColors.primary : AppColors.amber,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(height: 20),
            _buildInfoCard(isTablet),
          ],
        );
      },
    );
  }

  // ⭐ NOTE : Pour le reste des méthodes UI (_buildCountrySelector, _buildPhoneFieldWithCountry, etc.)
  // remplacez tous les setState() par _safeSetState() si ils existent.
  // Par exemple dans _buildCountrySelector :
  
  Widget _buildCountrySelector(bool isTablet) {
    final countries = PhoneUtils.getSupportedCountries();
    final selectedCountry = countries.firstWhere(
      (c) => c.code == _selectedCountryCode,
      orElse: () => countries.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pays',
          style: TextStyle(
            fontSize: isTablet ? 14 : 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF2D3748),
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: DropdownButton<String>(
            value: _selectedCountryCode,
            isExpanded: true,
            underline: Container(),
            items: countries.map((country) {
              return DropdownMenuItem<String>(
                value: country.code,
                child: Row(
                  children: [
                    Text(country.flag, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            country.countryName,
                            style: TextStyle(
                              fontSize: isTablet ? 14 : 13,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF2D3748),
                            ),
                          ),
                          Text(
                            '${country.code} • ${country.lengthDescription}',
                            style: TextStyle(
                              fontSize: 11,
                              color: const Color(0xFF718096),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                _safeSetState(() { // ⭐ CORRECTION
                  _selectedCountryCode = value;
                });
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPhoneFieldWithCountry({
    required TextEditingController controller,
    required String label,
    required bool isTablet,
    bool showCountrySelector = false,
  }) {
    final selectedCountry = PhoneUtils.getSupportedCountries()
        .firstWhere((c) => c.code == _selectedCountryCode);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: isTablet ? 14 : 13,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2D3748),
                letterSpacing: 0.1,
              ),
            ),
            if (showCountrySelector) ...[
              const Spacer(),
              GestureDetector(
                onTap: () => _safeSetState(() => _showCountrySelector = !_showCountrySelector), // ⭐ CORRECTION
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(selectedCountry.flag, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Icon(
                        _showCountrySelector ? Icons.expand_less : Icons.expand_more,
                        color: AppColors.primary,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
            ],
            style: TextStyle(
              fontSize: isTablet ? 15 : 14,
              color: const Color(0xFF1A202C),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
            decoration: InputDecoration(
              prefixIcon: Container(
                margin: const EdgeInsets.only(left: 4, right: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.phone_outlined,
                      color: const Color(0xFF718096),
                      size: isTablet ? 20 : 18,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(selectedCountry.flag, style: const TextStyle(fontSize: 14)),
                          const SizedBox(width: 4),
                          Text(
                            selectedCountry.code,
                            style: TextStyle(
                              fontSize: isTablet ? 12 : 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF2D3748),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              hintText: selectedCountry.example,
              hintStyle: TextStyle(
                color: const Color(0xFF718096).withOpacity(0.6),
                fontSize: isTablet ? 15 : 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE53E3E)),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: isTablet ? 18 : 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountTypeSelector(bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Type de compte',
          style: TextStyle(
            fontSize: isTablet ? 16 : 14,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1A202C),
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildAccountTypeOption(
                'Utilisateur',
                'Effectuer des retraits et dépôts',
                Icons.person_outline,
                _isUserAccount,
                () => _safeSetState(() => _isUserAccount = true), // ⭐ CORRECTION
                isTablet,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildAccountTypeOption(
                'Marchand',
                'Accepter les demandes de cash',
                Icons.business_outlined,
                !_isUserAccount,
                () => _safeSetState(() => _isUserAccount = false), // ⭐ CORRECTION
                isTablet,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAccountTypeOption(
    String title,
    String subtitle,
    IconData icon,
    bool isSelected,
    VoidCallback onTap,
    bool isTablet,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: isSelected 
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primary.withOpacity(0.08),
                  AppColors.primary.withOpacity(0.04),
                ],
              )
            : null,
          color: isSelected ? null : const Color(0xFFF7FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary.withOpacity(0.3) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected 
                  ? AppColors.primary.withOpacity(0.1) 
                  : Colors.white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected 
                    ? AppColors.primary.withOpacity(0.2) 
                    : const Color(0xFFE2E8F0),
                ),
              ),
              child: Icon(
                icon,
                color: isSelected ? AppColors.primary : const Color(0xFF718096),
                size: isTablet ? 20 : 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: isTablet ? 13 : 12,
                fontWeight: FontWeight.w600,
                color: isSelected ? AppColors.primary : const Color(0xFF2D3748),
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: isTablet ? 11 : 10,
                color: const Color(0xFF718096),
                fontWeight: FontWeight.w500,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    required bool isTablet,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isTablet ? 14 : 13,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF2D3748),
            letterSpacing: 0.1,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            keyboardType: keyboardType,
            style: TextStyle(
              fontSize: isTablet ? 15 : 14,
              color: const Color(0xFF1A202C),
              fontWeight: FontWeight.w500,
              letterSpacing: 0.2,
            ),
            decoration: InputDecoration(
              prefixIcon: Container(
                margin: const EdgeInsets.only(left: 4, right: 8),
                child: Icon(
                  icon,
                  color: const Color(0xFF718096),
                  size: isTablet ? 20 : 18,
                ),
              ),
              suffixIcon: suffixIcon,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.primary, width: 2),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFE53E3E)),
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: isTablet ? 18 : 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(bool isTablet) {
    final selectedCountry = PhoneUtils.getSupportedCountries()
        .firstWhere((c) => c.code == _selectedCountryCode);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE9D8FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Informations importantes',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '• Les champs marqués d\'un * sont obligatoires\n'
            '• Format accepté pour ${selectedCountry.countryName}: ${selectedCountry.code} ${selectedCountry.example}\n'
            '• Support de 15 pays de la sous-région ouest africaine',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.primary.withOpacity(0.8),
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}