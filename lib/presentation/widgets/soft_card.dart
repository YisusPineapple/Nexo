import 'package:flutter/material.dart';

import '../theme/nexo_tokens.dart';

/// A universal card widget that applies Nexo's "Warm & Soft" design tokens
/// without per-item [AnimationController] or [AnimatedContainer] overhead.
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
    final effectiveColor = widgetColorOrDefault(theme);
    final radius = BorderRadius.circular(borderRadius);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: effectiveColor,
        borderRadius: radius,
        boxShadow: isActive
            ? NexoTokens.activeShadow(context)
            : NexoTokens.softShadow(context),
        border: isActive
            ? Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 1.5,
              )
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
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

  Color widgetColorOrDefault(ThemeData theme) =>
      color ?? theme.colorScheme.surface;
}
