import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart' if (dart.library.io) 'package:fixxev/core/config/noop_url_strategy.dart';

/// Configures the URL strategy to remove the hash (#) from the URL.
/// Usage: Call `configureUrlStrategy()` in `main.dart` before `runApp()`.
void configureUrlStrategy() {
  if (kIsWeb) {
    usePathUrlStrategy();
  }
}
