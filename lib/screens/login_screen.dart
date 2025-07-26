import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/animated_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_providers.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> 
    with TickerProviderStateMixin {
  
  // Controllers pour la connexion
  final _loginEmailController = TextEditingController();
  final _loginPasswordController = TextEditingController();
  
  // Controllers pour l'inscription
  final _signupEmailController = TextEditingController();
  final _signupPasswordController = TextEditingController();
  final _signupConfirmPasswordController = TextEditingController();
  final _signupNameController = TextEditingController();
  final _signupLocationController = TextEditingController();
  final _signupPhoneController = TextEditingController();
  
  late AnimationController _animationController;
  late AnimationController _switchController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _switchAnimation;
  
  bool _isSignUpMode = false; // false = connexion, true = inscription
  bool _isUserAccount = true; // true = utilisateur, false = marchand
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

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
    _animationController.dispose();
    _switchController.dispose();
    _loginEmailController.dispose();
    _loginPasswordController.dispose();
    _signupEmailController.dispose();
    _signupPasswordController.dispose();
    _signupConfirmPasswordController.dispose();
    _signupNameController.dispose();
    _signupLocationController.dispose();
    _signupPhoneController.dispose();
    super.dispose();
  }

  void _switchMode(bool isSignUp) {
    if (_isSignUpMode != isSignUp) {
      setState(() {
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
    
    if (_loginEmailController.text.isEmpty || _loginPasswordController.text.isEmpty) {
      _showErrorSnackBar('Veuillez remplir tous les champs');
      return;
    }

    authProvider.clearError();
    
    final success = await authProvider.signIn(
      _loginEmailController.text.trim(),
      _loginPasswordController.text,
    );

    if (!success && authProvider.errorMessage != null) {
      _showErrorSnackBar(authProvider.errorMessage!);
    }
  }

  void _signUp() async {
    final authProvider = context.read<AuthProvider>();
    
    // Validation des champs
    if (_signupEmailController.text.isEmpty || 
        _signupPasswordController.text.isEmpty ||
        _signupNameController.text.isEmpty ||
        _signupLocationController.text.isEmpty) {
      _showErrorSnackBar('Veuillez remplir tous les champs obligatoires');
      return;
    }

    if (_signupPasswordController.text.length < 6) {
      _showErrorSnackBar('Le mot de passe doit contenir au moins 6 caractères');
      return;
    }

    if (_signupPasswordController.text != _signupConfirmPasswordController.text) {
      _showErrorSnackBar('Les mots de passe ne correspondent pas');
      return;
    }

    if (!_isValidEmail(_signupEmailController.text)) {
      _showErrorSnackBar('Format d\'email invalide');
      return;
    }

    authProvider.clearError();
    
    final success = await authProvider.signUp(
      email: _signupEmailController.text.trim(),
      password: _signupPasswordController.text,
      name: _signupNameController.text.trim(),
      location: _signupLocationController.text.trim(),
      isTrustedCompany: !_isUserAccount,
      phone: _signupPhoneController.text.trim().isEmpty ? null : _signupPhoneController.text.trim(),
    );

    if (success) {
      _showSuccessSnackBar(
        _isUserAccount 
          ? 'Compte utilisateur créé avec succès' 
          : 'Compte marchand créé avec succès'
      );
    } else if (authProvider.errorMessage != null) {
      _showErrorSnackBar(authProvider.errorMessage!);
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  void _showErrorSnackBar(String message) {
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

  Widget _buildLoginForm(bool isTablet) {
    return Consumer<AuthProvider>(
      key: const ValueKey('login'),
      builder: (context, authProvider, child) {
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
              'Connectez-vous à votre compte',
              style: TextStyle(
                fontSize: isTablet ? 15 : 14,
                color: const Color(0xFF718096),
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            _buildTextField(
              controller: _loginEmailController,
              label: 'Adresse email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              isTablet: isTablet,
            ),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _loginPasswordController,
              label: 'Mot de passe',
              icon: Icons.lock_outline,
              obscureText: true,
              isTablet: isTablet,
            ),
            const SizedBox(height: 32),
            AnimatedButton(
              text: 'Se connecter',
              onPressed: authProvider.isLoading ? null : _login,
              isLoading: authProvider.isLoading,
              width: double.infinity,
              height: isTablet ? 56 : 52,
              backgroundColor: AppColors.primary,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSignUpForm(bool isTablet) {
    return Consumer<AuthProvider>(
      key: const ValueKey('signup'),
      builder: (context, authProvider, child) {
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
            _buildTextField(
              controller: _signupEmailController,
              label: 'Adresse email *',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              isTablet: isTablet,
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
              controller: _signupPhoneController,
              label: 'Téléphone',
              icon: Icons.phone_outlined,
              keyboardType: TextInputType.phone,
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
                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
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
                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
              ),
            ),
            const SizedBox(height: 32),
            AnimatedButton(
              text: _isUserAccount ? 'Créer un compte utilisateur' : 'Créer un compte marchand',
              onPressed: authProvider.isLoading ? null : _signUp,
              isLoading: authProvider.isLoading,
              width: double.infinity,
              height: isTablet ? 56 : 52,
              backgroundColor: _isUserAccount ? AppColors.primary : AppColors.amber,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE9D8FD)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outlined,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Les champs marqués d\'un * sont obligatoires',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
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
                () => setState(() => _isUserAccount = true),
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
                () => setState(() => _isUserAccount = false),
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
}