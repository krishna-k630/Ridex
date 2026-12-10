/// One queue for live-tracking camera commands.
///
/// A later request replaces one that has not started, so a fixed-zoom follow
/// cannot pile on top of a route-bounds fit.
class LiveCameraSession {
  bool busy = false;
  String? queuedSource;
  bool queuedForce = false;
  DateTime? lastAutomaticFit;
  DateTime? lastFit;

  /// Queues [source]. A manual gesture drops non-forced commands.
  bool request(
    String source, {
    bool force = false,
    required bool userExploring,
  }) {
    if (userExploring && !force) return false;
    queuedSource = source;
    if (force) queuedForce = true;
    return true;
  }

  ({String source, bool force})? take() {
    if (busy || queuedSource == null) return null;
    final String source = queuedSource!;
    final bool force = queuedForce;
    queuedSource = null;
    queuedForce = false;
    busy = true;
    return (source: source, force: force);
  }

  void finish() => busy = false;

  /// Coverage checks (route left the screen, or the remaining line got shorter)
  /// run at most once every 2.5 seconds. Opening, recenter, and stage changes
  /// do not use this gate.
  bool shouldRefit({
    required DateTime now,
    required bool outside,
    required bool shortened,
  }) {
    if (!outside && !shortened) return false;
    final DateTime? last = lastAutomaticFit;
    if (last != null && now.difference(last).inMilliseconds < 2500) {
      return false;
    }
    lastAutomaticFit = now;
    return true;
  }
}
