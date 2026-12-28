import 'package:PiliPlusX/utils/storage_pref.dart';
import 'package:collection/collection.dart';
import 'package:flutter/rendering.dart' show Offset, Size;
import 'package:nativeapi/nativeapi.dart' as nativeapi;
import 'package:screen_retriever/screen_retriever.dart';

const _displayManager = nativeapi.DisplayManager.instance;

nativeapi.Rectangle calcWindowBounds() {
  final windowSize = Pref.windowSize;
  final offset = calcWindowPosition(windowSize);
  return nativeapi.Rectangle(
    x: offset.dx,
    y: offset.dy,
    width: windowSize.width,
    height: windowSize.height,
  );
}

Offset calcWindowPosition(Size windowSize) {
  final displays = _displayManager.getAll();
  final cursorPosition = _displayManager.getCursorPosition().toOffset();

  final currentDisplay =
      displays.firstWhereOrNull(
        (display) => (display.position.toOffset() & display.size.toSize())
            .contains(cursorPosition),
      ) ??
      _displayManager.getPrimary();

  if (currentDisplay == null) return .zero;

  final workArea = currentDisplay.workArea.toRect();

  final double visibleWidth = workArea.width;
  final double visibleHeight = workArea.height;

  final double visibleStartX = workArea.left;
  final double visibleStartY = workArea.top;

  final windowPosition = Pref.windowPosition;
  if (windowPosition != null) {
    try {
      final dx = windowPosition[0];
      final dy = windowPosition[1];
      if (dx >= visibleStartX &&
          dy >= visibleStartY &&
          dx < (visibleWidth - 30) &&
          dy < (visibleHeight - 30)) {
        return Offset(dx, dy);
      }
    } catch (_) {}
  }

  return Offset(
    visibleStartX + (visibleWidth / 2) - (windowSize.width / 2),
    visibleStartY + ((visibleHeight / 2) - (windowSize.height / 2)),
  );
}

/// 新窗口（“在新窗口播放”）的窗口位置：相对主窗口偏移一小段，
/// 并保证整个窗口落在所在显示器的工作区内。
nativeapi.Rectangle calcNewWindowBounds() {
  final base = calcWindowBounds();
  final baseWidth = base.width;
  final baseHeight = base.height;
  final center = Offset(
    base.x + baseWidth / 2,
    base.y + baseHeight / 2,
  );
  final displays = _displayManager.getAll();
  final currentDisplay =
      displays.firstWhereOrNull(
        (display) => (display.position.toOffset() & display.size.toSize())
            .contains(center),
      ) ??
      _displayManager.getPrimary();
  if (currentDisplay == null) {
    return base;
  }
  final workArea = currentDisplay.workArea.toRect();
  const shift = 48.0;
  var x = base.x + shift;
  var y = base.y + shift;
  if (x + baseWidth > workArea.right) {
    x = base.x - shift;
  }
  if (y + baseHeight > workArea.bottom) {
    y = base.y - shift;
  }
  if (x < workArea.left) {
    x = workArea.left;
  }
  if (y < workArea.top) {
    y = workArea.top;
  }
  return nativeapi.Rectangle(
    x: x,
    y: y,
    width: baseWidth,
    height: baseHeight,
  );
}
