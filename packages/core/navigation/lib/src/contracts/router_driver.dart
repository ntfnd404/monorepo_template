/// {@category contracts}
/// Abstracts imperative stack navigation and deep-link handling from concrete
/// routing implementations.
abstract interface class RouterDriver {
  /// Returns the current active route location (e.g., `/items/42`).
  String get currentLocation;

  /// Pushes a named route onto the navigation stack and completes with an
  /// optional result of type [T] when popped.
  Future<T?> pushNamed<T extends Object?>(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? payload,
  });

  /// Replaces the top-most route on the navigation stack with a named route.
  Future<T?> replaceNamed<T extends Object?>(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? payload,
  });

  /// Replaces the entire navigation stack with a named route (ideal for root
  /// tabs and auth state transitions).
  void goNamed(
    String name, {
    Map<String, String> pathParameters = const {},
    Map<String, String> queryParameters = const {},
    Object? payload,
  });

  /// Replaces the entire navigation stack with [location] (ideal for root tabs,
  /// auth state transitions, and deep links).
  void goLocation(
    String location, {
    Object? payload,
  });

  /// Dispatches an application-level semantic [uri] (e.g., from a push payload).
  void openUri(Uri uri);

  /// Returns whether the navigator can pop the top-most route.
  bool canPop();

  /// Removes the top-most route from the navigation stack with an optional [result].
  void pop<T extends Object?>([T? result]);

  /// Attempts to pop the top-most route if possible, respecting route pop guards.
  Future<bool> maybePop<T extends Object?>([T? result]);

  /// Pops routes repeatedly until the route with [routeName] becomes top-most.
  void popUntil(String routeName);
}
