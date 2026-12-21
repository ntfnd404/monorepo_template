import 'dart:async';

import 'package:di/src/resources/resource_ledger.dart';

enum _OwnershipState {
  unclaimed,
  claimed,
  disposalRequested,
}

/// Owns one successfully constructed application dependency graph.
///
/// [dependencies] describes what downstream composition may use. The private
/// resource ledger exclusively owns app-lifetime cleanup. The graph is not a
/// dependency registry and provides no lookup API.
final class DependencyGraph<T extends Object> {
  DependencyGraph({
    required this.dependencies,
    required this._resources,
  });

  /// Application-facing dependencies.
  final T dependencies;

  final ResourceLedger _resources;

  _OwnershipState _ownershipState = _OwnershipState.unclaimed;

  /// Claims the graph for the single root lifecycle owner.
  ///
  /// This app-internal handoff exists because the Flutter owner is a separate
  /// Dart library. A graph can be claimed only once and cannot be claimed after
  /// disposal has been requested.
  void claimRootOwnership() {
    switch (_ownershipState) {
      case _OwnershipState.unclaimed:
        _ownershipState = _OwnershipState.claimed;

      case _OwnershipState.claimed:
        throw StateError(
          'The application dependency graph already has a root owner.',
        );

      case _OwnershipState.disposalRequested:
        throw StateError(
          'A disposing application dependency graph cannot be claimed.',
        );
    }
  }

  /// Releases every graph-owned resource exactly once.
  ///
  /// Concurrent and repeated calls from outside resource disposal return the
  /// exact same future, including after completion.
  ///
  /// Calling this method from within a registered resource disposer is
  /// forbidden because nested teardown can create ownership cycles and
  /// deadlocks. Such calls throw a [StateError] synchronously.
  Future<void> dispose() {
    _resources.rejectDisposalFromResourceDisposer();

    _ownershipState = _OwnershipState.disposalRequested;

    return _resources.dispose();
  }
}
