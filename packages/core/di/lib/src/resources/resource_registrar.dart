import 'dart:async' show FutureOr;

/// Releases one application-owned [resource].
typedef ResourceDisposer<R extends Object> = FutureOr<void> Function(
  R resource,
);

/// Registers disposable resources owned by one application dependency graph
/// build.
///
/// A dependency factory receives this construction-only capability instead of
/// the graph's private lifecycle ledger. Register each owned disposable
/// resource immediately after creating it. The graph becomes responsible for
/// releasing registered resources during teardown.
///
/// Borrowed resources, resources without a disposal requirement, and internals
/// owned by an already registered module must not be registered.
abstract interface class ResourceRegistrar {
  /// Registers an owned [resource] and returns it unchanged.
  ///
  /// The [disposer] is invoked during graph teardown in reverse registration
  /// order.
  ///
  /// Registering the same object identity twice, or registering after graph
  /// construction has closed, throws a privacy-safe [StateError].
  R register<R extends Object>(
    R resource,
    ResourceDisposer<R> disposer,
  );
}
