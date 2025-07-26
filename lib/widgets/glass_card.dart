// lib/widgets/glass_card.dart
import 'package:cash_management_app/utils/app_theme.dart';
import 'package:flutter/material.dart';


class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final double? borderRadius;
  final Color? backgroundColor;
  final bool hasBorder;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.backgroundColor,
    this.hasBorder = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding ?? EdgeInsets.all(AppTheme.spacingLg),
        decoration: BoxDecoration(
          color: backgroundColor ?? AppColors.surface,
          borderRadius: BorderRadius.circular(borderRadius ?? AppTheme.radiusLg),
          border: hasBorder ? Border.all(
            color: AppColors.textTertiary.withOpacity(0.1),
            width: 1,
          ) : null,
          boxShadow: AppTheme.shadowMd,
        ),
        child: child,
      ),
    );
  }
}
