import 'package:di/src/graph/dependency_graph.dart';
import 'package:di/src/resources/resource_disposal_exception.dart';
import 'package:di/src/resources/resource_ledger.dart';
import 'package:di/src/resources/resource_registrar.dart';

/// Builds one dependency graph and its private resource ownership ledger.
///
/// If [dependenciesFactory] fails, all registered resources are disposed in
/// LIFO order. Cleanup failures are secondary and are passed to
/// [captureRollbackFailure]. The original construction error is rethrown with
/// its original stack trace.
Future<DependencyGraph<T>> buildDependencyGraph<T extends Object>({
  required Future<T> Function(ResourceRegistrar resources) dependenciesFactory,
  required ResourceRollbackFailureCollector captureRollbackFailure,
}) async {
  final resources = ResourceLedger();

  try {
    final dependencies = await dependenciesFactory(resources);
    resources.seal();

    return DependencyGraph<T>(
      dependencies: dependencies,
      resources: resources,
    );
  } catch (error, stackTrace) {
    resources.seal();

    await _rollback(
      resources,
      captureRollbackFailure: captureRollbackFailure,
    );

    Error.throwWithStackTrace(error, stackTrace);
  }
}

Future<void> _rollback(
  ResourceLedger resources, {
  required ResourceRollbackFailureCollector captureRollbackFailure,
}) async {
  try {
    await resources.dispose();
  } on ResourceDisposalException catch (error, stackTrace) {
    _captureRollbackFailureSafely(
      error,
      stackTrace,
      captureRollbackFailure: captureRollbackFailure,
    );
  } catch (error, stackTrace) {
    _captureRollbackFailureSafely(
      ResourceDisposalException(
        [
          ResourceDisposalFailure(
            error: error,
            stackTrace: stackTrace,
          ),
        ],
      ),
      stackTrace,
      captureRollbackFailure: captureRollbackFailure,
    );
  }
}

void _captureRollbackFailureSafely(
  ResourceDisposalException error,
  StackTrace stackTrace, {
  required ResourceRollbackFailureCollector captureRollbackFailure,
}) {
  try {
    captureRollbackFailure(
      error,
      stackTrace,
    );
  } on Object {
    // Rollback has no safe secondary reporting channel. A broken collector
    // must never replace or precede the primary graph-construction failure.
  }
}
