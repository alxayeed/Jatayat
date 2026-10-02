// Runs on a device/emulator against the Supabase API of the chosen flavor.
//
//   flutter test integration_test/fare_pairs_test.dart -d emulator-5554                      # dev (.env.dev)
//   flutter test integration_test/fare_pairs_test.dart -d emulator-5554 --dart-define=FLAVOR=prod   # production
//
// For every case in fare_cases.dart (stop pair + expected routes/fares/pages from
// the verified September 2026 data) it:
//   1. selects the origin and destination through the app's own search provider,
//   2. calculates the fare and compares every returned route (fare, distance, PDF page, PDF link),
//   3. opens the real Fare Details screen for each result and checks what the user sees.
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:jatayat/core/constants/transit_region.dart';
import 'package:jatayat/core/providers/settings_provider.dart';
import 'package:jatayat/core/router/app_router.dart';
import 'package:jatayat/features/fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import 'package:jatayat/features/fare_finder/domain/entities/stop_entity/stop_entity.dart';
import 'package:jatayat/features/fare_finder/presentation/providers/fare_search_provider.dart';
import 'package:jatayat/main.dart' show JatayatApp;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fare_cases.dart';

const _pdfName = 'Dhaka-2026-09.pdf';

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  required String what,
  Duration timeout = const Duration(seconds: 30),
}) async {
  final end = DateTime.now().add(timeout);
  while (!condition()) {
    if (DateTime.now().isAfter(end)) {
      throw TestFailure('Timed out waiting for: $what');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'every sampled stop pair shows the verified fares, distances and PDF pages',
    (tester) async {
      // --- boot the app against whichever API the flavor selects (same rule as main.dart):
      //     default -> .env.dev (local), --dart-define=FLAVOR=prod -> .env.prod (production).
      //     The test only reads data, so it is safe to run against production.
      const flavor = String.fromEnvironment('FLAVOR', defaultValue: 'dev');
      await dotenv.load(fileName: flavor == 'prod' ? '.env.prod' : '.env.dev');
      // always use the API path (the local-first SQLite sync is a hidden feature)
      dotenv.loadFromString(
        envString: 'ENABLE_LOCAL_DB_SYNC=false',
        mergeWith: Map<String, String>.of(dotenv.env),
      );
      // ignore: avoid_print
      print(
        'FARE PAIRS: testing flavor "$flavor" -> ${dotenv.env['SUPABASE_URL']}',
      );
      await Supabase.initialize(
        url: dotenv.env['SUPABASE_URL']!,
        anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
      );
      setInitialSettings(
        const SettingsState(
          themeMode: ThemeMode.light,
          locale: Locale('en'),
          hasSeenOnboarding: true,
          selectedRegion: TransitRegion.dhakaMetro,
        ),
      );

      await tester.pumpWidget(const ProviderScope(child: JatayatApp()));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(JatayatApp)),
      );
      final notifier = container.read(fareSearchProvider.notifier);
      FareSearchStateRead state() => FareSearchStateRead(container);

      await _pumpUntil(
        tester,
        () => state().allStopsLoaded,
        what: 'stops to load from the API',
      );

      // --- coverage gate: every route must be searched at least twice top->bottom and twice bottom->top
      final coverage = <String, Map<String, int>>{};
      for (final c in fareCases) {
        final target = c['target'] as String?;
        if (target == null) continue;
        final byDir = coverage.putIfAbsent(target, () => {'down': 0, 'up': 0});
        byDir[c['dir'] as String] = byDir[c['dir'] as String]! + 1;
      }
      final gaps = coverage.entries
          .where((e) => e.value['down']! < 2 || e.value['up']! < 2)
          .map((e) => '${e.key} ${e.value}')
          .toList();
      // ignore: avoid_print
      print(
        'FARE PAIRS: ${fareCases.length} searches planned; '
        '${coverage.length} routes have targeted searches; '
        'routes missing 2 down + 2 up: ${gaps.length}',
      );
      expect(gaps, isEmpty, reason: 'routes without 4 directional searches');

      final failures = <String>[];
      var passedCases = 0;
      var checkedResults = 0;

      for (var n = 0; n < fareCases.length; n++) {
        final c = fareCases[n];
        final title = '#${n + 1} ${c['from']} -> ${c['to']}  (${c['label']})';
        final problems = <String>[];

        try {
          // 1. choose origin through the app's search logic
          notifier.searchOrigin('');
          await tester.pump();
          final origin = state().originSuggestions.where(
            (s) => s.id == c['fromId'],
          );
          if (origin.isEmpty) {
            failures.add('$title\n   origin stop not offered by the app');
            continue;
          }
          await notifier.selectOrigin(origin.first, noRoutesError: 'no routes');
          await _pumpUntil(
            tester,
            () => !state().isDestinationsLoading,
            what: 'connected stops for ${c['from']}',
          );

          // 2. choose destination
          final dest = state().destinationSuggestions.where(
            (s) => s.id == c['toId'],
          );
          if (dest.isEmpty) {
            failures.add(
              '$title\n   destination is not offered as a connected stop',
            );
            continue;
          }
          notifier.selectDestination(dest.first);

          // 3. calculate and compare results
          await notifier.calculateFare(
            noSelectionError: 'no selection',
            noResultsError: 'no results',
            loadingStopsError: 'loading',
          );
          await _pumpUntil(
            tester,
            () => !state().isCalculatingFare,
            what: 'fare calculation',
          );

          final got = {for (final f in state().fareResults) f.routeCode: f};
          final expected = (c['expected'] as List).cast<Map<String, dynamic>>();

          final missing = expected
              .map((e) => e['route'] as String)
              .where((r) => !got.containsKey(r));
          final extra = got.keys.where(
            (r) => !expected.any((e) => e['route'] == r),
          );
          if (missing.isNotEmpty) problems.add('missing routes: $missing');
          if (extra.isNotEmpty) problems.add('unexpected routes: $extra');

          for (final e in expected) {
            final f = got[e['route']];
            if (f == null) continue;
            final fare = (e['fare'] as num).toInt();
            final km = (e['km'] as num).toDouble();
            final page = (e['page'] as num).toInt();
            if (f.fareAmount.toInt() != fare) {
              problems.add('${e['route']}: fare ${f.fareAmount} != $fare');
            }
            if ((f.travelDistanceKm - km).abs() > 1e-6) {
              problems.add(
                '${e['route']}: distance ${f.travelDistanceKm} != $km',
              );
            }
            if (f.pdfPage != page) {
              problems.add('${e['route']}: pdf page ${f.pdfPage} != $page');
            }
            if (f.pdfUrl == null || !f.pdfUrl!.endsWith(_pdfName)) {
              problems.add('${e['route']}: pdf link ${f.pdfUrl}');
            }
            if ((f.baseRate - 2.7).abs() > 1e-9) {
              problems.add('${e['route']}: rate ${f.baseRate} != 2.7');
            }
          }

          // 4. open the real Fare Details screen for each result
          final router = container.read(routerProvider);
          final target = c['target'] as String?;
          for (final e in expected) {
            if (target != null && e['route'] != target) continue;
            final f = got[e['route']];
            if (f == null) continue;
            checkedResults++;
            final screenProblems = await _checkDetailsScreen(
              tester,
              router,
              f,
              e,
            );
            problems.addAll(
              screenProblems.map((p) => '${e['route']} screen: $p'),
            );
          }
        } on TestFailure catch (e) {
          problems.add('timeout/failure: ${e.message}');
        } catch (e) {
          problems.add('error: $e');
        }

        if (problems.isEmpty) {
          passedCases++;
        } else {
          failures.add('$title\n   ${problems.join('\n   ')}');
        }
      }

      // ignore: avoid_print
      print(
        'FARE PAIRS: $passedCases/${fareCases.length} cases passed, '
        '$checkedResults route results opened on the details screen',
      );
      expect(
        failures,
        isEmpty,
        reason: '${failures.length} case(s) failed:\n${failures.join('\n')}',
      );
    },
    timeout: const Timeout(Duration(minutes: 60)),
  );
}

/// Opens FareDetailsScreen like the app does and checks the visible text.
Future<List<String>> _checkDetailsScreen(
  WidgetTester tester,
  dynamic router,
  FareResultEntity fare,
  Map<String, dynamic> expected,
) async {
  final problems = <String>[];
  router.push(AppRoutes.fareDetails, extra: fare);
  await _pumpUntil(
    tester,
    () => find.text('Route Stops').evaluate().isNotEmpty,
    what: 'details screen for ${fare.routeCode}',
  );
  await tester.pump(const Duration(milliseconds: 300));

  final km = (expected['km'] as num).toDouble();
  final fareAmount = (expected['fare'] as num).toInt();
  final page = (expected['page'] as num).toInt();
  final calculated = (km * 2.7).toStringAsFixed(2);

  void expectText(String text, String what) {
    if (find.text(text).evaluate().isEmpty) {
      problems.add('missing $what "$text"');
    }
  }

  expectText('৳$fareAmount', 'official fare');
  expectText('৳$calculated', 'calculated fare');
  expectText('$km km', 'distance');
  expectText(fare.routeCode, 'route code');
  expectText('Page $page', 'page reference');
  expectText('View Proof', 'view-proof button');

  // close the details screen (root navigator, as the screen was pushed on it)
  rootNavigatorKey.currentState?.pop();
  try {
    await _pumpUntil(
      tester,
      () => find.text('Route Stops').evaluate().isEmpty,
      what: 'return from details screen',
      timeout: const Duration(seconds: 10),
    );
  } on TestFailure catch (e) {
    problems.add('could not close details screen: ${e.message}');
    rootNavigatorKey.currentState?.maybePop();
  }
  return problems;
}

/// Small read-only helper over the provider state.
class FareSearchStateRead {
  final ProviderContainer _c;
  FareSearchStateRead(this._c);

  List<StopEntity> get originSuggestions =>
      _c.read(fareSearchProvider).originSuggestions;
  List<StopEntity> get destinationSuggestions =>
      _c.read(fareSearchProvider).destinationSuggestions;
  List<FareResultEntity> get fareResults =>
      _c.read(fareSearchProvider).fareResults;
  bool get isDestinationsLoading =>
      _c.read(fareSearchProvider).isDestinationsLoading;
  bool get isCalculatingFare => _c.read(fareSearchProvider).isCalculatingFare;
  bool get allStopsLoaded {
    final s = _c.read(fareSearchProvider);
    return !s.isLoading && s.originSuggestions.isNotEmpty;
  }
}
