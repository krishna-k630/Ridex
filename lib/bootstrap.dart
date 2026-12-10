import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/env_config.dart';
import 'core/di/injection_container.dart';
import 'core/utils/app_logger.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.i('Boot', 'RideX Customer starting…');
  AppLogger.i('Boot', 'APP_ENV=${EnvConfig.appEnv}');
  AppLogger.i('Boot', 'API_BASE_URL=${EnvConfig.apiBaseUrl}');
  AppLogger.i('Boot', 'SOCKET_URL=${EnvConfig.socketUrl}');
  AppLogger.i('Boot', 'BACKEND_ORDER_ID=${EnvConfig.backendOrderId}');
  AppLogger.i('Boot', 'BACKEND_CUSTOMER_ID=${EnvConfig.backendCustomerId}');
  AppLogger.i(
    'Boot',
    'hasLiveBackend=${EnvConfig.hasLiveBackend} hasLiveSocket=${EnvConfig.hasLiveSocket} isNgrok=${EnvConfig.isNgrokHost}',
  );
  AppLogger.i(
    'Boot',
    'Maps web key present=${EnvConfig.hasMapsWebKey} (native Android key is in local.properties)',
  );

  GoogleFonts.config.allowRuntimeFetching = !kIsWeb;

  await _configureAndroidMaps();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ),
  );

  await configureDependencies();
  AppLogger.i('Boot', 'Dependencies ready');
}

Future<void> _configureAndroidMaps() async {
  final GoogleMapsFlutterPlatform maps = GoogleMapsFlutterPlatform.instance;
  if (maps is! GoogleMapsFlutterAndroid) {
    AppLogger.i('Maps', 'Not Android — skip renderer config');
    return;
  }

  // Hot restart cannot re-init the renderer; a full stop + cold start is required.
  try {
    final AndroidMapRenderer renderer =
        await maps.initializeWithRenderer(AndroidMapRenderer.latest);
    AppLogger.i('Maps', 'Renderer initialized: $renderer');
  } catch (error) {
    AppLogger.e(
      'Maps',
      'initializeWithRenderer failed (common after hot restart) — fully stop the app and cold-start',
      error,
    );
  }

  // Vivo / some OEMs leave a blank beige TextureView with SurfaceProducer.
  // Hybrid composition (AndroidView surface) paints map tiles more reliably.
  maps.useAndroidViewSurface = true;
  AppLogger.i('Maps', 'useAndroidViewSurface=true (hybrid composition)');
}
