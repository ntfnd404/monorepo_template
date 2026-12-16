import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

void main() {
  group('configureUrlStrategy', () {
    test('completes without error using default mode on non-Web platforms', () {
      expect(configureUrlStrategy, returnsNormally);
    });

    test('completes without error for UrlStrategyMode.path', () {
      expect(
        () => configureUrlStrategy(UrlStrategyMode.path),
        returnsNormally,
      );
    });

    test('completes without error for UrlStrategyMode.hash', () {
      expect(
        () => configureUrlStrategy(UrlStrategyMode.hash),
        returnsNormally,
      );
    });
  });
}
