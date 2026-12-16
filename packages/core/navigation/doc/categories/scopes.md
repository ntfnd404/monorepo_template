Widget tree integration utilities and platform URL configuration helpers.

## Widget Tree Access

* **`RouterDriverScope`**: An `InheritedWidget` placed near the root of the widget tree to expose the active `RouterDriver` without relying on a global service locator.
* **`RouterDriverBuildContextExtension`**: Provides the `context.router` shorthand getter for imperative navigation inside widget callbacks.

```dart
ElevatedButton(
  onPressed: () => context.router.pushNamed('item_detail', pathParameters: {'id': '42'}),
  child: const Text('Open Item'),
)
```

## Web URL Strategy

* **`configureUrlStrategy`**: Configures browser URL formatting on Web platforms using `UrlStrategyMode` (`path` or `hash`) while safely acting as a no-op on mobile and desktop targets. Call this before `runApp` during application bootstrap.
