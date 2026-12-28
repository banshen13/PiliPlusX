import 'dart:io';

import 'package:path/path.dart' as path;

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

  /// 新窗口运行期间一直占着 `window.lock` 的句柄，用来判断这个窗口是否还活着
  static RandomAccessFile? _lockFile;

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
      _acquireLock(dir);
      _storageDir = dir;
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// 创建并独占锁定 `window.lock`，进程活着就一直攥着不放
  static void _acquireLock(String dir) {
    try {
      final raf = File(
        path.join(dir, 'window.lock'),
      ).openSync(mode: FileMode.write);
      raf.lockSync(FileLock.exclusive);
      _lockFile = raf;
    } catch (_) {}
  }

  /// 看一个 `window_<pid>` 目录对应的窗口进程是否还活着：
  /// 能锁上它的 window.lock 就说明那个进程已经不在了
  static bool _isWindowAlive(Directory dir) {
    final lockFile = File(path.join(dir.path, 'window.lock'));
    if (!lockFile.existsSync()) return false;
    RandomAccessFile raf;
    try {
      raf = lockFile.openSync(mode: FileMode.append);
    } catch (_) {
      return true;
    }
    try {
      raf.lockSync(FileLock.exclusive);
      try {
        raf.unlockSync();
      } catch (_) {}
      try {
        raf.closeSync();
      } catch (_) {}
      return false;
    } catch (_) {
      try {
        raf.closeSync();
      } catch (_) {}
      return true;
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
      if (name == 'window_$pid') continue;
      if (_isWindowAlive(entity)) continue;
      try {
        entity.deleteSync(recursive: true);
      } catch (_) {}
    }
  }

  /// 窗口关闭时删除本窗口的临时存储目录
  static void cleanupStorage() {
    final dir = _storageDir;
    _storageDir = null;
    final lock = _lockFile;
    _lockFile = null;
    if (lock != null) {
      try {
        lock.unlockSync();
      } catch (_) {}
      try {
        lock.closeSync();
      } catch (_) {}
    }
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