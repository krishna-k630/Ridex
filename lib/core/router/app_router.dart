import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/presentation/screens/location_permission_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/notification_permission_screen.dart';
import '../../features/auth/presentation/screens/otp_screen.dart';
import '../../features/auth/presentation/screens/profile_setup_screen.dart';
import '../../features/home/presentation/screens/main_shell_screen.dart';
import '../../features/location_search/presentation/bloc/location_search_bloc.dart';
import '../../features/location_search/presentation/screens/location_search_screen.dart';
import '../../features/location_search/presentation/screens/map_picker_screen.dart';
import '../../features/notifications/presentation/screens/notifications_placeholder_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../config/env_config.dart';
import '../../features/active_ride/presentation/screens/active_ride_screen.dart';
import '../../features/live_tracking/presentation/screens/customer_tracking_screen.dart';
import '../../features/active_ride/presentation/screens/captain_chat_screen.dart';
import '../../features/active_ride/presentation/screens/ride_completed_screen.dart';
import '../../features/active_ride/presentation/screens/safety_centre_screen.dart';
import '../../features/ride_booking/domain/entities/active_ride.dart';
import '../../features/ride_booking/domain/entities/ride_booking_args.dart';
import '../../features/ride_booking/presentation/screens/ride_booking_screen.dart';
import '../../features/saved_places/domain/entities/saved_address.dart';
import '../../features/saved_places/presentation/screens/saved_place_form_screen.dart';
import '../../features/saved_places/presentation/screens/saved_places_screen.dart';
import '../../features/splash/presentation/screens/splash_screen.dart';
import '../constants/app_constants.dart';
import 'route_paths.dart';

class AppRouter {
  AppRouter();

  late final GoRouter router = GoRouter(
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: 'splash',
        pageBuilder: (context, state) => _fade(state, const SplashScreen()),
      ),
      GoRoute(
        path: RoutePaths.onboarding,
        name: 'onboarding',
        pageBuilder: (context, state) =>
            _slide(state, const OnboardingScreen()),
      ),
      GoRoute(
        path: RoutePaths.login,
        name: 'login',
        pageBuilder: (context, state) => _slide(state, const LoginScreen()),
      ),
      GoRoute(
        path: RoutePaths.otp,
        name: 'otp',
        pageBuilder: (context, state) => _slide(state, const OtpScreen()),
      ),
      GoRoute(
        path: RoutePaths.profileSetup,
        name: 'profileSetup',
        pageBuilder: (context, state) =>
            _slide(state, const ProfileSetupScreen()),
      ),
      GoRoute(
        path: RoutePaths.locationPermission,
        name: 'locationPermission',
        pageBuilder: (context, state) =>
            _slide(state, const LocationPermissionScreen()),
      ),
      GoRoute(
        path: RoutePaths.notificationPermission,
        name: 'notificationPermission',
        pageBuilder: (context, state) =>
            _slide(state, const NotificationPermissionScreen()),
      ),
      GoRoute(
        path: RoutePaths.home,
        name: 'home',
        pageBuilder: (context, state) =>
            _fade(state, const MainShellScreen()),
      ),
      GoRoute(
        path: RoutePaths.locationSearch,
        name: 'locationSearch',
        pageBuilder: (context, state) {
          final LocationSelectionMode mode =
              state.extra as LocationSelectionMode? ??
                  LocationSelectionMode.destination;
          return _slide(state, LocationSearchScreen(mode: mode));
        },
      ),
      GoRoute(
        path: RoutePaths.mapPicker,
        name: 'mapPicker',
        pageBuilder: (context, state) {
          final LocationSelectionMode mode =
              state.extra as LocationSelectionMode? ??
                  LocationSelectionMode.destination;
          return _slide(state, MapPickerScreen(mode: mode));
        },
      ),
      GoRoute(
        path: RoutePaths.savedPlaces,
        name: 'savedPlaces',
        pageBuilder: (context, state) =>
            _slide(state, const SavedPlacesScreen()),
      ),
      GoRoute(
        path: RoutePaths.savedPlaceForm,
        name: 'savedPlaceForm',
        pageBuilder: (context, state) {
          final SavedAddress? existing = state.extra as SavedAddress?;
          return _slide(state, SavedPlaceFormScreen(existing: existing));
        },
      ),
      GoRoute(
        path: RoutePaths.notifications,
        name: 'notifications',
        pageBuilder: (context, state) =>
            _slide(state, const NotificationsPlaceholderScreen()),
      ),
      GoRoute(
        path: RoutePaths.rideBooking,
        name: 'rideBooking',
        pageBuilder: (context, state) {
          final RideBookingArgs? args = state.extra as RideBookingArgs?;
          if (args == null) {
            return _slide(
              state,
              const Scaffold(
                body: Center(child: Text('Missing trip details')),
              ),
            );
          }
          return _slide(state, RideBookingScreen(args: args));
        },
      ),
      GoRoute(
        path: RoutePaths.liveTracking,
        name: 'liveTracking',
        pageBuilder: (context, state) {
          final String orderId = state.uri.queryParameters['orderId'] ??
              EnvConfig.backendOrderId;
          final String baseUrl =
              state.uri.queryParameters['baseUrl'] ?? EnvConfig.apiBaseUrl;
          return _slide(
            state,
            CustomerTrackingScreen(baseUrl: baseUrl, orderId: orderId),
          );
        },
      ),
      GoRoute(
        path: RoutePaths.activeRide,
        name: 'activeRide',
        pageBuilder: (context, state) {
          final ActiveRide? ride = state.extra as ActiveRide?;
          return _slide(state, ActiveRideScreen(initialRide: ride));
        },
      ),
      GoRoute(
        path: RoutePaths.rideChat,
        name: 'rideChat',
        pageBuilder: (context, state) {
          final String rideId = state.extra as String? ?? '';
          return _slide(state, CaptainChatScreen(rideId: rideId));
        },
      ),
      GoRoute(
        path: RoutePaths.safetyCentre,
        name: 'safetyCentre',
        pageBuilder: (context, state) {
          final ActiveRide? ride = state.extra as ActiveRide?;
          if (ride == null) {
            return _slide(
              state,
              const Scaffold(
                body: Center(child: Text('Missing ride for safety centre')),
              ),
            );
          }
          return _slide(state, SafetyCentreScreen(ride: ride));
        },
      ),
      GoRoute(
        path: RoutePaths.rideCompleted,
        name: 'rideCompleted',
        pageBuilder: (context, state) {
          final ActiveRide? ride = state.extra as ActiveRide?;
          return _slide(state, RideCompletedScreen(ride: ride));
        },
      ),
    ],
  );

  static CustomTransitionPage<void> _fade(GoRouterState state, Widget child) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: AppConstants.pageTransition,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: animation, child: child);
      },
    );
  }

  static CustomTransitionPage<void> _slide(GoRouterState state, Widget child) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: AppConstants.pageTransition,
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final Animation<Offset> offset = Tween<Offset>(
          begin: const Offset(0.04, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: offset, child: child),
        );
      },
    );
  }
}
