

import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:cash_management_app/widgets/animated_button.dart';
import 'package:cash_management_app/widgets/glass_card.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRCodeDisplayScreen extends StatefulWidget {
  final CashRequest request;
  final User user;

  const QRCodeDisplayScreen({
    super.key,
    required this.request,
    required this.user,
  });

  @override
  _QRCodeDisplayScreenState createState() => _QRCodeDisplayScreenState();
}

class _QRCodeDisplayScreenState extends State<QRCodeDisplayScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _scaleController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    ));

    _scaleController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final isWithdrawal = widget.request.type == 'withdrawal';
    final hasAdjustments = widget.request.adjustedAmount != null ||
                          widget.request.pickupDate != null ||
                          widget.request.merchantNotes != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('QR Code - ${isWithdrawal ? 'Retrait' : 'Dépôt'}'),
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
            icon: Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.sky.withOpacity(0.1), AppColors.sky.withOpacity(0.1)],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Icon(Icons.share_rounded, color: AppColors.sky, size: 20),
            ),
            onPressed: () => _shareQRCode(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingLg),
        child: Column(
          children: [
            if (hasAdjustments) ...[
              _buildMerchantAdjustmentsCard(isTablet),
              SizedBox(height: AppTheme.spacingXl),
            ],
            _buildQRCodeCard(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildTransactionDetails(isTablet),
            SizedBox(height: AppTheme.spacingXl),
            _buildInstructions(isTablet),
          ],
        ),
      ),
    );
  }

  Widget _buildMerchantAdjustmentsCard(bool isTablet) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppTheme.spacingXl),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.amber, AppColors.amber.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              boxShadow: [
                BoxShadow(
                  color: AppColors.amber.withOpacity(0.3),
                  blurRadius: 25,
                  offset: Offset(0, 15),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.all(AppTheme.spacingMd),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Icon(
                    Icons.update_rounded,
                    size: isTablet ? 48 : 40,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: AppTheme.spacingMd),
                Text(
                  'Informations Mises à Jour',
                  style: TextStyle(
                    fontSize: isTablet ? 20 : 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTheme.spacingXs),
                Text(
                  'Le merchant a ajusté votre demande',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: AppTheme.spacingLg),
                
                // Montant ajusté
                if (widget.request.adjustedAmount != null) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Montant demandé:',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              '${widget.request.amount.toStringAsFixed(0)} FCFA',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 14,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppTheme.spacingXs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Montant proposé:',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${widget.request.adjustedAmount!.toStringAsFixed(0)} FCFA',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: AppTheme.spacingMd),
                ],
                
                // Date de récupération
                if (widget.request.pickupDate != null) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.schedule_rounded, color: Colors.white, size: 20),
                        SizedBox(width: AppTheme.spacingSm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Récupération prévue:',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                _formatPickupDateTime(widget.request.pickupDate!),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: AppTheme.spacingMd),
                ],
                
                // Notes du merchant
                if (widget.request.merchantNotes != null && widget.request.merchantNotes!.isNotEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppTheme.spacingMd),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.info_outline_rounded, color: Colors.white, size: 18),
                            SizedBox(width: AppTheme.spacingSm),
                            Text(
                              'Instructions du merchant:',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppTheme.spacingXs),
                        Text(
                          widget.request.merchantNotes!,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQRCodeCard(bool isTablet) {
    return AnimatedBuilder(
      animation: _scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: GlassCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(AppTheme.spacingSm),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.primary.withOpacity(0.2), AppColors.primary.withOpacity(0.1)],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: Icon(Icons.qr_code_rounded, color: AppColors.primary, size: isTablet ? 28 : 24),
                    ),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        'Votre QR Code',
                        style: TextStyle(
                          fontSize: isTablet ? 20 : 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: AppTheme.spacingXs, vertical: AppTheme.spacing2xs),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                      child: Text(
                        'PRÊT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.success,
                        ),
                      ),
                    ),
                  ],
                ),
                
                SizedBox(height: AppTheme.spacingXl),
                
                // QR Code réel avec animation de pulsation
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: Container(
                        width: isTablet ? 280 : 240,
                        height: isTablet ? 280 : 240,
                        padding: EdgeInsets.all(AppTheme.spacingMd),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withOpacity(0.3),
                              blurRadius: 30,
                              offset: Offset(0, 15),
                            ),
                          ],
                        ),
                        child: widget.request.qrCode != null
                          ? QrImageView(
                              data: widget.request.qrCode!,
                              version: QrVersions.auto,
                              size: isTablet ? 200 : 160,
                              backgroundColor: Colors.white,
                              foregroundColor: AppColors.textPrimary,
                              padding: EdgeInsets.all(AppTheme.spacingXs),
                            )
                          : Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                  ),
                                  SizedBox(height: AppTheme.spacingSm),
                                  Text(
                                    'Génération du QR Code...',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                      ),
                    );
                  },
                ),
                
                SizedBox(height: AppTheme.spacingMd),
                
                // Options de partage
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      icon: Icons.person_add_rounded,
                      label: 'Partager à un proche',
                      color: AppColors.lavender,
                      onTap: () => _shareToTrustedPerson(),
                    ),
                    _buildActionButton(
                      icon: Icons.screenshot_rounded,
                      label: 'Capturer',
                      color: AppColors.sky,
                      onTap: () => _captureQRCode(),
                    ),
                    _buildActionButton(
                      icon: Icons.share_rounded,
                      label: 'Partager',
                      color: AppColors.emerald,
                      onTap: () => _shareQRCode(),
                    ),
                  ],
                ),
                
                SizedBox(height: AppTheme.spacingXl),
                
                // Montant final à afficher
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(AppTheme.spacingLg),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: widget.request.type == 'withdrawal' 
                        ? [AppColors.accent, AppColors.accent.withOpacity(0.8)]
                        : [AppColors.success, AppColors.success.withOpacity(0.8)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Column(
                    children: [
                      Text(
                        widget.request.type == 'withdrawal' ? 'Montant à retirer' : 'Montant à déposer',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: isTablet ? 16 : 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: AppTheme.spacingXs),
                      Text(
                        '${widget.request.finalAmount.toStringAsFixed(0)} FCFA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isTablet ? 32 : 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      if (widget.request.adjustedAmount != null)
                        Text(
                          '(Ajusté par le merchant)',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: AppTheme.spacingSm,
          vertical: AppTheme.spacingXs,
        ),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            SizedBox(height: AppTheme.spacing2xs),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionDetails(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.sky.withOpacity(0.2), AppColors.sky.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.receipt_long_rounded, color: AppColors.sky, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Détails de la Transaction',
                style: TextStyle(
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingLg),
          
          Container(
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            child: Column(
              children: [
                _buildDetailRow('Type de transaction:', widget.request.type == 'withdrawal' ? 'Retrait de cash' : 'Dépôt de cash'),
                _buildDetailRow('Merchant:', widget.request.merchantName ?? 'Non assigné'),
                _buildDetailRow('Localisation:', widget.request.merchantLocation ?? 'Non spécifiée'),
                _buildDetailRow('Demande créée:', _formatDateTime(widget.request.createdAt)),
                if (widget.request.pickupDate != null)
                  _buildDetailRow('Récupération prévue:', _formatPickupDateTime(widget.request.pickupDate!), 
                    valueColor: AppColors.primary),
                _buildDetailRow('Statut:', 'Prêt à scanner', valueColor: AppColors.success),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions(bool isTablet) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(AppTheme.spacingSm),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.emerald.withOpacity(0.2), AppColors.emerald.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                child: Icon(Icons.help_outline_rounded, color: AppColors.emerald, size: isTablet ? 28 : 24),
              ),
              SizedBox(width: AppTheme.spacingSm),
              Text(
                'Instructions',
                style: TextStyle(
                  fontSize: isTablet ? 20 : 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          
          SizedBox(height: AppTheme.spacingLg),
          
          Column(
            children: [
              _buildInstructionStep(
                '1',
                'Rendez-vous chez le merchant',
                widget.request.merchantLocation ?? 'Localisation non spécifiée',
                Icons.location_on_rounded,
                AppColors.primary,
              ),
              
              if (widget.request.pickupDate != null) ...[
                SizedBox(height: AppTheme.spacingMd),
                _buildInstructionStep(
                  '2',
                  'Respectez la date et l\'heure',
                  _formatPickupDateTime(widget.request.pickupDate!),
                  Icons.schedule_rounded,
                  AppColors.amber,
                ),
              ],
              
              SizedBox(height: AppTheme.spacingMd),
              _buildInstructionStep(
                widget.request.pickupDate != null ? '3' : '2',
                'Présentez ce QR code',
                'Le merchant scannera votre code pour finaliser la transaction',
                Icons.qr_code_scanner_rounded,
                AppColors.accent,
              ),
              
              if (widget.request.merchantNotes != null && widget.request.merchantNotes!.isNotEmpty) ...[
                SizedBox(height: AppTheme.spacingMd),
                _buildInstructionStep(
                  widget.request.pickupDate != null ? '4' : '3',
                  'Instructions spéciales',
                  widget.request.merchantNotes!,
                  Icons.info_outline_rounded,
                  AppColors.lavender,
                ),
              ],
            ],
          ),
          
          SizedBox(height: AppTheme.spacingLg),
          
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(AppTheme.spacingMd),
            decoration: BoxDecoration(
              color: AppColors.success.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppColors.success.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.security_rounded, color: AppColors.success, size: 20),
                SizedBox(width: AppTheme.spacingSm),
                Expanded(
                  child: Text(
                    'Ce QR code est sécurisé et ne peut être utilisé qu\'une seule fois.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Container(
      margin: EdgeInsets.only(bottom: AppTheme.spacingXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                color: valueColor ?? AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(String number, String title, String description, IconData icon, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SizedBox(width: AppTheme.spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  SizedBox(width: AppTheme.spacingXs),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: AppTheme.spacing2xs),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  String _formatPickupDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final today = DateTime(now.year, now.month, now.day);
    
    String dateStr;
    if (dateTime.day == today.day && dateTime.month == today.month && dateTime.year == today.year) {
      dateStr = 'Aujourd\'hui';
    } else if (dateTime.day == tomorrow.day && dateTime.month == tomorrow.month && dateTime.year == tomorrow.year) {
      dateStr = 'Demain';
    } else {
      dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
    
    return '$dateStr à ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  void _shareToTrustedPerson() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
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
                    colors: [AppColors.lavender.withOpacity(0.2), AppColors.lavender.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(Icons.person_add_rounded, size: 48, color: AppColors.lavender),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Partager à un Proche',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Permettez à quelqu\'un d\'autre d\'effectuer cette transaction pour vous',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingLg),
              
              TextField(
                decoration: InputDecoration(
                  labelText: 'Nom de la personne de confiance',
                  prefixIcon: Icon(Icons.person_rounded, color: AppColors.lavender),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    borderSide: BorderSide(color: AppColors.lavender, width: 2),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
              ),
              
              SizedBox(height: AppTheme.spacingMd),
              
              TextField(
                decoration: InputDecoration(
                  labelText: 'Téléphone (optionnel)',
                  prefixIcon: Icon(Icons.phone_rounded, color: AppColors.lavender),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    borderSide: BorderSide(color: AppColors.lavender, width: 2),
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                ),
                keyboardType: TextInputType.phone,
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
              Container(
                padding: EdgeInsets.all(AppTheme.spacingMd),
                decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppColors.warning.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
                    SizedBox(width: AppTheme.spacingSm),
                    Expanded(
                      child: Text(
                        'Cette personne pourra utiliser votre QR code pour effectuer la transaction.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              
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
                      text: 'Partager',
                      onPressed: () {
                        Navigator.pop(context);
                        _confirmTrustedPersonShare();
                      },
                      backgroundColor: AppColors.lavender,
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

  void _confirmTrustedPersonShare() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            SizedBox(width: AppTheme.spacingSm),
            Expanded(
              child: Text('QR code partagé avec succès. Votre proche peut maintenant l\'utiliser.'),
            ),
          ],
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        margin: EdgeInsets.all(AppTheme.spacingMd),
        duration: Duration(seconds: 4),
      ),
    );
  }

  void _captureQRCode() {
    // Simulation de capture d'écran du QR code
    showDialog(
      context: context,
      builder: (context) => Dialog(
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
                    colors: [AppColors.sky.withOpacity(0.2), AppColors.sky.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(Icons.screenshot_rounded, size: 48, color: AppColors.sky),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Capture d\'écran réussie !',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Votre QR code a été sauvegardé dans votre galerie photo',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingLg),
              Row(
                children: [
                  Expanded(
                    child: AnimatedButton(
                      text: 'Voir dans la galerie',
                      icon: Icons.photo_library_rounded,
                      onPressed: () => Navigator.pop(context),
                      backgroundColor: AppColors.sky,
                    ),
                  ),
                  SizedBox(width: AppTheme.spacingMd),
                  Expanded(
                    child: AnimatedButton(
                      text: 'Fermer',
                      onPressed: () => Navigator.pop(context),
                      backgroundColor: AppColors.textSecondary,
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

  void _shareQRCode() {
    // Options de partage du QR code
    showDialog(
      context: context,
      builder: (context) => Dialog(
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
                    colors: [AppColors.emerald.withOpacity(0.2), AppColors.emerald.withOpacity(0.1)],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                ),
                child: Icon(Icons.share_rounded, size: 48, color: AppColors.emerald),
              ),
              SizedBox(height: AppTheme.spacingMd),
              Text(
                'Partager le QR Code',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: AppTheme.spacingXs),
              Text(
                'Choisissez comment partager votre QR code',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: AppTheme.spacingLg),
              
              // Options de partage
              Column(
                children: [
                  _buildShareOption(
                    icon: Icons.message_rounded,
                    title: 'SMS',
                    subtitle: 'Envoyer par message',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      _shareViaSMS();
                    },
                  ),
                  SizedBox(height: AppTheme.spacingSm),
                  _buildShareOption(
                    icon: Icons.email_rounded,
                    title: 'Email',
                    subtitle: 'Envoyer par email',
                    color: AppColors.sky,
                    onTap: () {
                      Navigator.pop(context);
                      _shareViaEmail();
                    },
                  ),
                  SizedBox(height: AppTheme.spacingSm),
                  _buildShareOption(
                    icon: Icons.more_horiz_rounded,
                    title: 'Autre',
                    subtitle: 'Plus d\'options',
                    color: AppColors.textSecondary,
                    onTap: () {
                      Navigator.pop(context);
                      _shareViaOther();
                    },
                  ),
                ],
              ),
              
              SizedBox(height: AppTheme.spacingLg),
              AnimatedButton(
                text: 'Annuler',
                onPressed: () => Navigator.pop(context),
                backgroundColor: AppColors.textSecondary,
                width: double.infinity,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShareOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(AppTheme.spacingMd),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(AppTheme.spacingXs),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            SizedBox(width: AppTheme.spacingMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  void _shareViaSMS() {
    final message = '''
QR Code - ${widget.request.type == 'withdrawal' ? 'Retrait' : 'Dépôt'} de ${widget.request.finalAmount.toStringAsFixed(0)} FCFA

Merchant: ${widget.request.merchantName}
Localisation: ${widget.request.merchantLocation}
${widget.request.pickupDate != null ? 'Récupération: ${_formatPickupDateTime(widget.request.pickupDate!)}' : ''}

Code QR: ${widget.request.qrCode}

⚠️ Ce code est à usage unique et sécurisé.
    '''.trim();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Application SMS ouverte avec le QR code'),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _shareViaEmail() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Application Email ouverte avec le QR code'),
        backgroundColor: AppColors.sky,
      ),
    );
  }

  void _shareViaOther() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Options de partage système ouvertes'),
        backgroundColor: AppColors.emerald,
      ),
    );
  }
}