# navigation

Routing-library-agnostic navigation contracts, declarative route models, page transitions, and widget scopes for modular Flutter applications.

Decouples feature modules from concrete routing engines so feature teams can define routes, guards, DI scopes, and imperative navigation calls against clean, stable abstractions.

## Features

* **Imperative Navigation (`RouterDriver`)**: Push, replace, pop, and reset navigation stacks by route name or location, handle deep links (`openUri`), and return typed results without depending on a specific routing package.
* **Declarative Route Trees (`RouteNode`)**: Define screen destinations (`FeatureRoute`) and multi-tab navigation shells (`ShellTabRoute`, `ShellBranch`) independently of the underlying router implementation.
* **Route Guards & Feature Scopes**: Built-in support for synchronous/asynchronous entry redirects (`FeatureRouteRedirect`), exit/back guards (`FeatureRouteExitGuard`), and branch-scoped DI wrappers (`FeatureScopeBuilder`).
* **Customizable Page Transitions (`RouteTransition`)**: Configure platform-default (`PlatformRouteTransition`), cross-fade (`FadeRouteTransition`), or custom animations (`CustomRouteTransition`) per route.
* **Widget Tree Integration (`RouterDriverScope`)**: Expose `RouterDriver` to widgets via an `InheritedWidget` scope and the `context.router` extension without a global service locator.
* **Web URL Strategy (`configureUrlStrategy`)**: Configure `path` or `hash` browser URL formatting on Web with a safe no-op fallback on mobile and desktop platforms.

## Getting started

Add `navigation` to your `pubspec.yaml` dependencies:

```yaml
dependencies:
  navigation:
    path: ../path/to/navigation
```

*(Or reference it via your private Pub server / Git repository.)*

## Usage

### 1. Define feature routes

Implement `FeatureRoutesBuilder` inside a feature module to declare its routes, guards, and shared DI scope:

```dart
import 'package:flutter/widgets.dart';
import 'package:navigation/navigation.dart';

final class ItemsRoutesBuilder implements FeatureRoutesBuilder {
  const ItemsRoutesBuilder(this._repository);

  final ItemsRepository _repository;

  @override
  List<FeatureRoute> buildRoutes() => [
        FeatureRoute(
          name: 'items_list',
          path: '/items',
          scopeBuilder: (child) => ItemsScope(
            repository: _repository,
            child: child,
          ),
          builder: (params, payload) => const ItemsListScreen(),
          children: [
            FeatureRoute(
              name: 'item_detail',
              path: ':itemId',
              transition: const FadeRouteTransition(),
              redirect: (params, _) =>
                  params['itemId'] == '0' ? '/items' : null,
              onExit: () async => true,
              builder: (params, payload) => ItemDetailScreen(
                itemId: params['itemId']!,
              ),
            ),
          ],
        ),
      ];
}
```

### 2. Configure the application root

During app startup, configure the Web URL strategy (optional) and wrap your app in `RouterDriverScope` using the assembled `AppRouterConfig`:

```dart
import 'package:flutter/material.dart';
import 'package:navigation/navigation.dart';

void bootstrap(AppRouterConfig appRouter) {
  configureUrlStrategy(UrlStrategyMode.path);

  runApp(
    RouterDriverScope(
      driver: appRouter.driver,
      child: MaterialApp.router(
        routerConfig: appRouter.config,
      ),
    ),
  );
}
```

### 3. Navigate from widgets or BLoCs

Use `context.router` inside widgets or inject `RouterDriver` directly into BLoCs and coordinators:

```dart
// Inside a widget callback:
ElevatedButton(
  onPressed: () => context.router.pushNamed(
    'item_detail',
    pathParameters: {'itemId': '42'},
  ),
  child: const Text('Open Item'),
);

// Inside a BLoC or coordinator:
void onLogout(RouterDriver driver) {
  driver.goNamed('login');
}
```

## Architecture & API Documentation

The package API is organized into four main modules:

1. **Navigation Contracts**: `RouterDriver`, `FeatureRoutesBuilder`, `AppRouterConfig`
2. **Route Models**: `RouteNode`, `FeatureRoute`, `ShellTabRoute`, `ShellBranch`
3. **Page Transitions**: `RouteTransition`, `PlatformRouteTransition`, `FadeRouteTransition`, `CustomRouteTransition`
4. **Widget Scopes & URL Strategy**: `RouterDriverScope`, `RouterDriverBuildContextExtension`, `configureUrlStrategy`

To generate and preview the full HTML API documentation locally:

```bash
dart doc --validate-links
```
