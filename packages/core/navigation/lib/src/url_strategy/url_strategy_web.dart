import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:meta/meta.dart' show internal;

import 'url_strategy_mode.dart';

/// Applies the selected Flutter Web URL [mode] via `flutter_web_plugins`.
@internal
void applyPlatformUrlStrategy(UrlStrategyMode mode) {
  switch (mode) {
    case UrlStrategyMode.path:
      usePathUrlStrategy();
    case UrlStrategyMode.hash:
      setUrlStrategy(const HashUrlStrategy());
  }
}
