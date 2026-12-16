Core interfaces that decouple feature modules and application assembly from concrete routing implementations.

## Overview

* **`RouterDriver`**: The primary imperative navigation interface injected into BLoCs, coordinators, or UI layers to push, replace, pop routes, and handle deep links (`openUri`).
* **`FeatureRoutesBuilder`**: Implemented by each feature module to expose its declarative `FeatureRoute` tree to the application composition root without leaking internal screens or DI containers.
* **`AppRouterConfig`**: Returned by the concrete router adapter during app initialization, bundling the declarative `RouterConfig` (for `WidgetsApp.router`) and the `RouterDriver` instance together with lifecycle cleanup (`dispose`).

## Usage Pattern

```dart
final class ItemsRoutesBuilder implements FeatureRoutesBuilder {
  const ItemsRoutesBuilder(this._repository);

  final ItemsRepository _repository;

  @override
  List<FeatureRoute> buildRoutes() => [
        FeatureRoute(
          name: 'items',
          path: '/items',
          builder: (params, payload) => ItemsScreen(repository: _repository),
        ),
      ];
}
```
