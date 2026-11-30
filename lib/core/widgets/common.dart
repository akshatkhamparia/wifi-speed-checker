import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../data/models/enums.dart';
import '../../services/demo_settings_service.dart';

/// White rounded card with a hairline border; optionally tappable.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.subtitle, this.actionLabel, this.onAction});

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.xl, AppSpacing.sm, AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: text.bodySmall)],
              ],
            ),
          ),
          if (actionLabel != null) TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// Shown at the top of data screens while the sample dataset is active.
class SampleDataBanner extends StatelessWidget {
  const SampleDataBanner({super.key, this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0)});

  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final demo = Get.find<DemoSettingsService>();
    return Obx(() {
      if (!demo.showSampleData.value) return const SizedBox.shrink();
      return Container(
        margin: margin,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(color: AppColors.sampleSoft, borderRadius: AppRadius.smRadius),
        child: Row(
          children: [
            const Icon(Icons.science_outlined, size: 16, color: AppColors.sampleText),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Sample data for UI preview — not real measurements. Venues are fictional.',
                style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.sampleText),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class CategoryIcon extends StatelessWidget {
  const CategoryIcon({super.key, required this.category, this.size = 44});

  final VenueCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: AppColors.paleTeal, borderRadius: AppRadius.mdRadius),
      child: Icon(category.icon, color: AppColors.teal, size: size * 0.5),
    );
  }
}

class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({super.key, required this.selected, required this.onSelected, this.padding});

  final CategoryFilter selected;
  final ValueChanged<CategoryFilter> onSelected;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: padding ?? AppSpacing.pagePadding,
        itemCount: CategoryFilter.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (_, i) {
          final f = CategoryFilter.values[i];
          return Center(
            child: ChoiceChip(
              label: Text(f.label),
              selected: f == selected,
              showCheckmark: false,
              onSelected: (_) => onSelected(f),
            ),
          );
        },
      ),
    );
  }
}

/// Value over label, used in stat rows.
class StatItem extends StatelessWidget {
  const StatItem({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: text.titleMedium),
        const SizedBox(height: 2),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

/// Fake search field that opens the search screen.
class SearchLauncher extends StatelessWidget {
  const SearchLauncher({super.key, required this.onTap, this.hint = 'Search city, hotel, café or location'});

  final VoidCallback onTap;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.mdRadius,
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: AppRadius.mdRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.search, color: AppColors.textSecondary, size: 22),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  hint,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: AppColors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({super.key, required this.icon, required this.label, required this.value, this.trailing});

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.md),
          Expanded(flex: 3, child: Text(label, style: text.bodyMedium)),
          if (trailing != null || value.isNotEmpty) const SizedBox(width: AppSpacing.sm),
          if (trailing != null)
            Flexible(
              flex: 2,
              child: Align(alignment: Alignment.centerRight, child: trailing),
            )
          else if (value.isNotEmpty)
            Flexible(
              flex: 2,
              child: Text(value, textAlign: TextAlign.end, style: text.labelLarge),
            ),
        ],
      ),
    );
  }
}
