import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../services/realtime/realtime_events.dart';
import '../../../../services/realtime/realtime_service.dart';

class RealtimeConnectionCubit extends Cubit<RealtimeConnectionStatus> {
  RealtimeConnectionCubit(this._realtime)
      : super(RealtimeConnectionStatus.disconnected) {
    _sub = _realtime.connectionStatus.listen(emit);
  }

  final RealtimeService _realtime;
  StreamSubscription<RealtimeConnectionStatus>? _sub;

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
