import 'package:flutter/foundation.dart';

class PlatformHelper {
  static bool get isMobile {
    // On web, always show web version
    if (kIsWeb) return false;

    // On other platforms, detect based on platform
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  static bool get isWeb => kIsWeb;

  static bool get isDesktop {
    return defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }
}
