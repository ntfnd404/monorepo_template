import 'package:flutter/widgets.dart';

/// Provides an immutable dependency container to a widget subtree.
///
/// Unlike [DependencyGraphOwner], this widget does not own the dependency
/// graph or manage resource lifecycles. It only exposes [dependencies] to
/// descendant widgets through [of].
///
/// A scope notifies its dependants when the dependency container instance
/// changes. Mutating the existing container does not trigger notification.
final class DependencyScope<T extends Object> extends InheritedWidget {
  /// Creates a scope for [dependencies] and makes it available to descendants.
  const DependencyScope({
    required this.dependencies,
    required super.child,
    super.key,
  });

  /// The immutable dependency container exposed to descendant widgets.
  final T dependencies;

  /// Returns the nearest [DependencyScope] containing dependencies of type [T].
  ///
  /// Throws an assertion error if no matching scope exists above [context].
  ///
  /// The lookup is type-specific: a [DependencyScope] with another generic
  /// type is not considered a match.
  static T of<T extends Object>(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<DependencyScope<T>>();

    if (scope == null) {
      throw FlutterError(
        'DependencyScope<$T>.of() called with a context that does not contain '
        'a DependencyScope<$T>.\n'
        'Ensure that DependencyScope<$T> is an ancestor of the widget '
        'calling DependencyScope<$T>.of().',
      );
    }

    return scope.dependencies;
  }

  @override
  bool updateShouldNotify(DependencyScope<T> oldWidget) => !identical(
    dependencies,
    oldWidget.dependencies,
  );
}
