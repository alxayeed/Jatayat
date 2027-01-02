import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:jatayat/features/bookmarks/presentation/screens/bookmarks_screen.dart';
import 'package:jatayat/features/documents/presentation/screens/documents_screen.dart';

import '../../features/fare_finder/domain/entities/estimated_fare_result.dart';
import '../../features/fare_finder/domain/entities/fair_result_entity/fare_result_entity.dart';
import '../../features/fare_finder/presentation/screens/estimated_fare_details_screen.dart';
import '../../features/fare_finder/presentation/screens/fare_details_screen.dart';
import '../../features/fare_finder/presentation/screens/fare_finder_screen.dart';
import '../../features/fare_finder/presentation/screens/map_stop_picker_screen.dart';
import '../../features/fare_finder/presentation/screens/route_map_screen.dart';
import '../../features/feedback/domain/entities/feedback_submission.dart';
import '../../features/feedback/presentation/screens/guided_feedback_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/route_explorer/presentation/screens/route_details_screen.dart';
import '../../features/route_explorer/presentation/screens/route_list_screen.dart';
import '../providers/settings_provider.dart';
import '../ui/screens/main_screen.dart';
import '../ui/screens/settings_screen.dart';
import '../ui/widgets/app_pdf_viewer.dart';

class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String fareSearch = '/fare-search';
  static const String routeExplorer = '/route-explorer';
  static const String documents = '/documents';
  static const String bookmarks = '/bookmarks';
  static const String settings = '/settings';
  static const String fareDetails = '/fare-details';
  static const String estimatedFareDetails = '/estimated-fare-details';
  static const String routeMap = '/route-map';
  static const String mapStopPicker = '/map-stop-picker';
  static const String routeDetails = '/route-details';
  static const String pdfViewer = '/pdf-viewer';
  static const String feedbackReport = '/feedback-report';
}

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  final settings = ref.read(settingsProvider);
  return GoRouter(
    initialLocation: settings.hasSeenOnboarding ? AppRoutes.fareSearch : AppRoutes.onboarding,
    navigatorKey: rootNavigatorKey,
    routes: [
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainScreen(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.fareSearch,
            builder: (context, state) => const FareFinderScreen(),
          ),
          GoRoute(
            path: AppRoutes.routeExplorer,
            builder: (context, state) => const RouteListScreen(),
          ),
          GoRoute(
            path: AppRoutes.documents,
            builder: (context, state) => const DocumentsScreen(),
          ),
          GoRoute(
            path: AppRoutes.bookmarks,
            builder: (context, state) => const BookmarksScreen(),
          ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.fareDetails,
        builder: (context, state) {
          final fare = state.extra as FareResultEntity;
          return FareDetailsScreen(fare: fare);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.estimatedFareDetails,
        builder: (context, state) {
          final estimate = state.extra as EstimatedFareResult;
          return EstimatedFareDetailsScreen(estimate: estimate);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.routeMap,
        builder: (context, state) {
          final args = state.extra as RouteMapArgs;
          return RouteMapScreen(args: args);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.mapStopPicker,
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return MapStopPickerScreen(
            title: data['title'] as String,
            region: data['region'] as String,
            autoLocate: data['autoLocate'] == true,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '${AppRoutes.routeDetails}/:id',
        builder: (context, state) {
          final routeId = state.pathParameters['id']!;
          final routeCode =
              state.uri.queryParameters['code'] ?? 'Route Details';
          return RouteDetailsScreen(routeId: routeId, routeCode: routeCode);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.pdfViewer,
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return AppPdfViewer(
            pdfUrl: data['url'],
            initialPage: data['page'],
            title: data['title'] ?? 'Document',
            origin: data['origin'],
            destination: data['destination'],
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.feedbackReport,
        builder: (context, state) {
          final payload = state.extra as ({
            FeedbackContext context,
            FeedbackType type,
          });
          return GuidedFeedbackScreen(
            feedbackContext: payload.context,
            type: payload.type,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
});
