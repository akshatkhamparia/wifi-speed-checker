import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/score_widgets.dart';
import '../../core/widgets/state_views.dart';
import '../../data/models/enums.dart';
import '../../data/models/ratings.dart';
import '../../data/models/summaries.dart';
import '../../services/speed_test_service.dart';
import '../venue/widgets/metric_grid.dart';
import 'speed_test_controller.dart';
import 'widgets/speed_gauge.dart';

class SpeedTestView extends GetView<SpeedTestController> {
  const SpeedTestView({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
          children: [
            Text('WiFi speed test', style: text.headlineSmall),
            const SizedBox(height: 2),
            Text('Measure this connection and help rate the venue.', style: text.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            const _SimulatedNotice(),
            const SizedBox(height: AppSpacing.md),
            Obx(
              () => switch (controller.stage.value) {
                TestStage.setup => _Setup(controller: controller),
                TestStage.running => _Running(controller: controller),
                TestStage.done => _Results(controller: controller),
                TestStage.failed => AppCard(
                  child: ErrorView(message: 'The test could not finish.', onRetry: controller.start),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SimulatedNotice extends StatelessWidget {
  const _SimulatedNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.sampleSoft, borderRadius: AppRadius.mdRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.science_outlined, size: 18, color: AppColors.sampleText),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Preview build: results are simulated, not measured. Real tests will run against '
              'WiFi India test servers once the backend is connected.',
              style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.sampleText),
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------------------------------------------------------- setup

class _Setup extends StatelessWidget {
  const _Setup({required this.controller});

  final SpeedTestController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Connection
        Text('1  Connection', style: text.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        Obx(() {
          final type = controller.connection.value;
          return AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(type.icon, color: AppColors.teal),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Connected via ${type.label}', style: text.titleSmall),
                          if (controller.connectionIsSimulated)
                            Text('Simulated — switch below to preview each flow', style: text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<ConnectionType>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: ConnectionType.wifi, label: Text('WiFi'), icon: Icon(Icons.wifi)),
                      ButtonSegment(
                        value: ConnectionType.mobile,
                        label: Text('Mobile data'),
                        icon: Icon(Icons.signal_cellular_alt),
                      ),
                    ],
                    selected: {type == ConnectionType.none ? ConnectionType.wifi : type},
                    onSelectionChanged: (s) => controller.simulateConnection(s.first),
                  ),
                ),
                if (type == ConnectionType.mobile) ...[
                  const SizedBox(height: AppSpacing.md),
                  _Callout(
                    icon: Icons.info_outline,
                    color: AppColors.warning,
                    background: AppColors.warningSoft,
                    text:
                        'You\'re on mobile data. You can still run a test, but it won\'t count toward any '
                        'venue\'s WiFi rating. Connect to the venue\'s WiFi to contribute.',
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.lg),
        // 2. Venue
        Text('2  Where are you?', style: text.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        Obx(() {
          final venue = controller.selectedVenue.value;
          return AppCard(
            onTap: () => _pickVenue(context),
            child: Row(
              children: [
                if (venue == null)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.paleTeal, borderRadius: AppRadius.mdRadius),
                    child: const Icon(Icons.add_location_alt_outlined, color: AppColors.teal),
                  )
                else
                  CategoryIcon(category: venue.venue.category),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(venue?.venue.name ?? 'Select the venue', style: text.titleSmall),
                      Text(
                        venue?.locationLabel ?? 'Confirm which establishment\'s WiFi you\'re using',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (venue != null)
                  IconButton(
                    tooltip: 'Clear venue',
                    onPressed: () => controller.selectedVenue.value = null,
                    icon: const Icon(Icons.close),
                  )
                else
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.lg),
        // 3. Consent
        Text('3  Location consent', style: text.labelMedium),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Obx(
            () => CheckboxListTile(
              value: controller.locationConsent.value,
              onChanged: (v) => controller.locationConsent.value = v ?? false,
              activeColor: AppColors.teal,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('Attach my location to this test', style: text.titleSmall),
              subtitle: Text(
                'Used only to match the test to the venue. WiFi names, passwords and device '
                'hardware addresses are never collected.',
                style: text.bodySmall,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton.icon(
          onPressed: controller.start,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Start test'),
        ),
      ],
    );
  }

  Future<void> _pickVenue(BuildContext context) async {
    controller.loadVenues();
    final picked = await showModalBottomSheet<VenueSummary>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _VenuePickerSheet(controller: controller),
    );
    if (picked != null) controller.selectedVenue.value = picked;
  }
}

class _VenuePickerSheet extends StatefulWidget {
  const _VenuePickerSheet({required this.controller});

  final SpeedTestController controller;

  @override
  State<_VenuePickerSheet> createState() => _VenuePickerSheetState();
}

class _VenuePickerSheetState extends State<_VenuePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.92,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Select venue', style: text.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  autofocus: false,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search venues'),
                  onChanged: (q) => setState(() => _query = q.trim().toLowerCase()),
                ),
              ],
            ),
          ),
          Expanded(
            child: LoadStateView<List<VenueSummary>>(
              state: widget.controller.venues,
              onRetry: widget.controller.loadVenues,
              empty: const EmptyView(title: 'No venues listed in this city yet'),
              builder: (venues) {
                final filtered = venues.where((v) => v.venue.name.toLowerCase().contains(_query)).toList();
                return ListView.builder(
                  controller: scroll,
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final v = filtered[i];
                    return ListTile(
                      leading: CategoryIcon(category: v.venue.category, size: 40),
                      title: Text(v.venue.name, style: text.titleSmall),
                      subtitle: Text('${v.venue.category.label} · ${v.areaName}'),
                      onTap: () => Navigator.of(context).pop(v),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------------- running

class _Running extends StatelessWidget {
  const _Running({required this.controller});

  final SpeedTestController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Obx(() {
      final p = controller.progress.value;
      final phase = p?.phase ?? SpeedTestPhase.preparing;
      final (value, unit) = switch (phase) {
        SpeedTestPhase.latency => (controller.latencyLive.value, 'ms'),
        SpeedTestPhase.upload => (controller.uploadLive.value, 'Mbps'),
        SpeedTestPhase.download => (controller.downloadLive.value, 'Mbps'),
        _ => (null, 'Mbps'),
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              children: [
                SpeedGauge(value: value, unit: unit, caption: phase.label, max: unit == 'ms' ? 300 : 500),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: p?.overall,
                    minHeight: 6,
                    color: AppColors.teal,
                    backgroundColor: AppColors.paleTeal,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: StatItem(value: Fmt.ms(controller.latencyLive.value), label: 'Latency'),
                    ),
                    Expanded(
                      child: StatItem(value: Fmt.mbps(controller.downloadLive.value), label: 'Download'),
                    ),
                    Expanded(
                      child: StatItem(value: Fmt.mbps(controller.uploadLive.value), label: 'Upload'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Keep the app open and stay on the same network until the test finishes.',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(onPressed: controller.cancel, child: const Text('Cancel test')),
        ],
      );
    });
  }
}

// --------------------------------------------------------------------- results

class _Results extends StatelessWidget {
  const _Results({required this.controller});

  final SpeedTestController controller;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = controller.result.value!;
    final venue = controller.selectedVenue.value;
    return Obx(() {
      final eligibility = controller.eligibility;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Test complete', style: text.titleMedium)),
                    if (r.isSimulated) const SampleTag(label: 'SIMULATED'),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${r.connectionType.label} · ${venue?.venue.name ?? 'No venue'} · ${Fmt.dateTime(r.testedAt)}',
                  style: text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                MetricGrid(
                  metrics: WifiMetrics(
                    downloadMbps: r.downloadMbps,
                    uploadMbps: r.uploadMbps,
                    latencyMs: r.latencyMs,
                    jitterMs: r.jitterMs,
                    packetLossPct: r.packetLossPct,
                    stabilityScore: r.stabilityScore,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Server: ${r.testServer}', style: text.labelSmall),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _Callout(
            icon: eligibility.counts ? Icons.check_circle_outline : Icons.info_outline,
            color: eligibility.counts ? AppColors.success : AppColors.textSecondary,
            background: eligibility.counts ? AppColors.successSoft : AppColors.insufficientSoft,
            title: eligibility.counts
                ? 'Eligible to count toward this venue\'s rating'
                : 'Won\'t count toward a venue rating',
            text: eligibility.counts
                ? 'The server will validate it before it is included.'
                : eligibility.reasons.map((e) => '• $e').join('\n'),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                const SnackBar(content: Text('Submitting is disabled in this preview — no backend is connected yet.')),
              ),
            icon: const Icon(Icons.cloud_upload_outlined),
            label: const Text('Submit result'),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: controller.reset,
            icon: const Icon(Icons.refresh),
            label: const Text('Test again'),
          ),
        ],
      );
    });
  }
}

class _Callout extends StatelessWidget {
  const _Callout({required this.icon, required this.color, required this.background, required this.text, this.title});

  final IconData icon;
  final Color color;
  final Color background;
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: background, borderRadius: AppRadius.mdRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[Text(title!, style: t.titleSmall), const SizedBox(height: 4)],
                Text(text, style: t.bodySmall!.copyWith(color: AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
