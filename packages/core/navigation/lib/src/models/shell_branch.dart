import 'package:flutter/widgets.dart';

import 'route_node.dart';

/// {@category route-models}
/// Configuration for a single independent navigation stack (tab) inside a
/// [ShellTabRoute].
///
/// Each branch maintains its own navigator state and route history.
final class const ShellBranch({
  /// The root routes available within this tab's navigator.
  required final List<FeatureRoute> routes,

  /// Optional initial URL location for this branch.
  ///
  /// Defaults to the path of the first route in [routes] if omitted.
  final String? initialLocation,

  /// Optional [GlobalKey] for direct imperative access to this tab's
  /// [NavigatorState] (e.g., popping to root when tapping the active tab).
  final GlobalKey<NavigatorState>? navigatorKey,

  /// Optional restoration scope ID for state restoration of this tab's stack.
  final String? restorationScopeId,

  /// Whether this branch should be eagerly built when the shell initializes
  /// rather than lazily on first selection.
  final bool preload = false,
}) {
  /// Creates a [ShellBranch] configuration.
  this;
}
