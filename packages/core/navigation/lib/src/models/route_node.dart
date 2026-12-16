import 'dart:async' show FutureOr;

import 'package:flutter/widgets.dart';

import 'route_transition.dart';
import 'shell_branch.dart';

/// {@category route-models}
/// Builds a destination [Widget] for a [FeatureRoute].
///
/// Receives extracted route [params] and an optional [payload] object.
typedef FeatureRouteBuilder = Widget Function(
  Map<String, String> params,
  Object? payload,
);

/// {@category route-models}
/// Builds a persistent DI or state scope [Widget] wrapping [child] across this
/// route and all of its nested [FeatureRoute.children].
typedef FeatureScopeBuilder = Widget Function(Widget child);

/// {@category route-models}
/// Evaluates whether navigation to a [FeatureRoute] should be redirected to
/// another location.
///
/// Return a target location string (e.g., `'/unauthorized'`) to redirect, or
/// `null` to allow navigation to proceed.
typedef FeatureRouteRedirect = FutureOr<String?> Function(
  Map<String, String> params,
  Object? payload,
);

/// {@category route-models}
/// Intercepts attempts to pop or leave a [FeatureRoute] (including browser back
/// navigation on web).
///
/// Return `true` to allow leaving the route, or `false` to cancel navigation.
typedef FeatureRouteExitGuard = FutureOr<bool> Function();

/// {@category route-models}
/// Builds a persistent navigation shell [Widget] (`NavigationBar`,
/// `BottomNavigationBar`, `NavigationRail`, `NavigationDrawer`) around nested
/// tab navigation stacks.
typedef ShellTabRouteBuilder = Widget Function(
  Widget navigationShell,
  int currentIndex,
  ValueChanged<int> onTap,
);

/// {@category route-models}
/// A routing-library-agnostic node in the modular navigation tree.
sealed class const RouteNode();

/// {@category route-models}
/// A standard screen destination in the navigation tree.
///
/// Encapsulates screen configuration inside feature modules without coupling
/// them to a specific routing package.
///
/// Example:
/// ```dart
/// final itemRoutes = <FeatureRoute>[
///   FeatureRoute(
///     name: 'items_list',
///     path: '/items',
///     scopeBuilder: (child) => ItemsScope(child: child),
///     builder: (params, payload) => const ItemsListScreen(),
///     children: [
///       FeatureRoute(
///         name: 'item_detail',
///         path: ':itemId',
///         redirect: (params, _) => params['itemId'] == '0' ? '/items' : null,
///         builder: (params, payload) => ItemDetailScreen(
///           itemId: ArgumentError.checkNotNull(params['itemId'], 'itemId'),
///         ),
///       ),
///     ],
///   ),
/// ];
/// ```
final class FeatureRoute extends RouteNode {
  /// Creates a [FeatureRoute] configuration.
  const FeatureRoute({
    required this.name,
    required this.path,
    required this.builder,
    this.scopeBuilder,
    this.redirect,
    this.onExit,
    this.useRootNavigator = false,
    this.maintainState = true,
    this.transition = const PlatformRouteTransition(),
    this.children = const [],
  });

  /// The unique identifier used for named navigation.
  final String name;

  /// The URL path pattern for this route, such as `'/items'` or `':itemId'`.
  final String path;

  /// Builds the destination [Widget] for this route.
  final FeatureRouteBuilder builder;

  /// Optional wrapper that provides a feature-level scope (such as an
  /// [InheritedWidget] DI container) shared across this route and its
  /// [children].
  ///
  /// When provided, router adapters mount this scope once above the route
  /// subtree and dispose it when leaving the branch.
  final FeatureScopeBuilder? scopeBuilder;

  /// Optional route-level guard that redirects incoming navigation.
  final FeatureRouteRedirect? redirect;

  /// Optional guard invoked before leaving or popping this route.
  final FeatureRouteExitGuard? onExit;

  /// Whether this route should be pushed onto the root navigator instead of
  /// the nearest nested tab navigator (e.g., to cover a `NavigationBar`).
  final bool useRootNavigator;

  /// Whether the route should remain in memory when obscured by another route.
  final bool maintainState;

  /// The page transition animation used when navigating to this route.
  final RouteTransition transition;

  /// Nested sub-routes relative to this route's [path].
  final List<FeatureRoute> children;
}

/// {@category route-models}
/// A stateful shell route managing multiple independent navigation stacks
/// ([branches]), typically displayed with a `BottomNavigationBar` or
/// `NavigationRail`.
///
/// Example:
/// ```dart
/// final mainShell = ShellTabRoute(
///   builder: (navigationShell, currentIndex, onTap) => MainScaffold(
///     body: navigationShell,
///     currentIndex: currentIndex,
///     onTap: onTap,
///   ),
///   branches: [
///     ShellBranch(routes: FeedRoutes.routes),
///     ShellBranch(
///       routes: itemRoutes,
///       initialLocation: '/items',
///     ),
///     ShellBranch(routes: ProfileRoutes.routes),
///   ],
/// );
/// ```
final class ShellTabRoute extends RouteNode {
  /// Creates a [ShellTabRoute] configuration.
  const ShellTabRoute({
    required this.builder,
    required this.branches,
  });

  /// Builds the persistent shell UI wrapping `navigationShell`.
  final ShellTabRouteBuilder builder;

  /// Independent navigation stacks, one per tab.
  final List<ShellBranch> branches;
}
