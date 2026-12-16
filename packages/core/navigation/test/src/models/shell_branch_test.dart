import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

void main() {
  group('ShellBranch', () {
    final sampleRoute = FeatureRoute(
      name: 'profile',
      path: '/profile',
      builder: (_, _) => const SizedBox.shrink(),
    );

    test('has expected default values for optional fields', () {
      final branch = ShellBranch(routes: [sampleRoute]);

      expect(branch.routes, [sampleRoute]);
      expect(branch.initialLocation, isNull);
      expect(branch.navigatorKey, isNull);
      expect(branch.restorationScopeId, isNull);
      expect(branch.preload, isFalse);
    });

    test('retains all explicitly provided configuration properties', () {
      final navigatorKey = GlobalKey<NavigatorState>();

      final branch = ShellBranch(
        routes: [sampleRoute],
        initialLocation: '/profile/settings',
        navigatorKey: navigatorKey,
        restorationScopeId: 'profile_branch',
        preload: true,
      );

      expect(branch.routes, [sampleRoute]);
      expect(branch.initialLocation, '/profile/settings');
      expect(branch.navigatorKey, same(navigatorKey));
      expect(branch.restorationScopeId, 'profile_branch');
      expect(branch.preload, isTrue);
    });
  });
}
