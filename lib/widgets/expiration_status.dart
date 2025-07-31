import 'package:flutter/material.dart';
import 'package:cash_management_app/models/data_model.dart';
import 'package:cash_management_app/utils/app_theme.dart';

class ExpirationStatusWidget extends StatelessWidget {
  final CashRequest request;
  final bool showDetails;

  const ExpirationStatusWidget({
    super.key,
    required this.request,
    this.showDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    if (request.qrExpiresAt == null) {
      return SizedBox.shrink();
    }

    final now = DateTime.now();
    final expiresAt = request.qrExpiresAt!;
    final timeRemaining = expiresAt.difference(now);
    final isExpired = timeRemaining.isNegative;
    final isExpiringSoon = timeRemaining.inHours < 2 && !isExpired;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    if (isExpired) {
      statusColor = AppColors.error;
      statusText = 'Expiré';
      statusIcon = Icons.error_outline;
    } else if (isExpiringSoon) {
      statusColor = AppColors.warning;
      statusText = 'Expire bientôt';
      statusIcon = Icons.warning_outlined;
    } else {
      statusColor = AppColors.success;
      statusText = 'Valide';
      statusIcon = Icons.check_circle_outline;
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppTheme.spacingXs,
        vertical: AppTheme.spacing2xs,
      ),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(color: statusColor.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, color: statusColor, size: 12),
          SizedBox(width: AppTheme.spacing2xs),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
          if (showDetails && !isExpired) ...[
            Text(
              ' (${_formatTimeRemaining(timeRemaining)})',
              style: TextStyle(
                fontSize: 9,
                color: statusColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTimeRemaining(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h${duration.inMinutes.remainder(60)}m';
    } else {
      return '${duration.inMinutes}m';
    }
  }
}