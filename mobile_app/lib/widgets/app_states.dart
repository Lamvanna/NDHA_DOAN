import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../config/design_tokens.dart';

/// Lightweight, single-controller shimmer placeholder that respects
/// [MediaQuery.disableAnimations] and adapts cleanly to Light & Dark mode.
class MekongShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const MekongShimmerBox({
    Key? key,
    this.width,
    required this.height,
    this.borderRadius = AppRadius.sm,
  }) : super(key: key);

  @override
  State<MekongShimmerBox> createState() => _MekongShimmerBoxState();
}

class _MekongShimmerBoxState extends State<MekongShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    final baseColor = isDark ? const Color(0xFF21382A) : const Color(0xFFECEFE9);
    final highlightColor = isDark ? const Color(0xFF2D4B39) : const Color(0xFFF7F9F5);

    if (disableAnimations) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = _controller.value * 2 - 1;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.8, -0.2),
              end: Alignment(slide + 0.8, 0.2),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.1, 0.5, 0.9],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton card matching [FoodCard] dimensions for zero layout shift.
class MekongFoodSkeletonCard extends StatelessWidget {
  final bool isHorizontal;
  final double width;

  const MekongFoodSkeletonCard({
    Key? key,
    this.isHorizontal = false,
    this.width = 136,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : const Color(0xFFE9ECE6);

    return Container(
      width: isHorizontal ? width : null,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(isHorizontal ? 14 : AppRadius.lg),
        border: Border.all(color: borderColor, width: 1),
        boxShadow: AppShadows.soft(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MekongShimmerBox(
            width: double.infinity,
            height: isHorizontal ? 86 : 114,
            borderRadius: 0,
          ),
          Expanded(
            child: Padding(
              padding: isHorizontal
                  ? const EdgeInsets.fromLTRB(8, 7, 8, 7)
                  : const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MekongShimmerBox(
                        width: isHorizontal ? 96 : 120,
                        height: isHorizontal ? 12 : 13,
                        borderRadius: AppRadius.sm,
                      ),
                      const SizedBox(height: 6),
                      MekongShimmerBox(
                        width: isHorizontal ? 68 : 84,
                        height: 10,
                        borderRadius: AppRadius.sm,
                      ),
                    ],
                  ),
                  MekongShimmerBox(
                    width: isHorizontal ? 78 : 96,
                    height: 10,
                    borderRadius: AppRadius.sm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Horizontal skeleton strip matching home screen featured/popular/khmer sections.
class MekongFoodSkeletonStrip extends StatelessWidget {
  final int itemCount;
  final double itemWidth;

  const MekongFoodSkeletonStrip({
    Key? key,
    this.itemCount = 4,
    this.itemWidth = 136,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: MekongFoodSkeletonCard(
            isHorizontal: true,
            width: itemWidth,
          ),
        );
      },
    );
  }
}

/// 2-column skeleton grid matching [FoodCatalogView] grid geometry.
class MekongFoodSkeletonGrid extends StatelessWidget {
  final int itemCount;
  final double mainAxisExtent;

  const MekongFoodSkeletonGrid({
    Key? key,
    this.itemCount = 6,
    this.mainAxisExtent = 204,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.md,
        mainAxisSpacing: AppSpacing.md,
        mainAxisExtent: mainAxisExtent,
      ),
      itemBuilder: (context, index) {
        return const MekongFoodSkeletonCard(isHorizontal: false);
      },
    );
  }
}

/// Vertical skeleton list for favorites and recognition history screens.
class MekongFoodSkeletonList extends StatelessWidget {
  final int itemCount;

  const MekongFoodSkeletonList({
    Key? key,
    this.itemCount = 5,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E4B39) : const Color(0xFFE9ECE6);

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: borderColor),
            boxShadow: AppShadows.soft(isDark),
          ),
          child: const Row(
            children: [
              MekongShimmerBox(width: 72, height: 72, borderRadius: AppRadius.md),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MekongShimmerBox(width: 150, height: 14),
                    SizedBox(height: AppSpacing.sm),
                    MekongShimmerBox(width: 110, height: 11),
                    SizedBox(height: AppSpacing.sm),
                    MekongShimmerBox(width: 80, height: 11),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Minimalist, theme-aware empty state with icon badge, title, subtitle, and optional CTA.
class MekongEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Color? iconColor;
  final Color? badgeColor;

  const MekongEmptyState({
    Key? key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.iconColor,
    this.badgeColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedText = isDark ? AppTheme.darkMuted : AppTheme.textMuted;
    final resolvedBadgeColor = badgeColor ??
        (isDark ? const Color(0xFF1E3326) : AppTheme.primaryLight);
    final resolvedIconColor = iconColor ??
        (isDark ? const Color(0xFF6EE7A0) : AppTheme.primaryGreen);

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: resolvedBadgeColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: resolvedIconColor),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedText,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              if (onAction != null && actionLabel != null) ...[
                const SizedBox(height: AppSpacing.xl),
                ElevatedButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon ?? Icons.refresh_rounded, size: 18),
                  label: Text(actionLabel!),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Minimalist, theme-aware error state with "Thử lại" retry button.
class MekongErrorState extends StatelessWidget {
  final String message;
  final String? title;
  final VoidCallback onRetry;
  final bool compact;

  const MekongErrorState({
    Key? key,
    required this.message,
    this.title,
    required this.onRetry,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppTheme.primaryDark;
    final mutedText = isDark ? AppTheme.darkMuted : AppTheme.textMuted;

    if (compact) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 28,
                color: isDark ? const Color(0xFFF87171) : AppTheme.errorRed,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: mutedText),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Thử lại'),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? AppTheme.darkPrimary : AppTheme.primaryGreen,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3B1E1E) : const Color(0xFFFEECEB),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: 38,
                  color: isDark ? const Color(0xFFF87171) : AppTheme.errorRed,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title ?? 'Đã xảy ra lỗi',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: mutedText,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Thử lại'),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
