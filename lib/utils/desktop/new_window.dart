import 'dart:io';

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