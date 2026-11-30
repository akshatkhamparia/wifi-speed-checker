import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:wifi_india/app/app.dart';
import 'package:wifi_india/app/bindings/initial_binding.dart';
import 'package:wifi_india/app/routes/app_routes.dart';
import 'package:wifi_india/core/widgets/entity_cards.dart';
import 'package:wifi_india/data/repositories/sample_discovery_repository.dart';
import 'package:wifi_india/modules/home/home_controller.dart';
import 'package:wifi_india/services/demo_settings_service.dart';
import 'package:wifi_india/services/speed_test_service.dart';

/// Drives the real app at phone size (360×800 logical) so layout overflows
/// fail the test. Map tile requests get HTTP 400 in tests; flutter_map
/// handles those silently, so Explore can still be exercised.
Future<void> _launch(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  Get.reset();
  Get.testMode = true;
  registerDependencies(
    repository: SampleDiscoveryRepository(
      showSampleData: () => Get.find<DemoSettingsService>().showSampleData.value,
      simulateErrors: () => Get.find<DemoSettingsService>().simulateErrors.value,
      latency: const Duration(milliseconds: 10),
    ),
    speedTestService: SimulatedSpeedTestService(tick: const Duration(milliseconds: 1)),
  );
  await tester.pumpWidget(const WifiIndiaApp(useGoogleFonts: false));
  await tester.pumpAndSettle();
}

/// Scrolls the current page to the bottom so every lazily-built section lays out.
Future<void> _scrollToEnd(WidgetTester tester) async {
  final scrollable = find.byType(Scrollable).hitTestable().first;
  for (var i = 0; i < 8; i++) {
    await tester.drag(scrollable, const Offset(0, -600));
    await tester.pumpAndSettle();
  }
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('home shows cities, ranking and sample-data labelling', (tester) async {
    await _launch(tester);
    expect(find.text('Find reliable WiFi.\nAnywhere in India.'), findsOneWidget);
    expect(find.text('Popular cities'), findsOneWidget);
    expect(find.text('Top WiFi cities'), findsOneWidget);
    expect(find.textContaining('Sample data for UI preview'), findsOneWidget);
    expect(find.text('Not enough data yet'), findsOneWidget, reason: 'expansion cities have no data');
  });

  testWidgets('turning off sample data shows the empty launch state', (tester) async {
    await _launch(tester);
    Get.find<DemoSettingsService>().showSampleData.value = false;
    await tester.pumpAndSettle();
    expect(find.text('No city has enough data yet'), findsOneWidget);
    expect(find.textContaining('Sample data for UI preview'), findsNothing);
    expect(find.text('No rated cafés yet'), findsOneWidget);
  });

  testWidgets('API failure shows error state and retry recovers', (tester) async {
    await _launch(tester);
    final demo = Get.find<DemoSettingsService>();
    demo.simulateErrors.value = true;
    Get.find<HomeController>().load();
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);

    demo.simulateErrors.value = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Popular cities'), findsOneWidget);
  });

  testWidgets('all non-map tabs render', (tester) async {
    await _launch(tester);
    await _tapTab(tester, 'Test');
    expect(find.text('WiFi speed test'), findsOneWidget);
    await _tapTab(tester, 'Saved');
    expect(find.text('Save cities and venues'), findsOneWidget);
    await _tapTab(tester, 'Profile');
    expect(find.text('You\'re browsing as a guest'), findsOneWidget);
    await _tapTab(tester, 'Home');
    expect(find.text('Popular cities'), findsOneWidget);
  });

  testWidgets('city, area and venue screens render at phone width', (tester) async {
    await _launch(tester);

    AppNav.city('mumbai');
    await tester.pumpAndSettle();
    expect(find.text('City WiFi score'), findsOneWidget);
    expect(find.text('Category coverage'), findsOneWidget);
    await _scrollToEnd(tester);
    expect(find.byType(VenueListCard), findsWidgets);

    AppNav.area('mumbai-bandra');
    await tester.pumpAndSettle();
    expect(find.text('Locality WiFi score'), findsOneWidget);
    await _scrollToEnd(tester);

    AppNav.venue('monsoon-workspace');
    await tester.pumpAndSettle();
    expect(find.text('Monsoon Workspace'), findsOneWidget);
    expect(find.text('Test WiFi here'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Measurements'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Measurements'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Peak hours'), 300, scrollable: find.byType(Scrollable).first);
    for (final tab in ['Weekly', 'Peak hours', 'Daily']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }
    await _scrollToEnd(tester);
    expect(find.text('Distinct contributors'), findsOneWidget);
  });

  testWidgets('explore list mode lists venues for the selected city', (tester) async {
    await _launch(tester);
    await _tapTab(tester, 'Explore');
    await tester.tap(find.text('List'));
    await tester.pumpAndSettle();
    expect(find.byType(VenueListCard), findsWidgets);
    await tester.tap(find.text('80+'));
    await tester.pumpAndSettle();
    final scores = tester.widgetList<VenueListCard>(find.byType(VenueListCard)).map((c) => c.summary.rating.score);
    expect(scores.every((s) => s != null && s >= 80), isTrue);
  });

  testWidgets('untested venue and data-less city show insufficient data', (tester) async {
    await _launch(tester);
    AppNav.venue('powai-pod-hotel');
    await tester.pumpAndSettle();
    expect(find.text('Not enough data'), findsOneWidget);
    expect(find.textContaining('No valid WiFi tests yet'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Unverified'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Unverified'), findsOneWidget);

    AppNav.city('chennai');
    await tester.pumpAndSettle();
    expect(find.textContaining('Not enough valid measurements to rate Chennai'), findsOneWidget);
  });

  testWidgets('simulated speed test runs and explains why it will not count', (tester) async {
    await _launch(tester);
    await _tapTab(tester, 'Test');
    await tester.ensureVisible(find.text('Start test'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start test'));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(find.text('Test complete'), findsOneWidget);
    expect(find.text('SIMULATED'), findsOneWidget);
    expect(find.text('Won\'t count toward a venue rating'), findsOneWidget);
    expect(find.textContaining('No venue selected'), findsOneWidget);
  });

  testWidgets('saving requires sign-in; signed-in users can save a city', (tester) async {
    await _launch(tester);
    AppNav.city('pune');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save'));
    await tester.pump();
    expect(find.text('Sign in to save places'), findsOneWidget);

    AppNav.signIn();
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Test User');
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'test@example.com');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from saved'), findsOneWidget);

    Get.until((r) => r.settings.name == Routes.shell);
    await tester.pumpAndSettle();
    await _tapTab(tester, 'Saved');
    expect(find.text('Pune'), findsOneWidget);
  });
}
