import 'package:navigation/src/models/route_node.dart';

/// {@category contracts}
/// Contract for a feature-level route configurator.
///
/// Implementations accept explicit feature dependencies (such as external
/// navigator factories from `*_api` packages) in their constructors and
/// expose a uniform [buildRoutes] method for application assembly.
abstract interface class FeatureRoutesBuilder {
  /// Builds the declarative route subtree owned by this feature.
  List<FeatureRoute> buildRoutes();
}
