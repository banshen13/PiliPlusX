import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:win32/win32.dart' as kernel32;

/// 多窗口：Windows 上以 `--new-window <url>` 启动新进程，直接打开指定视频。
class DesktopNewWindow {
  DesktopNewWindow._();

  static const String flag = '--new-window';

  /// 是否支持多窗口（目前仅 Windows）
  static bool get isSupported => Platform.isWindows;

  /// 当前进程是否是由“在新窗口播放”拉起的新窗口实例
  static bool isNewWindow = false;

  /// 新窗口实例启动后要打开的链接
  static String? launchUrl;

  /// 新窗口实例自己的存储目录（主窗口进程持有 Hive 文件锁，需独立目录）
  static String? _storageDir;

  static void init(List<String> args) {
    if (!isSupported) return;
    final index = args.indexOf(flag);
    if (index == -1) return;
    isNewWindow = true;
    final next = index + 1;
    if (next < args.length) {
      final url = args[next].trim();
      if (url.isNotEmpty) {
        launchUrl = url;
      }
    }
  }

  /// 给新窗口实例准备独立的存储目录：把主窗口的 hive 数据（账号、设置、
  /// 观看进度等）复制一份到 `window_<pid>`，避免两个进程抢同一份 .lock
  /// 文件导致新窗口初始化存储失败直接退出。
  static String? prepareStorage(String baseDir) {
    if (!isNewWindow) return null;
    try {
      _pruneStaleWindows(Directory(baseDir));
      final dir = path.join(baseDir, 'window_$pid');
      final dirEntity = Directory(dir);
      if (dirEntity.existsSync()) {
        dirEntity.deleteSync(recursive: true);
      }
      final hiveDst = path.join(dir, 'hive');
      Directory(hiveDst).createSync(recursive: true);
      final hiveSrc = Directory(path.join(baseDir, 'hive'));
      if (hiveSrc.existsSync()) {
        for (final entity in hiveSrc.listSync()) {
          if (entity is File && entity.path.endsWith('.hive')) {
            try {
              entity.copySync(path.join(hiveDst, path.basename(entity.path)));
            } catch (_) {}
          }
        }
      }
      _storageDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// 清理以前关掉的窗口残留的 `window_<pid>` 目录
  /// （关窗时 WebView 数据可能还没释放，删不掉一部分）
  static void _pruneStaleWindows(Directory baseDir) {
    if (!baseDir.existsSync()) return;
    for (final entity in baseDir.listSync()) {
      if (entity is! Directory) continue;
      final name = path.basename(entity.path);
      if (!name.startsWith('window_')) continue;
      final otherPid = int.tryParse(name.substring(7));
      if (otherPid == null || otherPid == pid) continue;
      if (_isPidAlive(otherPid)) continue;
      try {
        entity.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  static bool _isPidAlive(int targetPid) {
    // 0x1000 = PROCESS_QUERY_LIMITED_INFORMATION
    final handle = kernel32.OpenProcess(0x1000, false, targetPid);
    if (handle == 0) return false;
    kernel32.CloseHandle(handle);
    return true;
  }

  /// 窗口关闭时删除本窗口的临时存储目录
  static void cleanupStorage() {
    final dir = _storageDir;
    _storageDir = null;
    if (dir == null) return;
    try {
      final entity = Directory(dir);
      if (!entity.existsSync()) return;
      for (final child in entity.listSync()) {
        try {
          child.deleteSync(recursive: true);
        } catch (_) {}
      }
      try {
        entity.deleteSync();
      } catch (_) {}
    } catch (_) {}
  }

  /// 在新的应用窗口里打开 [url]（bilibili scheme 链接或 https 链接）
  static Future<bool> open(String url) async {
    if (!isSupported || url.isEmpty) return false;
    try {
      await Process.start(
        Platform.resolvedExecutable,
        [flag, url],
        mode: ProcessStartMode.detached,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}