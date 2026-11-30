import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../utils/load_state.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.teal),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(message!, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.wifi_find_outlined,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Inline variant for use inside a section rather than a full screen.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 44 : 64,
              height: compact ? 44 : 64,
              decoration: const BoxDecoration(color: AppColors.paleTeal, shape: BoxShape.circle),
              child: Icon(icon, color: AppColors.teal, size: compact ? 22 : 30),
            ),
            SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
            Text(title, textAlign: TextAlign.center, style: compact ? text.titleSmall : text.titleMedium),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(message!, textAlign: TextAlign.center, style: text.bodyMedium),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(color: AppColors.errorSoft, shape: BoxShape.circle),
              child: const Icon(Icons.cloud_off_outlined, color: AppColors.error, size: 30),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Couldn\'t load this', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders the right view for a [LoadState]: loading, error (with retry),
/// empty, or [builder] on success.
class LoadStateView<T> extends StatelessWidget {
  const LoadStateView({super.key, required this.state, required this.onRetry, required this.builder, this.empty});

  final LoadState<T> state;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      switch (state.status.value) {
        case LoadStatus.loading:
          return const LoadingView();
        case LoadStatus.error:
          return ErrorView(message: state.error.value ?? 'Unknown error', onRetry: onRetry);
        case LoadStatus.empty:
          return empty ?? const EmptyView(title: 'Nothing here yet');
        case LoadStatus.success:
          return builder(state.data.value as T);
      }
    });
  }
}
