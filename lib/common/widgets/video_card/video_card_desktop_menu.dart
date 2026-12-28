import 'dart:io';

import 'package:PiliPlusX/utils/desktop/new_window.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// 桌面端视频卡片右键菜单：Windows 上提供“在新窗口播放 / 保存封面”。
Future<void> showVideoCardDesktopMenu({
  required BuildContext context,
  required Offset globalPosition,
  String? playUrl,
  VoidCallback? onSaveCover,
}) async {
  if (!Platform.isWindows) return;
  final renderObject = Overlay.of(context).context.findRenderObject();
  if (renderObject is! RenderBox) return;
  final iconColor = Theme.of(context).colorScheme.onSurfaceVariant;
  final selected = await showMenu<String>(
    context: context,
    position: RelativeRect.fromRect(
      globalPosition & Size.zero,
      Offset.zero & renderObject.size,
    ),
    items: [
      if (playUrl != null && playUrl.isNotEmpty)
        PopupMenuItem<String>(
          value: 'new_window',
          height: 40,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.open_in_new, size: 16, color: iconColor),
              const SizedBox(width: 8),
              const Text('在新窗口播放', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
      if (onSaveCover != null)
        PopupMenuItem<String>(
          value: 'save_cover',
          height: 40,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.download_outlined, size: 16, color: iconColor),
              const SizedBox(width: 8),
              const Text('保存封面', style: TextStyle(fontSize: 13)),
            ],
          ),
        ),
    ],
  );
  if (selected == null) return;
  if (selected == 'new_window' && playUrl != null) {
    final ok = await DesktopNewWindow.open(playUrl);
    if (!ok) {
      SmartDialog.showToast('打开新窗口失败');
    }
  } else if (selected == 'save_cover') {
    onSaveCover?.call();
  }
}