import 'package:flutter/foundation.dart';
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
import '../../features/feedback_admin/presentation/screens/feedback_admin_screen.dart';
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
  static const String feedbackAdmin = '/feedback-admin';
}

final rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Uses instant transitions on Web so HTML/WebGL views (e.g. MapLibre) never
/// pop or flicker during Material slide/fade animations; keeps native Material
/// transitions unchanged on mobile.
Page<void> _buildAppPage(GoRouterState state, Widget child) {
  if (kIsWeb) {
    return NoTransitionPage<void>(key: state.pageKey, child: child);
  }
  return MaterialPage<void>(key: state.pageKey, child: child);
}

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
            pageBuilder: (context, state) =>
                _buildAppPage(state, const FareFinderScreen()),
          ),
          GoRoute(
            path: AppRoutes.routeExplorer,
            pageBuilder: (context, state) =>
                _buildAppPage(state, const RouteListScreen()),
          ),
          GoRoute(
            path: AppRoutes.documents,
            pageBuilder: (context, state) =>
                _buildAppPage(state, const DocumentsScreen()),
          ),
          GoRoute(
            path: AppRoutes.bookmarks,
            pageBuilder: (context, state) =>
                _buildAppPage(state, const BookmarksScreen()),
          ),
          if (kIsWeb)
            GoRoute(
              path: AppRoutes.feedbackAdmin,
              pageBuilder: (context, state) =>
                  _buildAppPage(state, const FeedbackAdminScreen()),
            ),
        ],
      ),

      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.onboarding,
        pageBuilder: (context, state) =>
            _buildAppPage(state, const OnboardingScreen()),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.fareDetails,
        pageBuilder: (context, state) {
          final fare = state.extra as FareResultEntity;
          return _buildAppPage(state, FareDetailsScreen(fare: fare));
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.estimatedFareDetails,
        pageBuilder: (context, state) {
          final estimate = state.extra as EstimatedFareResult;
          return _buildAppPage(
            state,
            EstimatedFareDetailsScreen(estimate: estimate),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.routeMap,
        pageBuilder: (context, state) {
          final args = state.extra as RouteMapArgs;
          return _buildAppPage(state, RouteMapScreen(args: args));
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.mapStopPicker,
        pageBuilder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return _buildAppPage(
            state,
            MapStopPickerScreen(
              title: data['title'] as String,
              region: data['region'] as String,
              autoLocate: data['autoLocate'] == true,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '${AppRoutes.routeDetails}/:id',
        pageBuilder: (context, state) {
          final routeId = state.pathParameters['id']!;
          final routeCode =
              state.uri.queryParameters['code'] ?? 'Route Details';
          return _buildAppPage(
            state,
            RouteDetailsScreen(routeId: routeId, routeCode: routeCode),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.pdfViewer,
        pageBuilder: (context, state) {
          final data = state.extra as Map<String, dynamic>;
          return _buildAppPage(
            state,
            AppPdfViewer(
              pdfUrl: data['url'],
              initialPage: data['page'],
              title: data['title'] ?? 'Document',
              origin: data['origin'],
              destination: data['destination'],
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.feedbackReport,
        pageBuilder: (context, state) {
          final payload = state.extra as ({
            FeedbackContext context,
            FeedbackType type,
          });
          return _buildAppPage(
            state,
            GuidedFeedbackScreen(
              feedbackContext: payload.context,
              type: payload.type,
            ),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: AppRoutes.settings,
        pageBuilder: (context, state) =>
            _buildAppPage(state, const SettingsScreen()),
      ),
    ],
  );
});
