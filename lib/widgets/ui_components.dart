import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Modern card component with consistent styling
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.gradient = false,
    this.bordered = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool gradient;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    late BoxDecoration decoration;

    if (gradient) {
      decoration = AppColors.gradientCardDecoration();
    } else if (bordered) {
      decoration = AppColors.borderDecoration();
    } else {
      decoration = AppColors.cardDecoration();
    }

    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 12),
      padding: padding ?? const EdgeInsets.all(16),
      decoration: decoration,
      child: child,
    );
  }
}

/// Elevated feature tile with icon and label
class FeatureTile extends StatefulWidget {
  const FeatureTile({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.size = 140,
    this.gradient = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final bool gradient;
  final Widget? badge;

  @override
  State<FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<FeatureTile> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        ScaleTransition(
          scale: _scaleAnimation,
          child: GestureDetector(
            onTapDown: (_) {
              setState(() => _isPressed = true);
              _animController.forward();
            },
            onTapUp: (_) {
              setState(() => _isPressed = false);
              _animController.reverse();
              widget.onTap?.call();
            },
            onTapCancel: () {
              setState(() => _isPressed = false);
              _animController.reverse();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                gradient: widget.gradient
                    ? AppColors.appGradient
                    : LinearGradient(
                        colors: [
                          Colors.white,
                          Colors.grey[50]!,
                        ],
                      ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: widget.gradient
                      ? Colors.white.withOpacity(0.3)
                      : AppColors.primary.withOpacity(0.15),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _isPressed
                        ? (widget.gradient ? AppColors.primary.withOpacity(0.4) : Colors.black.withOpacity(0.15))
                        : (widget.gradient ? AppColors.primary.withOpacity(0.3) : Colors.black.withOpacity(0.08)),
                    blurRadius: _isPressed ? 15 : 12,
                    offset: Offset(0, _isPressed ? 4 : 8),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      gradient: widget.gradient
                          ? LinearGradient(
                              colors: [
                                Colors.white.withOpacity(0.3),
                                Colors.white.withOpacity(0.2),
                              ],
                            )
                          : LinearGradient(
                              colors: [
                                theme.colorScheme.primary.withOpacity(0.15),
                                theme.colorScheme.primary.withOpacity(0.08),
                              ],
                            ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        if (widget.gradient)
                          BoxShadow(
                            color: Colors.white.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      widget.icon,
                      size: 32,
                      color: widget.gradient ? Colors.white : theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: (widget.gradient
                                ? theme.textTheme.titleSmall?.copyWith(color: Colors.white)
                                : theme.textTheme.titleSmall?.copyWith(color: Colors.black87))
                            ?.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.badge != null)
          Positioned(
            top: -8,
            right: -8,
            child: widget.badge!,
          ),
      ],
    );
  }
}

/// Modern brand logo component
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.size = 40,
    this.showWordmark = true,
    this.wordmarkSize = 20,
  });

  final double size;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: AppColors.appGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.favorite,
          color: Colors.white,
          size: size * 0.55,
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 12),
        Text(
          'Heartfelt',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// Emotion badge component
class EmotionBadge extends StatelessWidget {
  const EmotionBadge({
    super.key,
    required this.emotion,
    required this.confidence,
    this.size = EmotionBadgeSize.medium,
  });

  final String emotion;
  final double confidence;
  final EmotionBadgeSize size;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.getEmotionColor(emotion);
    final confPercent = (confidence * 100).toStringAsFixed(0);

    final (iconSize, badgeSize, fontSize) = switch (size) {
      EmotionBadgeSize.small => (20.0, 60.0, 12.0),
      EmotionBadgeSize.medium => (24.0, 80.0, 14.0),
      EmotionBadgeSize.large => (32.0, 100.0, 16.0),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: badgeSize,
          height: badgeSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withOpacity(0.15),
            border: Border.all(color: color.withOpacity(0.3), width: 2),
          ),
          child: Icon(
            _emotionIcon(emotion),
            size: iconSize,
            color: color,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          emotion,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
        ),
        Text(
          '$confPercent%',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }

  IconData _emotionIcon(String emotion) {
    return switch (emotion.toLowerCase()) {
      'happy' => Icons.sentiment_very_satisfied,
      'sad' => Icons.sentiment_very_dissatisfied,
      'angry' => Icons.sentiment_very_dissatisfied,
      'neutral' => Icons.sentiment_neutral,
      'surprise' => Icons.sentiment_satisfied,
      'fear' => Icons.warning_rounded,
      'disgust' => Icons.mood_bad,
      _ => Icons.help_outline,
    };
  }
}

enum EmotionBadgeSize { small, medium, large }

/// Gradient button with modern styling
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient,
    this.fullWidth = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Gradient? gradient;
  final bool fullWidth;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient ?? AppColors.appGradient,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.5),
            blurRadius: 16,
            offset: const Offset(0, 6),
            spreadRadius: 2,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: loading ? null : onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Row(
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.white.withOpacity(0.9),
                      ),
                    ),
                  )
                else if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 22),
                  const SizedBox(width: 10),
                ],
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Modern header with navigation
class AppHeader extends StatelessWidget {
  const AppHeader({
    super.key,
    this.title,
    this.subtitle,
    this.action,
    this.actionIcon,
    this.onActionPressed,
    this.backButton = false,
    this.gradient = false,
  });

  final String? title;
  final String? subtitle;
  final String? action;
  final IconData? actionIcon;
  final VoidCallback? onActionPressed;
  final bool backButton;
  final bool gradient;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          if (backButton)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded),
                color: gradient ? Colors.white : AppColors.textPrimary,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: gradient ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: gradient ? Colors.white.withOpacity(0.8) : AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (action != null || actionIcon != null)
            TextButton.icon(
              onPressed: onActionPressed,
              icon: Icon(
                actionIcon ?? Icons.more_vert,
                color: gradient ? Colors.white : AppColors.textPrimary,
              ),
              label: Text(
                action ?? '',
                style: TextStyle(
                  color: gradient ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );

    if (!gradient) return content;

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.appGradient,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: content,
    );
  }
}

/// Stats card for displaying metrics
class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.color,
    this.trend,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? color;
  final String? trend; // e.g., "+12%"

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accentColor = color ?? AppColors.primary;

    return Container(
      decoration: AppColors.cardDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (icon != null)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: accentColor),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Text(
                  unit!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          if (trend != null) ...[
            const SizedBox(height: 8),
            Text(
              trend!,
              style: theme.textTheme.labelSmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
