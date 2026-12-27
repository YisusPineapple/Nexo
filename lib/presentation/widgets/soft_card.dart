import 'package:flutter/material.dart';

import '../theme/nexo_tokens.dart';

/// A universal card widget that applies Nexo's "Warm & Soft" design tokens
/// using a tonal M3 surface and subtle border without per-item blur shadows
/// or [AnimationController] overhead (keeps scrolling fast on low-end GPUs).
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderRadius = NexoTokens.radiusMedium,
    this.margin = EdgeInsets.zero,
    this.padding = EdgeInsets.zero,
    this.isActive = false,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final double borderRadius;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveColor = color ?? theme.colorScheme.surface;
    final radius = BorderRadius.circular(borderRadius);
    final borderColor = isActive
        ? theme.colorScheme.primary.withValues(alpha: 0.45)
        : theme.colorScheme.outlineVariant.withValues(alpha: 0.35);

    return Padding(
      padding: margin,
      child: Material(
        color: effectiveColor,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: borderColor,
            width: isActive ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
