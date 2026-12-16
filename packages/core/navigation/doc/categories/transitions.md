Customizable, platform-independent page transition definitions for `FeatureRoute`.

## Available Transitions

All transition configurations inherit from the sealed `RouteTransition` class:

* **`PlatformRouteTransition`**: Uses the host platform's standard page transition (Material on Android, Cupertino on iOS/macOS). This is the default for `FeatureRoute`.
* **`FadeRouteTransition`**: Performs a simple cross-fade opacity animation with configurable forward and reverse durations.
* **`CustomRouteTransition`**: Allows feature modules to supply any custom animation via `RouteTransitionBuilder` along with modal barrier settings (`opaque`, `barrierDismissible`, `barrierColor`).

## Example

```dart
FeatureRoute(
  name: 'promo_modal',
  path: '/promo',
  transition: const FadeRouteTransition(
    transitionDuration: Duration(milliseconds: 250),
  ),
  builder: (params, payload) => const PromoScreen(),
)
```
