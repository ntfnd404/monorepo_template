/// {@category scopes}
/// Defines how URLs are formatted in the browser address bar on Web platforms.
enum UrlStrategyMode {
  /// Clean path-based URLs (e.g., `example.com/items/42`).
  ///
  /// Requires server-side fallback routing to `index.html`.
  path,

  /// Fragment/hash-based URLs (e.g., `example.com/#/items/42`).
  ///
  /// Works on static file hosts without server rewrite rules.
  hash,
}
