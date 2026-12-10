import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/config/env_config.dart';
import '../../../core/utils/app_logger.dart';
import '../domain/tracking_models.dart';

/// Customer socket for Trackzen order tracking.
class OrderTrackingSocket {
  io.Socket? _socket;

  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required String baseUrl,
    required String orderId,
    required void Function() onConnected,
    required void Function(TrackingOrder order) onSnapshot,
    required void Function(LocationUpdateEnvelope update) onLocation,
    required void Function(TrackingPlace destination) onDestination,
    required void Function(String message) onError,
    void Function()? onReconnecting,
  }) {
    disconnect();
    final String url = baseUrl.trim().replaceAll(RegExp(r'/$'), '');
    AppLogger.i('Track', 'Connecting $url orderId=$orderId');
    final io.Socket socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(const ['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .enableForceNew()
          .setExtraHeaders({
            if (url.contains('ngrok'))
              EnvConfig.ngrokSkipBrowserWarningHeader: 'true',
            'User-Agent': 'RideXCustomer/1.0',
          })
          .build(),
    );
    _socket = socket;

    void join() {
      final Map<String, String> payload = {'orderId': orderId};
      AppLogger.i('Track', 'emit order:track:join $payload');
      socket.emit('order:track:join', payload);
    }

    socket.onConnect((_) {
      AppLogger.i('Track', 'CONNECTED id=${socket.id}');
      join();
      onConnected();
    });
    // socket.io fires `connect` again after a reconnect, so the join above
    // also rejoins the room; joining here as well would duplicate it.
    socket.onReconnectAttempt((_) {
      AppLogger.i('Track', 'reconnecting');
      onReconnecting?.call();
    });
    socket.onDisconnect((reason) {
      AppLogger.i('Track', 'disconnected reason=$reason');
      if (reason != 'io client disconnect') onReconnecting?.call();
      if (reason == 'io server disconnect') socket.connect();
    });
    socket.onConnectError((error) {
      AppLogger.e('Track', 'connect_error', error);
      onError('Socket connect failed: $error');
    });

    socket.on('tracking:snapshot', (dynamic data) {
      AppLogger.i('Track', 'tracking:snapshot $data');
      try {
        onSnapshot(TrackingOrder.fromSnapshot(data));
      } catch (error) {
        AppLogger.e('Track', 'snapshot parse failed', error);
        onError('Could not read tracking snapshot');
      }
    });

    socket.on('location:update', (dynamic data) {
      _logLocationUpdate(data);
      try {
        onLocation(LocationUpdateEnvelope.fromDynamic(data));
      } catch (error) {
        AppLogger.e('Track', 'location:update parse failed', error);
      }
    });

    socket.on('destination:update', (dynamic data) {
      AppLogger.i('Track', 'destination:update $data');
      final Map<String, dynamic>? map = asStringKeyMap(data);
      final dynamic destination = map?['destination'] ?? data;
      try {
        onDestination(TrackingPlace.fromDynamic(destination));
      } catch (error) {
        AppLogger.e('Track', 'destination:update parse failed', error);
      }
    });

    socket.on('error', (dynamic data) {
      final Map<String, dynamic>? map = asStringKeyMap(data);
      final String message =
          map?['message']?.toString() ?? data?.toString() ?? 'Tracking error';
      AppLogger.e('Track', 'error', message);
      onError(message);
    });
  }

  void _logLocationUpdate(dynamic data) {
    final Map<String, dynamic>? map = asStringKeyMap(data);
    final Map<String, dynamic>? latest =
        asStringKeyMap(map?['latestLocation']) ?? map;
    AppLogger.i(
      'Track',
      'location:update {\n'
          '  latitude: ${latest?['latitude']},\n'
          '  longitude: ${latest?['longitude']},\n'
          '  accuracy: ${latest?['accuracy']},\n'
          '  heading: ${latest?['heading']},\n'
          '  speed: ${latest?['speed']},\n'
          '  timestamp: ${latest?['timestamp']},\n'
          '  receivedAt: ${latest?['receivedAt']}\n'
          '}',
    );
  }

  void disconnect() {
    final io.Socket? socket = _socket;
    _socket = null;
    socket?.dispose();
  }
}
