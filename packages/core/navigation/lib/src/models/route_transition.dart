import 'package:flutter/widgets.dart';

/// {@category transitions}
/// Builds a custom animated transition around [child] using [animation]
/// and [secondaryAnimation].
typedef RouteTransitionBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
);

/// {@category transitions}
/// A routing-library-agnostic description of a page transition animation.
///
/// Decouples transition definitions in feature modules from specific routing
/// implementations.
sealed class const RouteTransition({
  /// The duration of the forward transition.
  final Duration? transitionDuration,

  /// The duration of the reverse (pop) transition.
  final Duration? reverseTransitionDuration,
});

/// {@category transitions}
/// Uses the platform's default transition (e.g., Material or Cupertino).
final class PlatformRouteTransition extends RouteTransition {
  /// Creates a platform-default transition.
  const PlatformRouteTransition() : super();
}

/// {@category transitions}
/// A cross-fade opacity transition.
final class FadeRouteTransition extends RouteTransition {
  /// Creates a fade transition with optional [transitionDuration] and
  /// [reverseTransitionDuration].
  const FadeRouteTransition({
    super.transitionDuration,
    super.reverseTransitionDuration,
  });
}

/// {@category transitions}
/// A custom transition defined directly by a feature module using Flutter's
/// standard [Animation] primitives.
final class CustomRouteTransition extends RouteTransition {
  /// Creates a custom transition using [transitionsBuilder].
  const CustomRouteTransition({
    required this.transitionsBuilder,
    super.transitionDuration,
    super.reverseTransitionDuration,
    this.opaque = true,
    this.barrierDismissible = false,
    this.barrierColor,
  });

  /// Builds the transition widget tree around the destination screen.
  final RouteTransitionBuilder transitionsBuilder;

  /// Whether the route obscures previous routes when the transition completes.
  final bool opaque;

  /// Whether tapping the modal barrier dismisses the route.
  final bool barrierDismissible;

  /// The color to use for the modal barrier.
  final Color? barrierColor;
}
