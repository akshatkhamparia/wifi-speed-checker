import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/ratings.dart';

/// 2-column grid of the six measured metrics. Missing values show "—".
class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.metrics, this.stabilityIsEstimate = true});

  final WifiMetrics metrics;
  final bool stabilityIsEstimate;

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.arrow_downward, 'Download', Fmt.mbps(metrics.downloadMbps)),
      (Icons.arrow_upward, 'Upload', Fmt.mbps(metrics.uploadMbps)),
      (Icons.timer_outlined, 'Latency', Fmt.ms(metrics.latencyMs)),
      (Icons.multiline_chart, 'Jitter', Fmt.ms(metrics.jitterMs)),
      (Icons.grain, 'Packet loss', Fmt.percent(metrics.packetLossPct)),
      (
        Icons.health_and_safety_outlined,
        stabilityIsEstimate ? 'Stability (est.)' : 'Stability',
        metrics.stabilityScore == null ? Fmt.dash : '${metrics.stabilityScore!.round()}/100',
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - AppSpacing.sm) / 2;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final (icon, label, value) in items)
              SizedBox(
                width: width,
                child: MetricTile(icon: icon, label: label, value: value),
              ),
          ],
        );
      },
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.teal),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelSmall),
                const SizedBox(height: 2),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.titleSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
