import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/check_auth_status_usecase.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/domain/usecases/send_otp_usecase.dart';
import '../../features/auth/domain/usecases/update_profile_usecase.dart';
import '../../features/auth/domain/usecases/verify_otp_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/home_repository.dart';
import '../../features/home/presentation/bloc/home_bloc.dart';
import '../../features/home/presentation/cubit/partner_availability_cubit.dart';
import '../../features/location_search/data/datasources/location_search_local_datasource.dart';
import '../../features/location_search/data/repositories/location_search_repository_impl.dart';
import '../../features/location_search/domain/repositories/location_search_repository.dart';
import '../../features/location_search/presentation/bloc/location_search_bloc.dart';
import '../../features/location_search/presentation/cubit/map_picker_cubit.dart';
import '../../features/onboarding/presentation/bloc/onboarding_cubit.dart';
import '../../features/active_ride/data/datasources/active_ride_local_datasource.dart';
import '../../features/active_ride/data/repositories/active_ride_repository_impl.dart';
import '../../features/active_ride/data/repositories/mock_chat_repository.dart';
import '../../features/active_ride/data/services/demo_tracking_simulator.dart';
import '../../features/active_ride/domain/repositories/active_ride_repository.dart';
import '../../features/active_ride/domain/repositories/chat_repository.dart';
import '../../features/active_ride/presentation/bloc/ride_bloc.dart';
import '../../features/live_tracking/presentation/bloc/order_tracking_bloc.dart';
import '../../features/active_ride/presentation/cubit/realtime_connection_cubit.dart';
import '../../features/ride_booking/data/repositories/fare_repository_impl.dart';
import '../../features/ride_booking/data/repositories/ride_repository_impl.dart';
import '../../features/ride_booking/data/repositories/route_repository_impl.dart';
import '../../features/ride_booking/data/services/mock_ride_matching_service.dart';
import '../../features/ride_booking/domain/repositories/fare_repository.dart';
import '../../features/ride_booking/domain/repositories/ride_repository.dart';
import '../../features/ride_booking/domain/repositories/route_repository.dart';
import '../../features/ride_booking/domain/services/fare_calculator.dart';
import '../../features/ride_booking/domain/services/ride_matching_service.dart';
import '../../features/ride_booking/presentation/bloc/driver_matching_bloc.dart';
import '../../features/ride_booking/presentation/bloc/fare_bloc.dart';
import '../../features/ride_booking/presentation/bloc/ride_booking_bloc.dart';
import '../../features/ride_booking/presentation/bloc/route_bloc.dart';
import '../../features/ride_booking/presentation/cubit/payment_selection_cubit.dart';
import '../../features/ride_booking/presentation/cubit/vehicle_selection_cubit.dart';
import '../../features/saved_places/data/datasources/saved_places_local_datasource.dart';
import '../../features/saved_places/data/repositories/saved_places_repository_impl.dart';
import '../../features/saved_places/domain/repositories/saved_places_repository.dart';
import '../../features/saved_places/presentation/bloc/saved_places_cubit.dart';
import '../../features/splash/presentation/bloc/splash_cubit.dart';
import '../../services/location/generate_route_service.dart';
import '../../services/location/geolocation_service.dart';
import '../../services/location/google_geocoding_service.dart';
import '../../services/location/google_places_service.dart';
import '../../services/location/google_routes_service.dart';
import '../../services/location/reverse_geocoding_service.dart';
import '../../services/realtime/mock_realtime_service.dart';
import '../../services/realtime/realtime_service.dart';
import '../../services/realtime/socket_realtime_service.dart';
import '../../services/storage/local_storage_service.dart';
import '../../services/storage/secure_storage_service.dart';
import '../config/env_config.dart';
import '../network/api_client.dart';
import '../theme/theme_cubit.dart';

final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();

  // Storage & network
  sl
    ..registerLazySingleton(() => LocalStorageService(prefs))
    ..registerLazySingleton(SecureStorageService.new)
    ..registerLazySingleton(ApiClient.new);

  // Location services
  sl
    ..registerLazySingleton(GeolocationService.new)
    ..registerLazySingleton(GoogleGeocodingService.new)
    ..registerLazySingleton(
      () => ReverseGeocodingService(googleGeocoding: sl()),
    )
    ..registerLazySingleton(GooglePlacesService.new)
    ..registerLazySingleton(GoogleRoutesService.new)
    ..registerLazySingleton(() => GenerateRouteService(sl()));

  // Auth data
  sl
    ..registerLazySingleton<AuthRemoteDataSource>(MockAuthRemoteDataSource.new)
    ..registerLazySingleton<AuthLocalDataSource>(
      () => AuthLocalDataSourceImpl(
        localStorage: sl(),
        secureStorage: sl(),
      ),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        remoteDataSource: sl(),
        localDataSource: sl(),
      ),
    );

  // Location / home / saved places / routes / fare / rides
  sl
    ..registerLazySingleton<LocationSearchLocalDataSource>(
      () => LocationSearchLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<LocationSearchRepository>(
      () => LocationSearchRepositoryImpl(
        localDataSource: sl(),
        placesService: sl(),
        geolocationService: sl(),
        reverseGeocodingService: sl(),
      ),
    )
    ..registerLazySingleton<RouteRepository>(
      () => RouteRepositoryImpl(sl()),
    )
    ..registerLazySingleton<FareCalculator>(() => const FareCalculator())
    ..registerLazySingleton<FareRepository>(
      () => FareRepositoryImpl(calculator: sl()),
    )
    ..registerLazySingleton<RideMatchingService>(MockRideMatchingService.new)
    ..registerLazySingleton<RideRepository>(
      () => RideRepositoryImpl(sl()),
    )
    ..registerLazySingleton<SavedPlacesLocalDataSource>(
      () => SavedPlacesLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<SavedPlacesRepository>(
      () => SavedPlacesRepositoryImpl(sl()),
    )
    ..registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(sl()),
    )
    ..registerLazySingleton<ActiveRideLocalDataSource>(
      () => ActiveRideLocalDataSourceImpl(sl()),
    )
    ..registerLazySingleton<ActiveRideRepositoryImpl>(
      () => ActiveRideRepositoryImpl(
        local: sl(),
        rideRepository: sl(),
      ),
    )
    ..registerLazySingleton<ActiveRideRepository>(
      () => sl<ActiveRideRepositoryImpl>(),
    )
    ..registerLazySingleton<ActiveRideActions>(
      () => sl<ActiveRideRepositoryImpl>(),
    )
    ..registerLazySingleton<ChatRepository>(
      () => MockChatRepository(sl()),
    )
    ..registerLazySingleton<MockRealtimeService>(MockRealtimeService.new)
    ..registerLazySingleton<SocketRealtimeService>(SocketRealtimeService.new)
    ..registerLazySingleton<RealtimeService>(() {
      if (EnvConfig.hasLiveSocket) {
        return sl<SocketRealtimeService>();
      }
      return sl<MockRealtimeService>();
    })
    ..registerLazySingleton(
      () => DemoTrackingSimulator(sl<MockRealtimeService>()),
    );

  // Use cases
  sl
    ..registerLazySingleton(() => CheckAuthStatusUseCase(sl()))
    ..registerLazySingleton(() => GetCurrentUserUseCase(sl()))
    ..registerLazySingleton(() => SendOtpUseCase(sl()))
    ..registerLazySingleton(() => VerifyOtpUseCase(sl()))
    ..registerLazySingleton(() => UpdateProfileUseCase(sl()));

  // Blocs / Cubits
  sl
    ..registerLazySingleton(() => ThemeCubit(sl()))
    ..registerLazySingleton(
      () => HomeBloc(
        homeRepository: sl(),
        savedPlacesRepository: sl(),
        locationSearchRepository: sl(),
        routeRepository: sl(),
        fareRepository: sl(),
        geolocationService: sl(),
      ),
    )
    ..registerLazySingleton(
      () => PartnerAvailabilityCubit(
        realtime: sl(),
        generateRouteService: sl(),
      ),
    )
    ..registerLazySingleton(
      () => RideBloc(
        activeRideRepository: sl(),
        rideActions: sl(),
        realtime: sl(),
        mockRealtime: sl(),
        simulator: sl(),
        generateRouteService: sl(),
      ),
    )
    ..registerLazySingleton(() => RealtimeConnectionCubit(sl()))
    ..registerFactory(() => OrderTrackingBloc(apiClient: sl()))
    ..registerFactory(
      () => AuthBloc(
        checkAuthStatus: sl(),
        getCurrentUser: sl(),
        sendOtp: sl(),
        verifyOtp: sl(),
        updateProfile: sl(),
        authRepository: sl(),
      ),
    )
    ..registerFactory(
      () => SplashCubit(
        localStorage: sl(),
        checkAuthStatus: sl(),
        getCurrentUser: sl(),
      ),
    )
    ..registerFactory(() => OnboardingCubit(sl()))
    ..registerFactory(
      () => LocationSearchBloc(
        locationSearchRepository: sl(),
        savedPlacesRepository: sl(),
      ),
    )
    ..registerFactory(() => MapPickerCubit(sl()))
    ..registerFactory(() => RouteBloc(sl()))
    ..registerFactory(
      () => RideBookingBloc(
        fareRepository: sl(),
        rideRepository: sl(),
      ),
    )
    ..registerFactory(() => FareBloc(sl()))
    ..registerFactory(() => DriverMatchingBloc(sl()))
    ..registerFactory(VehicleSelectionCubit.new)
    ..registerFactory(PaymentSelectionCubit.new)
    ..registerFactory(() => SavedPlacesCubit(sl()));
}
