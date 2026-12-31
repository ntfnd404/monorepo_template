Core interfaces that decouple feature modules and application assembly from concrete routing implementations.

## Overview

* **`RouterDriver`**: The primary imperative navigation interface injected into BLoCs, coordinators, or UI layers to push, replace, pop routes, and handle deep links (`openUri`).
* **`AppRouter`**: Returned by the concrete router adapter during app initialization, bundling the declarative `RouterConfig` (for `WidgetsApp.router`) and the `RouterDriver` instance together with lifecycle cleanup (`dispose`).

## Usage Pattern

Each feature module exposes a top-level `build...Routes` function returning its declarative `RouteNode` tree without leaking internal screens or DI containers:

```dart
List<RouteNode> buildItemsRoutes() => [
      FeatureRoute(
        name: 'items',
        path: '/items',
        builder: (params, payload) => const ItemsScope(
          child: ItemsScreen(),
        ),
      ),
    ];
```
