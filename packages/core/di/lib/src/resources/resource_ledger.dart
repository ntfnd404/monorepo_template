import 'dart:async';
import 'dart:collection' show HashSet;

import 'package:di/src/resources/resource_disposal_exception.dart';
import 'package:di/src/resources/resource_registrar.dart';
import 'package:meta/meta.dart' show internal;

enum _ResourceLedgerState {
  accepting,
  sealed,
  disposing,
  disposed,
}

@internal
final class ResourceLedger implements ResourceRegistrar {
  /// Shared Zone key used to identify execution within any resource disposer.
  ///
  /// Must be static so all [ResourceLedger] instances use the same key.
  /// This allows a graph to detect disposal attempts initiated from a disposer
  /// belonging to another graph, preventing nested teardown and ownership cycles.
  static final Object _resourceDisposerZoneKey = Object();

  final Set<Object> _resources = HashSet<Object>.identity();
  final List<FutureOr<void> Function()> _disposers = <FutureOr<void> Function()>[];

  _ResourceLedgerState _state = _ResourceLedgerState.accepting;
  Future<void>? _disposeFuture;

  @override
  R register<R extends Object>(
    R resource,
    ResourceDisposer<R> disposer,
  ) {
    if (_state != _ResourceLedgerState.accepting) {
      throw StateError(
        'Cannot register a resource after graph construction has closed.',
      );
    }

    if (!_resources.add(resource)) {
      throw StateError(
        'The same resource identity cannot be registered more than once.',
      );
    }

    _disposers.add(() => disposer(resource));

    return resource;
  }

  void seal() {
    switch (_state) {
      case _ResourceLedgerState.accepting:
        _state = _ResourceLedgerState.sealed;

      case _ResourceLedgerState.sealed:
        return;

      case _ResourceLedgerState.disposing:
      case _ResourceLedgerState.disposed:
        throw StateError(
          'Cannot seal a resource ledger in its current state.',
        );
    }
  }

  /// Prevents graph disposal from being initiated within a resource disposer.
  ///
  /// Throws a [StateError] synchronously when called from the execution zone
  /// of a registered resource disposer.
  ///
  /// This guard prevents nested graph teardown, which could create ownership
  /// cycles and deadlocks.
  void rejectDisposalFromResourceDisposer() {
    if (Zone.current[_resourceDisposerZoneKey] == true) {
      throw StateError(
        'A resource disposer cannot dispose an application dependency graph.',
      );
    }
  }

  Future<void> dispose() {
    final existingFuture = _disposeFuture;
    if (existingFuture != null) {
      return existingFuture;
    }

    switch (_state) {
      case _ResourceLedgerState.accepting:
      case _ResourceLedgerState.sealed:
        _state = _ResourceLedgerState.disposing;

      case _ResourceLedgerState.disposing:
      case _ResourceLedgerState.disposed:
        throw StateError(
          'The resource ledger has an invalid lifecycle state.',
        );
    }

    final completer = Completer<void>();

    final disposalFuture = completer.future;
    _disposeFuture = disposalFuture;

    unawaited(_completeDisposal(completer));

    return disposalFuture;
  }

  Future<void> _completeDisposal(
    Completer<void> completer,
  ) async {
    try {
      await _disposeResources();

      _state = _ResourceLedgerState.disposed;
      completer.complete();
    } catch (error, stackTrace) {
      _state = _ResourceLedgerState.disposed;
      completer.completeError(error, stackTrace);
    }
  }

  Future<void> _disposeResources() async {
    final failures = <ResourceDisposalFailure>[];

    try {
      for (final dispose in _disposers.reversed) {
        try {
          await runZoned<FutureOr<void>>(
            dispose,
            zoneValues: <Object, bool>{
              _resourceDisposerZoneKey: true,
            },
          );
        } catch (error, stackTrace) {
          failures.add(
            ResourceDisposalFailure(
              error: error,
              stackTrace: stackTrace,
            ),
          );
        }
      }

      if (failures.isNotEmpty) {
        throw ResourceDisposalException(failures);
      }
    } finally {
      _resources.clear();
      _disposers.clear();
    }
  }
}
