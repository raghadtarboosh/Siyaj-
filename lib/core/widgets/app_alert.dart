import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';

enum AppAlertType { success, warning, error, info }

class AppAlert extends StatelessWidget {
  const AppAlert({
    super.key,
    required this.message,
    this.type = AppAlertType.info,
    this.title,
    this.icon,
  });

  final String message;
  final String? title;
  final AppAlertType type;
  final IconData? icon;

  Color get _color {
    switch (type) {
      case AppAlertType.success:
        return AppColors.success;
      case AppAlertType.warning:
        return AppColors.warning;
      case AppAlertType.error:
        return AppColors.error;
      case AppAlertType.info:
        return AppColors.primaryDark;
    }
  }

  IconData get _icon {
    if (icon != null) return icon!;

    switch (type) {
      case AppAlertType.success:
        return Icons.check_circle_outline;
      case AppAlertType.warning:
        return Icons.warning_amber_outlined;
      case AppAlertType.error:
        return Icons.error_outline;
      case AppAlertType.info:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: _color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(_icon, color: _color, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: TextStyle(
                      color: _color,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                ],
                Text(
                  message,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
