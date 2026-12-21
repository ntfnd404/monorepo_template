import 'package:meta/meta.dart' show internal;

import 'url_strategy_mode.dart';

/// No-op implementation for non-Web platforms where browser URL strategies
/// do not apply.
@internal
void applyPlatformUrlStrategy(UrlStrategyMode mode) {}
