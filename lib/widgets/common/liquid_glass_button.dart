import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mendaki/core/theme/app_theme.dart';

/// Tombol bergaya Liquid Glass yang dapat digunakan secara global di seluruh aplikasi.
class LiquidGlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isLoading;
  final bool expanded;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final double fontSize;
  final FontWeight? fontWeight;
  final double iconSize;
  final Key? buttonKey;

  const LiquidGlassButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.isPrimary = true,
    this.isLoading = false,
    this.expanded = true,
    this.borderRadius = 14,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.fontSize = 14,
    this.fontWeight,
    this.iconSize = 18,
    this.buttonKey,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(borderRadius);
    final isDisabled = isLoading || onTap == null;
    final foregroundColor = isPrimary ? colors.onPrimary : colors.primary;
    final effectiveWeight =
        fontWeight ?? (isPrimary ? FontWeight.w700 : FontWeight.w600);

    final gradientColors = isPrimary
        ? [
            colors.primaryAction.withValues(alpha: isDisabled ? 0.60 : 0.92),
            colors.primaryActionMid.withValues(alpha: isDisabled ? 0.56 : 0.86),
            colors.primaryAction.withValues(alpha: isDisabled ? 0.62 : 0.95),
          ]
        : colors.isDark
            ? [
                const Color(0xFF1F2D28).withValues(alpha: isDisabled ? 0.65 : 0.90),
                const Color(0xFF15201C).withValues(alpha: isDisabled ? 0.55 : 0.78),
                const Color(0xFF1A2722).withValues(alpha: isDisabled ? 0.62 : 0.86),
              ]
            : [
                Colors.white.withValues(alpha: isDisabled ? 0.65 : 0.90),
                Colors.white.withValues(alpha: isDisabled ? 0.50 : 0.70),
                Colors.white.withValues(alpha: isDisabled ? 0.60 : 0.84),
              ];

    return Container(
      width: expanded ? double.infinity : null,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: colors.isDark
                  ? (isPrimary ? 0.30 : 0.22)
                  : (isPrimary ? 0.10 : 0.06),
            ),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
          if (isPrimary)
            BoxShadow(
              color: colors.primaryAction.withValues(alpha: 0.22),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
                stops: const [0.0, 0.5, 1.0],
              ),
              borderRadius: radius,
              border: Border.all(
                color: isPrimary
                    ? Colors.white.withValues(alpha: colors.isDark ? 0.20 : 0.35)
                    : colors.primary.withValues(alpha: colors.isDark ? 0.35 : 0.28),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: buttonKey,
                onTap: isLoading ? null : onTap,
                borderRadius: radius,
                splashColor: (isPrimary ? Colors.white : colors.primary)
                    .withValues(alpha: 0.15),
                highlightColor: (isPrimary ? Colors.white : colors.primary)
                    .withValues(alpha: 0.08),
                child: Padding(
                  padding: padding,
                  child: Row(
                    mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isLoading)
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foregroundColor,
                          ),
                        )
                      else ...[
                        if (icon != null) ...[
                          Icon(icon, size: iconSize, color: foregroundColor),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: fontSize,
                            fontWeight: effectiveWeight,
                            color: foregroundColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

