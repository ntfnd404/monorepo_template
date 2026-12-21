/// Dependency graph construction and resource lifecycle management.
///
/// This library provides primitives for explicit dependency composition,
/// resource ownership, rollback and deterministic disposal.
///
/// It does not provide a service locator or automatic dependency resolution.
///
/// Typical usage:
/// 1. Construct application dependencies.
/// 2. Register owned resources.
/// 3. Seal the dependency graph.
/// 4. Pass dependencies to the application.
/// 5. Dispose the graph when the application terminates.
///
/// {@category Dependency Injection}
library;

export 'src/graph/dependency_graph.dart';
export 'src/graph/dependency_graph_builder.dart';
export 'src/resources/resource_disposal_exception.dart';
export 'src/resources/resource_registrar.dart';
export 'src/widgets/dependency_graph_owner.dart';
export 'src/widgets/dependency_scope.dart';
