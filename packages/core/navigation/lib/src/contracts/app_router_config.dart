import 'package:flutter/widgets.dart';

import 'router_driver.dart';

/// {@category contracts}
/// Encapsulates the assembled application router, exposing both the declarative
/// [RouterConfig] for [WidgetsApp.router] and the imperative [RouterDriver]
/// for dependency injection into BLoCs and coordinators.
abstract interface class AppRouterConfig {
  /// Configuration passed directly to `WidgetsApp.router` or
  /// `MaterialApp.router`.
  RouterConfig<Object> get config;

  /// Imperative navigation driver registered in the DI container.
  RouterDriver get driver;

  /// Releases underlying router resources and listeners.
  void dispose();
}
