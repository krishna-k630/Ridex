/// Keys used by SharedPreferences and secure storage.
abstract final class StorageKeys {
  static const String onboardingCompleted = 'onboarding_completed';
  static const String authToken = 'auth_token';
  static const String refreshToken = 'refresh_token';
  static const String userProfile = 'user_profile';
  static const String isLoggedIn = 'is_logged_in';
  static const String themeMode = 'theme_mode';
  static const String locationPermissionAsked = 'location_permission_asked';
  static const String notificationPermissionAsked =
      'notification_permission_asked';
  static const String savedAddresses = 'saved_addresses';
  static const String recentSearches = 'recent_searches';
  static const String recentDestinations = 'recent_destinations';
  static const String lastPickup = 'last_pickup';
  static const String lastDestination = 'last_destination';
  static const String activeRide = 'active_ride';
  static const String rideChatPrefix = 'ride_chat_';
}
