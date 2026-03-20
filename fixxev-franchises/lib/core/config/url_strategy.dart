import 'url_strategy_stub.dart' if (dart.library.html) 'url_strategy_web.dart';

/// Configures the URL strategy to remove the hash (#) from the URL.
/// Usage: Call `configureUrlStrategy()` in `main.dart` before `runApp()`.
void configureUrlStrategy() {
  configureUrlStrategyImpl();
}
