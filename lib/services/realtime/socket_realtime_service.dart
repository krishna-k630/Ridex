import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:uuid/uuid.dart';

import '../../core/config/env_config.dart';
import '../../core/utils/app_logger.dart';
import 'location_update_parser.dart';
import 'realtime_events.dart';
import 'realtime_service.dart';

/// Live Socket.IO client for the RideX / Trackzen customer gateway.
class SocketRealtimeService implements RealtimeService {
  SocketRealtimeService({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final StreamController<RealtimeConnectionStatus> _statusController =
      StreamController<RealtimeConnectionStatus>.broadcast();
  final StreamController<DriverLocationUpdate> _locationController =
      StreamController<DriverLocationUpdate>.broadcast();
  final StreamController<RideRealtimeEvent> _eventController =
      StreamController<RideRealtimeEvent>.broadcast();

  io.Socket? _socket;
  bool _connected = false;
  String? _joinedRideId;
  String? _authToken;
  int _sequence = 0;
  bool _listenersBound = false;
  final List<void Function()> _disposers = [];

  /// Partner captain emits `delivery:location`; customer brief uses
  /// `location:update`. Listen to both (and common aliases).
  static const List<String> _locationEventNames = [
    RealtimeEventNames.locationUpdate,
    'delivery:location',
    RealtimeEventNames.driverLocationUpdate,
    'location:updated',
    'partner:location',
    'partner:location:update',
    'order:location',
    'order:location:update',
  ];

  @override
  Stream<RealtimeConnectionStatus> get connectionStatus =>
      _statusController.stream;

  @override
  Stream<DriverLocationUpdate> get driverLocations =>
      _locationController.stream;

  @override
  Stream<RideRealtimeEvent> get rideEvents => _eventController.stream;

  @override
  bool get isConnected => _connected;

  bool get _hasRealEndpoint {
    final String url = EnvConfig.socketUrl.trim();
    return url.isNotEmpty &&
        !url.contains('ridex.local') &&
        !url.contains('localhost') &&
        !url.contains('127.0.0.1');
  }

  @override
  Future<void> connect({required String authToken}) async {
    if (!_hasRealEndpoint) {
      _statusController.add(RealtimeConnectionStatus.disconnected);
      throw StateError(
        'SocketRealtimeService refused connection: SOCKET_URL is not a live gateway.',
      );
    }

    _authToken = authToken;
    if (_socket != null && _connected) {
      AppLogger.i('Socket', 'Already connected — reuse existing socket');
      final String? joined = _joinedRideId;
      if (joined != null) {
        _emitJoin(joined);
      }
      return;
    }

    if (_socket != null) {
      await _tearDownSocket();
    }

    _statusController.add(RealtimeConnectionStatus.connecting);

    final String url = EnvConfig.socketUrl.trim().replaceAll(RegExp(r'/$'), '');
    final List<String> transports = EnvConfig.isNgrokHost
        ? <String>['websocket']
        : <String>['websocket', 'polling'];
    AppLogger.i(
      'Socket',
      'Connecting to $url transports=$transports authToken=${authToken.isNotEmpty}',
    );

    final Map<String, dynamic> auth = <String, dynamic>{
      if (authToken.isNotEmpty) 'token': authToken,
      'customerId': EnvConfig.backendCustomerId,
      'role': 'customer',
    };

    final io.Socket socket = io.io(
      url,
      io.OptionBuilder()
          .setTransports(transports)
          .enableForceNew()
          .enableAutoConnect()
          .enableReconnection()
          .setAuth(auth)
          .setExtraHeaders({
            if (EnvConfig.isNgrokHost)
              EnvConfig.ngrokSkipBrowserWarningHeader: 'true',
            if (authToken.isNotEmpty) 'Authorization': 'Bearer $authToken',
            'User-Agent': 'RideXCustomer/1.0',
          })
          .build(),
    );

    _socket = socket;
    _bindSocketListeners(socket);

    final Completer<void> ready = Completer<void>();
    late final void Function() removeConnect;
    late final void Function() removeError;

    removeConnect = socket.onConnect((_) {
      AppLogger.i('Socket', 'CONNECTED id=${socket.id}');
      if (!ready.isCompleted) ready.complete();
    });
    removeError = socket.onConnectError((error) {
      AppLogger.e('Socket', 'connect_error', error);
      if (!ready.isCompleted) {
        ready.completeError(StateError('Socket connect failed: $error'));
      }
    });

    if (socket.connected) {
      _connected = true;
      _statusController.add(RealtimeConnectionStatus.connected);
      AppLogger.i('Socket', 'Already live on create id=${socket.id}');
      removeConnect();
      removeError();
      return;
    }

    try {
      await ready.future.timeout(const Duration(seconds: 12));
      _connected = true;
      _statusController.add(RealtimeConnectionStatus.connected);
      AppLogger.i('Socket', 'Connect ready id=${socket.id}');
    } catch (error) {
      _connected = false;
      _statusController.add(RealtimeConnectionStatus.disconnected);
      AppLogger.e('Socket', 'Connect timeout/failed', error);
      rethrow;
    } finally {
      removeConnect();
      removeError();
    }
  }

  Future<void> _tearDownSocket() async {
    for (final void Function() dispose in _disposers) {
      try {
        dispose();
      } catch (_) {}
    }
    _disposers.clear();
    _listenersBound = false;
    _socket?.dispose();
    _socket = null;
    _connected = false;
  }

  void _bindSocketListeners(io.Socket socket) {
    if (_listenersBound) return;
    _listenersBound = true;

    _disposers.add(
      socket.onConnect((_) {
        _connected = true;
        _statusController.add(RealtimeConnectionStatus.connected);
        final String? rideId = _joinedRideId;
        if (rideId != null) {
          _emitJoin(rideId);
        }
      }),
    );

    _disposers.add(
      socket.onReconnectAttempt((_) {
        _statusController.add(RealtimeConnectionStatus.reconnecting);
      }),
    );

    _disposers.add(
      socket.onDisconnect((reason) {
        AppLogger.i('Socket', 'DISCONNECT reason=$reason');
        _connected = false;
        // Socket.IO reconnects by itself unless the disconnect was deliberate.
        final bool deliberate =
            reason == 'io client disconnect' ||
            reason == 'io server disconnect';
        _statusController.add(
          deliberate
              ? RealtimeConnectionStatus.disconnected
              : RealtimeConnectionStatus.reconnecting,
        );
        if (reason == 'io server disconnect') socket.connect();
      }),
    );

    _disposers.add(
      socket.on('error', (data) {
        AppLogger.e('Socket', 'server error event', data);
        _eventController.add(
          RideRealtimeEvent(
            name: 'error',
            rideId: _joinedRideId ?? '',
            eventId: _uuid.v4(),
            timestamp: DateTime.now(),
            sequence: ++_sequence,
            payload: {'raw': data?.toString()},
          ),
        );
      }),
    );

    _disposers.add(
      socket.on('tracking:snapshot', (dynamic data) {
        AppLogger.i('Socket', 'tracking:snapshot $data');
        _onLocationPayload(data, source: 'tracking:snapshot');
      }),
    );

    for (final String name in _locationEventNames) {
      _disposers.add(
        socket.on(name, (dynamic data) {
          AppLogger.i('Socket', 'on($name) fired');
          _onLocationPayload(data, source: 'on:$name');
        }),
      );
    }

    for (final String name in [
      RealtimeEventNames.rideAssigned,
      RealtimeEventNames.rideArriving,
      RealtimeEventNames.rideArrived,
      RealtimeEventNames.rideStarted,
      RealtimeEventNames.rideStatusUpdate,
      RealtimeEventNames.rideCompleted,
      RealtimeEventNames.rideCancelled,
      'partner:online',
      'partner:available',
      'partner:accepted',
      'partner:order:details',
      'customer:order:details',
      'join:success',
      'joined',
      'room:joined',
      'order:joined',
    ]) {
      _disposers.add(socket.on(name, (data) => _onRideEvent(name, data)));
    }

    // Debug visibility only. Location events are handled once, by their
    // named listener above; routing them here too delivered every fix twice.
    void anyHandler(String event, [dynamic data]) {
      AppLogger.i('Socket', 'ANY $event');
    }

    socket.onAny(anyHandler);
    _disposers.add(() => socket.offAny(anyHandler));
  }

  void _onLocationPayload(dynamic data, {String source = 'on'}) {
    final DateTime receivedAt = DateTime.now();
    final dynamic unwrapped = data is List && data.isNotEmpty
        ? data.first
        : data;
    _logLocationUpdate(unwrapped, source: source);
    final ParsedPartnerLocation? parsed = parsePartnerLocation(unwrapped);
    if (parsed == null) {
      AppLogger.e('Socket', 'location payload missing lat/lng');
      return;
    }

    // The rideId stays empty when the payload has none; the BLoC treats that
    // as the joined room. Ordering and duplicates are decided downstream by
    // GPS timestamp and the publisher's sequence, never by a local counter.
    final String rideId = parsed.orderId ?? '';
    if (!_locationController.isClosed) {
      _locationController.add(
        DriverLocationUpdate(
          rideId: rideId,
          eventId: _uuid.v4(),
          coordinates: parsed.coordinates,
          headingDegrees: parsed.headingDegrees,
          speedMps: parsed.speedMps,
          accuracyMeters: parsed.accuracyMeters,
          timestamp: parsed.timestamp,
          sequence: parsed.sequence ?? 0,
          captainId: parsed.captainId,
          hasHeading: parsed.hasHeading,
          hasSpeed: parsed.hasSpeed,
          receivedAt: receivedAt,
        ),
      );
    }
  }

  void _onRideEvent(String name, dynamic data) {
    final dynamic unwrapped = data is List && data.isNotEmpty
        ? data.first
        : data;
    final Map<String, dynamic> map = _asMap(unwrapped) ?? {};
    final String rideId =
        (map['orderId'] ?? map['rideId'] ?? _joinedRideId ?? '').toString();
    AppLogger.i('Socket', 'event $name rideId=$rideId data=$map');
    _eventController.add(
      RideRealtimeEvent(
        name: name,
        rideId: rideId,
        eventId: (map['eventId'] ?? _uuid.v4()).toString(),
        timestamp:
            DateTime.tryParse(map['timestamp']?.toString() ?? '') ??
            DateTime.now(),
        sequence: _toInt(map['sequence']) ?? ++_sequence,
        payload: map,
      ),
    );
  }

  @override
  Future<void> disconnect() async {
    _joinedRideId = null;
    await _tearDownSocket();
    _statusController.add(RealtimeConnectionStatus.disconnected);
  }

  @override
  Future<void> joinRideRoom(String rideId) async {
    _joinedRideId = rideId;
    if (_socket == null || !_connected) {
      AppLogger.i('Socket', 'join deferred until connect orderId=$rideId');
      return;
    }
    _emitJoin(rideId);
  }

  void _emitJoin(String rideId) {
    final io.Socket? socket = _socket;
    if (socket == null) return;

    final Map<String, dynamic> payload = {
      'orderId': rideId,
      'customerId': EnvConfig.backendCustomerId,
      'role': 'customer',
      if (_authToken != null && _authToken!.isNotEmpty) 'authToken': _authToken,
      if (_authToken != null && _authToken!.isNotEmpty) 'token': _authToken,
    };

    AppLogger.i('Socket', 'JOIN order:track:join payload=$payload');

    // Each join event once. The previous version sent customer:order:join
    // three times per (re)connect.
    socket.emit('order:track:join', {'orderId': rideId});
    socket.emit('order:join', payload);
    socket.emit('ride:join', {
      'orderId': rideId,
      'rideId': rideId,
      'customerId': EnvConfig.backendCustomerId,
    });
    socket.emitWithAck(
      'customer:order:join',
      payload,
      ack: (dynamic response) {
        AppLogger.i('Socket', 'JOIN ACK customer:order:join => $response');
      },
    );

    AppLogger.i(
      'Socket',
      'Emitted order:track:join — waiting for tracking:snapshot / location:update',
    );
  }

  @override
  Future<void> leaveRideRoom(String rideId) async {
    if (_joinedRideId == rideId) _joinedRideId = null;
    _socket?.emit('ride:leave', {'orderId': rideId, 'rideId': rideId});
    _socket?.emit('order:leave', {
      'orderId': rideId,
      'customerId': EnvConfig.backendCustomerId,
    });
    _socket?.emit('customer:order:leave', {
      'orderId': rideId,
      'customerId': EnvConfig.backendCustomerId,
    });
  }

  void _logLocationUpdate(dynamic data, {required String source}) {
    final Map<String, dynamic>? map = _asMap(data);
    if (map == null) {
      AppLogger.i('Socket', 'location:update ($source) raw=$data');
      return;
    }
    final Map<String, dynamic> gps = _asMap(map['latestLocation']) ?? map;
    AppLogger.i(
      'Socket',
      'location:update ($source) {\n'
          '  latitude: ${gps['latitude']},\n'
          '  longitude: ${gps['longitude']},\n'
          '  accuracy: ${gps['accuracy']},\n'
          '  heading: ${gps['heading']},\n'
          '  speed: ${gps['speed']},\n'
          '  timestamp: ${gps['timestamp']},\n'
          '  receivedAt: ${gps['receivedAt']}\n'
          '}',
    );
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, val) => MapEntry(key.toString(), val));
    }
    return null;
  }

  int? _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.round();
    if (value is String) return int.tryParse(value);
    return null;
  }

  Future<void> dispose() async {
    await disconnect();
    await _statusController.close();
    await _locationController.close();
    await _eventController.close();
  }
}
