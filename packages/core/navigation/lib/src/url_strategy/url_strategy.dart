import 'url_strategy_mode.dart';
import 'url_strategy_stub.dart' if (dart.library.js_interop) 'url_strategy_web.dart';

/// {@category scopes}
/// Configures Flutter's process-global browser URL representation using [mode].
///
/// Defaults to [UrlStrategyMode.path], which requires the web server to rewrite
/// direct requests to the Flutter entry document (`index.html`). Non-Web
/// platforms safely ignore this call.
void configureUrlStrategy([
  UrlStrategyMode mode = UrlStrategyMode.path,
]) => applyPlatformUrlStrategy(mode);
