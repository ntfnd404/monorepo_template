import 'package:flutter/widgets.dart';
import 'package:navigation/src/contracts/router_driver.dart';

/// {@category scopes}
/// Provides the active [RouterDriver] to the widget tree without a service locator.
///
/// The [driver] instance is expected to remain immutable for the lifetime of
/// this scope, as dependents are not notified of updates.
final class RouterDriverScope extends InheritedWidget {
  /// Creates a scope that exposes [driver] to descendant widgets.
  const RouterDriverScope({
    super.key,
    required this.driver,
    required super.child,
  });

  /// The navigation driver exposed to descendant widgets.
  final RouterDriver driver;

  /// Retrieves the nearest [RouterDriver] from the given [context].
  ///
  /// Throws an [AssertionError] in debug mode if no [RouterDriverScope] is
  /// present in the ancestor widget tree.
  static RouterDriver of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<RouterDriverScope>();
    if (scope == null) {
      throw FlutterError(
        'RouterDriverScope.of() called with a context that does not contain a '
        'RouterDriverScope.\n'
        'Ensure that RouterDriverScope is an ancestor of the widget calling '
        'RouterDriverScope.of() or context.router.',
      );
    }

    return scope.driver;
  }

  @override
  bool updateShouldNotify(RouterDriverScope oldWidget) => false;
}

/// {@category scopes}
/// Convenience extension for accessing [RouterDriver] directly from a
/// [BuildContext].
extension RouterDriverBuildContextExtension on BuildContext {
  /// Returns the active [RouterDriver] from the nearest [RouterDriverScope].
  RouterDriver get router => RouterDriverScope.of(this);
}
