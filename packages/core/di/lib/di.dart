/// Explicit dependency graph construction and resource lifecycle management.
///
/// This library provides primitives for building dependency graphs,
/// managing resource ownership, rolling back failed construction and
/// disposing owned resources deterministically.
///
/// Dependency composition is explicit and controlled by the application.
/// This library does not provide a service locator or automatic dependency
/// resolution.
///
/// The application builds a dependency graph, registers owned resources
/// during construction and provides dependencies to the widget tree through
/// [DependencyScope]. [AppDependencyGraphOwner] manages the graph's lifecycle
/// and disposes its resources when the owning application lifecycle ends.
///
/// {@category Dependency Injection}
library;

export 'src/graph/dependency_graph.dart';
export 'src/graph/dependency_graph_builder.dart';
export 'src/resources/resource_disposal_exception.dart';
export 'src/resources/resource_registrar.dart';
export 'src/widgets/dependency_graph_owner.dart';
export 'src/widgets/dependency_scope.dart';
