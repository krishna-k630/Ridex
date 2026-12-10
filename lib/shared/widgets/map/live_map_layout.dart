import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Measures what covers a full-screen live map: the top overlay (header and
/// ETA card) and the draggable bottom sheet.
///
/// The insets are reported as "settled" only once the sheet has stopped
/// moving, so the camera reframes once per resting height instead of on
/// every animation frame.
mixin LiveMapLayout<T extends StatefulWidget> on State<T> {
  final DraggableScrollableController sheet = DraggableScrollableController();

  /// Attach to the lowest top overlay (e.g. the ETA card).
  final GlobalKey topOverlayKey = GlobalKey();

  double sheetExtent = 0.28;
  EdgeInsets obstructions = EdgeInsets.zero;
  bool layoutSettled = false;
  Timer? _settleTimer;
  double _stackHeight = 0;

  void initLiveMapLayout(double initialExtent) {
    sheetExtent = initialExtent;
    sheet.addListener(_onSheetChanged);
  }

  void disposeLiveMapLayout() {
    _settleTimer?.cancel();
    sheet.removeListener(_onSheetChanged);
    sheet.dispose();
  }

  void _onSheetChanged() {
    if (!sheet.isAttached) return;
    final double next = sheet.size;
    if ((next - sheetExtent).abs() < 0.002) return;
    final bool expandedChanged = (next > 0.40) != (sheetExtent > 0.40);
    sheetExtent = next;
    if (layoutSettled || expandedChanged) {
      setState(() => layoutSettled = false);
    }
    _settleTimer?.cancel();
    _settleTimer = Timer(const Duration(milliseconds: 220), _measure);
  }

  /// Call from the screen's build with the full-screen stack constraints.
  void trackStackHeight(BoxConstraints constraints) {
    final double h = constraints.maxHeight;
    if ((h - _stackHeight).abs() < 0.5) return;
    _stackHeight = h;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted || _stackHeight <= 0) return;
    final MediaQueryData media = MediaQuery.of(context);
    double top = media.padding.top + 64;
    final RenderObject? box = topOverlayKey.currentContext?.findRenderObject();
    final RenderObject? stack = context.findRenderObject();
    if (box is RenderBox && box.hasSize && stack is RenderBox) {
      final Offset origin = box.localToGlobal(Offset.zero, ancestor: stack);
      top = origin.dy + box.size.height + 8;
    }
    final double extent = sheet.isAttached ? sheet.size : sheetExtent;
    final EdgeInsets next = EdgeInsets.fromLTRB(
      12,
      top,
      // Keep the right-hand map buttons from covering the bike.
      68,
      extent * _stackHeight,
    );
    if (next != obstructions || !layoutSettled) {
      setState(() {
        obstructions = next;
        layoutSettled = true;
      });
    }
  }
}
