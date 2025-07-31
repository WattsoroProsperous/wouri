// lib/widgets/glass_card.dart
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';

// =====================================================
// ENUMS POUR LES VARIANTS DE CARTES
// =====================================================

enum GlassCardVariant {
  standard,     // Carte standard
  elevated,     // Carte avec plus d'élévation
  success,      // Carte avec accent vert
  warning,      // Carte avec accent orange
  error,        // Carte avec accent rouge
  primary,      // Carte avec accent primaire
  gradient,     // Carte avec dégradé
  glassmorphic, // Effet glassmorphism avancé
}

enum GlassCardSize {
  small,    // Padding réduit
  medium,   // Padding standard
  large,    // Padding augmenté
  xl,       // Padding extra large
}

// =====================================================
// WIDGET GLASS CARD MIS À JOUR
// =====================================================

class GlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsets? padding;
  final double? borderRadius;
  final Color? backgroundColor;
  final bool hasBorder;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GlassCardVariant variant;
  final GlassCardSize size;
  final bool isEnabled;
  final bool hasHoverEffect;
  final bool hasRippleEffect;
  final String? tooltip;
  final Widget? header;
  final Widget? footer;
  final List<BoxShadow>? customShadows;
  final Gradient? customGradient;
  final double? elevation;
  final Border? customBorder;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.hasBorder = true,
    this.onTap,
    this.onLongPress,
    this.variant = GlassCardVariant.standard,
    this.size = GlassCardSize.medium,
    this.isEnabled = true,
    this.hasHoverEffect = true,
    this.hasRippleEffect = true,
    this.tooltip,
    this.header,
    this.footer,
    this.customShadows,
    this.customGradient,
    this.elevation,
    this.customBorder,
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> 
    with SingleTickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _elevationAnimation;
  
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.98,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _elevationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardContent = _buildCardContent();

    if (widget.tooltip != null) {
      return Tooltip(
        message: widget.tooltip!,
        child: cardContent,
      );
    }

    return cardContent;
  }

  Widget _buildCardContent() {
    return MouseRegion(
      onEnter: widget.hasHoverEffect ? (_) => _onHoverStart() : null,
      onExit: widget.hasHoverEffect ? (_) => _onHoverEnd() : null,
      child: GestureDetector(
        onTap: widget.isEnabled ? widget.onTap : null,
        onLongPress: widget.isEnabled ? widget.onLongPress : null,
        onTapDown: widget.hasRippleEffect ? (_) => _onPressStart() : null,
        onTapUp: widget.hasRippleEffect ? (_) => _onPressEnd() : null,
        onTapCancel: widget.hasRippleEffect ? () => _onPressEnd() : null,
        child: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: Container(
                padding: _getPadding(),
                decoration: _getDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.header != null) ...[
                      widget.header!,
                      SizedBox(height: _getSpacing()),
                    ],
                    widget.child,
                    if (widget.footer != null) ...[
                      SizedBox(height: _getSpacing()),
                      widget.footer!,
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _onHoverStart() {
    if (!widget.isEnabled) return;
    setState(() {
      _isHovered = true;
    });
  }

  void _onHoverEnd() {
    setState(() {
      _isHovered = false;
    });
  }

  void _onPressStart() {
    if (!widget.isEnabled) return;
    _animationController.forward();
    setState(() {
      _isPressed = true;
    });
  }

  void _onPressEnd() {
    _animationController.reverse();
    setState(() {
      _isPressed = false;
    });
  }

  EdgeInsets _getPadding() {
    if (widget.padding != null) return widget.padding!;

    switch (widget.size) {
      case GlassCardSize.small:
        return EdgeInsets.all(AppTheme.spacingMd);
      case GlassCardSize.medium:
        return EdgeInsets.all(AppTheme.spacingLg);
      case GlassCardSize.large:
        return EdgeInsets.all(AppTheme.spacingXl);
      case GlassCardSize.xl:
        return EdgeInsets.all(AppTheme.spacing2xl);
    }
  }

  double _getSpacing() {
    switch (widget.size) {
      case GlassCardSize.small:
        return AppTheme.spacingSm;
      case GlassCardSize.medium:
        return AppTheme.spacingMd;
      case GlassCardSize.large:
        return AppTheme.spacingLg;
      case GlassCardSize.xl:
        return AppTheme.spacingXl;
    }
  }

  BoxDecoration _getDecoration() {
    return BoxDecoration(
      color: _getBackgroundColor(),
      gradient: _getGradient(),
      borderRadius: BorderRadius.circular(_getBorderRadius()),
      border: _getBorder(),
      boxShadow: _getBoxShadows(),
    );
  }

  Color _getBackgroundColor() {
    if (widget.customGradient != null) return Colors.transparent;
    if (widget.backgroundColor != null) return widget.backgroundColor!;

    Color baseColor;
    switch (widget.variant) {
      case GlassCardVariant.success:
        baseColor = AppColors.success.withOpacity(0.05);
        break;
      case GlassCardVariant.warning:
        baseColor = AppColors.warning.withOpacity(0.05);
        break;
      case GlassCardVariant.error:
        baseColor = AppColors.error.withOpacity(0.05);
        break;
      case GlassCardVariant.primary:
        baseColor = AppColors.primary.withOpacity(0.05);
        break;
      case GlassCardVariant.glassmorphic:
        baseColor = AppColors.surface.withOpacity(0.8);
        break;
      default:
        baseColor = AppColors.surface;
    }

    if (!widget.isEnabled) {
      return baseColor.withOpacity(0.5);
    }

    if (_isHovered) {
      return Color.lerp(baseColor, Colors.white, 0.1) ?? baseColor;
    }

    return baseColor;
  }

  Gradient? _getGradient() {
    if (widget.customGradient != null) return widget.customGradient;

    switch (widget.variant) {
      case GlassCardVariant.gradient:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withOpacity(0.1),
            AppColors.surface,
            AppColors.primary.withOpacity(0.05),
          ],
        );
      case GlassCardVariant.glassmorphic:
        return LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withOpacity(0.2),
            Colors.white.withOpacity(0.1),
          ],
        );
      default:
        return null;
    }
  }

  double _getBorderRadius() {
    if (widget.borderRadius != null) return widget.borderRadius!;

    switch (widget.variant) {
      case GlassCardVariant.glassmorphic:
        return AppTheme.radius2xl;
      default:
        return AppTheme.radiusLg;
    }
  }

  Border? _getBorder() {
    if (widget.customBorder != null) return widget.customBorder;
    if (!widget.hasBorder) return null;

    Color borderColor;
    double borderWidth = 1.0;

    switch (widget.variant) {
      case GlassCardVariant.success:
        borderColor = AppColors.success.withOpacity(0.3);
        break;
      case GlassCardVariant.warning:
        borderColor = AppColors.warning.withOpacity(0.3);
        break;
      case GlassCardVariant.error:
        borderColor = AppColors.error.withOpacity(0.3);
        break;
      case GlassCardVariant.primary:
        borderColor = AppColors.primary.withOpacity(0.3);
        break;
      case GlassCardVariant.glassmorphic:
        borderColor = Colors.white.withOpacity(0.2);
        borderWidth = 1.5;
        break;
      default:
        borderColor = AppColors.textTertiary.withOpacity(0.1);
    }

    if (_isHovered && widget.isEnabled) {
      borderColor = Color.lerp(borderColor, AppColors.primary, 0.3) ?? borderColor;
    }

    return Border.all(
      color: borderColor,
      width: borderWidth,
    );
  }

  List<BoxShadow> _getBoxShadows() {
    if (widget.customShadows != null) return widget.customShadows!;

    List<BoxShadow> shadows;
    
    switch (widget.variant) {
      case GlassCardVariant.elevated:
        shadows = AppTheme.shadowLg;
        break;
      case GlassCardVariant.glassmorphic:
        shadows = [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.2),
            blurRadius: 1,
            offset: const Offset(0, 1),
            
          ),
        ];
        break;
      default:
        shadows = AppTheme.shadowMd;
    }

    if (_isHovered && widget.isEnabled) {
      return shadows.map((shadow) => BoxShadow(
        color: shadow.color,
        blurRadius: shadow.blurRadius * 1.2,
        offset: shadow.offset * 1.1,
        spreadRadius: (shadow.spreadRadius ?? 0) + 1,
      )).toList();
    }

    if (widget.elevation != null) {
      final elevationShadow = BoxShadow(
        color: Colors.black.withOpacity(0.1),
        blurRadius: widget.elevation! * 2,
        offset: Offset(0, widget.elevation!),
      );
      return [elevationShadow, ...shadows];
    }

    return shadows;
  }
}

// =====================================================
// WIDGETS SPÉCIALISÉS BASÉS SUR GLASS CARD
// =====================================================

class SuccessCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? title;
  final IconData? icon;

  const SuccessCard({
    super.key,
    required this.child,
    this.onTap,
    this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: GlassCardVariant.success,
      onTap: onTap,
      header: title != null || icon != null ? Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.success, size: 20),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Text(
              title!,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.success,
                fontSize: 14,
              ),
            ),
        ],
      ) : null,
      child: child,
    );
  }
}

class WarningCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? title;
  final IconData? icon;

  const WarningCard({
    super.key,
    required this.child,
    this.onTap,
    this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: GlassCardVariant.warning,
      onTap: onTap,
      header: title != null || icon != null ? Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.warning, size: 20),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Text(
              title!,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.warning,
                fontSize: 14,
              ),
            ),
        ],
      ) : null,
      child: child,
    );
  }
}

class ErrorCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? title;
  final IconData? icon;

  const ErrorCard({
    super.key,
    required this.child,
    this.onTap,
    this.title,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: GlassCardVariant.error,
      onTap: onTap,
      header: title != null || icon != null ? Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.error, size: 20),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Text(
              title!,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.error,
                fontSize: 14,
              ),
            ),
        ],
      ) : null,
      child: child,
    );
  }
}

class PrimaryCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? title;
  final IconData? icon;
  final Widget? action;

  const PrimaryCard({
    super.key,
    required this.child,
    this.onTap,
    this.title,
    this.icon,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: GlassCardVariant.primary,
      onTap: onTap,
      header: title != null || icon != null || action != null ? Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
          ],
          if (title != null)
            Expanded(
              child: Text(
                title!,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                  fontSize: 14,
                ),
              ),
            ),
          if (action != null) action!,
        ],
      ) : null,
      child: child,
    );
  }
}

class GlassmorphicCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;

  const GlassmorphicCard({
    super.key,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: GlassCardVariant.glassmorphic,
      onTap: onTap,
      child: child,
    );
  }
}

// =====================================================
// WIDGET POUR CARTES AVEC ACTIONS
// =====================================================

class ActionCard extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? leadingIcon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final List<ActionCardButton>? actions;
  final GlassCardVariant variant;

  const ActionCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.leadingIcon,
    this.trailing,
    this.onTap,
    this.actions,
    this.variant = GlassCardVariant.standard,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      variant: variant,
      onTap: onTap,
      header: title != null || subtitle != null || leadingIcon != null || trailing != null 
        ? Row(
            children: [
              if (leadingIcon != null) ...[
                Icon(
                  leadingIcon, 
                  color: _getVariantColor(), 
                  size: 24
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null)
                      Text(
                        title!,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ) 
        : null,
      footer: actions != null && actions!.isNotEmpty 
        ? Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: actions!.map((action) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: action,
            )).toList(),
          ) 
        : null,
      child: child,
    );
  }

  Color _getVariantColor() {
    switch (variant) {
      case GlassCardVariant.success:
        return AppColors.success;
      case GlassCardVariant.warning:
        return AppColors.warning;
      case GlassCardVariant.error:
        return AppColors.error;
      case GlassCardVariant.primary:
        return AppColors.primary;
      default:
        return AppColors.textPrimary;
    }
  }
}

class ActionCardButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool isPrimary;
  final bool isDestructive;

  const ActionCardButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isPrimary) {
      return ElevatedButton.icon(
        onPressed: onPressed,
        icon: icon != null ? Icon(icon, size: 16) : const SizedBox.shrink(),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: isDestructive ? AppColors.error : AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      );
    }

    return TextButton.icon(
      onPressed: onPressed,
      icon: icon != null ? Icon(icon, size: 16) : const SizedBox.shrink(),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: isDestructive ? AppColors.error : AppColors.primary,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
    );
  }
}