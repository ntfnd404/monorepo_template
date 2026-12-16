/// Routing-library-agnostic navigation contracts, declarative route models,
/// page transitions, and widget scopes for modular Flutter applications.
///
/// Decouples feature modules from concrete routing engines using declarative
/// route trees ([FeatureRoute], [ShellTabRoute]) and an imperative
/// [RouterDriver] abstraction.
library;

export 'src/contracts/app_router_config.dart';
export 'src/contracts/feature_routes_builder.dart';
export 'src/contracts/router_driver.dart';
export 'src/models/route_node.dart';
export 'src/models/route_transition.dart';
export 'src/models/shell_branch.dart';
export 'src/scopes/router_driver_scope.dart';
export 'src/url_strategy/url_strategy.dart';
export 'src/url_strategy/url_strategy_mode.dart';
