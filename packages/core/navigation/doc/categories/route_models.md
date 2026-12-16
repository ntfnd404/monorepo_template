Declarative, library-agnostic data models used to describe the application's navigation tree.

## Route Hierarchy

All nodes in the navigation tree extend the sealed `RouteNode` class:

* **`FeatureRoute`**: Represents a standard screen destination with support for path/query parameters, typed payloads, nested `FeatureRoute.children`, route-level `FeatureRouteRedirect` guards, exit confirmation via `FeatureRouteExitGuard`, and shared DI/state wrappers via `FeatureScopeBuilder`.
* **`ShellTabRoute`**: Represents a persistent multi-tab navigation shell (such as a `NavigationBar` or `NavigationRail`) that manages multiple independent `ShellBranch` stacks.
* **`ShellBranch`**: Encapsulates an isolated navigation stack and state restoration scope for a single tab inside a `ShellTabRoute`.

## Route Guards & Scopes

* Use `FeatureScopeBuilder` to mount a feature-wide dependency scope once above a parent route and automatically dispose it when leaving the branch.
* Use `FeatureRouteRedirect` for synchronous or asynchronous access checks before entering a route.
* Use `FeatureRouteExitGuard` to intercept back navigation or unsaved-changes prompts before leaving a route.
