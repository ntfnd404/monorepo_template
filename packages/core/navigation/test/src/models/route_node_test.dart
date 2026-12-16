import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

void main() {
  group('FeatureRoute', () {
    test('has expected default values when only required fields are provided', () {
      Widget builder(Map<String, String> params, Object? payload) => const SizedBox.shrink();

      final route = FeatureRoute(
        name: 'home',
        path: '/home',
        builder: builder,
      );

      expect(route, isA<RouteNode>());
      expect(route.name, 'home');
      expect(route.path, '/home');
      expect(route.builder, same(builder));
      expect(route.scopeBuilder, isNull);
      expect(route.redirect, isNull);
      expect(route.onExit, isNull);
      expect(route.useRootNavigator, isFalse);
      expect(route.maintainState, isTrue);
      expect(route.transition, isA<PlatformRouteTransition>());
      expect(route.children, isEmpty);
    });

    test('retains all explicitly provided configuration properties', () async {
      Widget scopeBuilder(Widget child) => child;
      String? redirect(Map<String, String> params, Object? payload) => '/login';
      Future<bool> onExit() async => false;
      const transition = FadeRouteTransition();

      final childRoute = FeatureRoute(
        name: 'detail',
        path: ':id',
        builder: (_, _) => const SizedBox.shrink(),
      );

      final route = FeatureRoute(
        name: 'items',
        path: '/items',
        builder: (_, _) => const SizedBox.shrink(),
        scopeBuilder: scopeBuilder,
        redirect: redirect,
        onExit: onExit,
        useRootNavigator: true,
        maintainState: false,
        transition: transition,
        children: [childRoute],
      );

      expect(route.scopeBuilder, same(scopeBuilder));
      expect(route.redirect, same(redirect));
      expect(await route.redirect!({}, null), '/login');
      expect(route.onExit, same(onExit));
      expect(await route.onExit!(), isFalse);
      expect(route.useRootNavigator, isTrue);
      expect(route.maintainState, isFalse);
      expect(route.transition, same(transition));
      expect(route.children, [childRoute]);
    });
  });

  group('ShellTabRoute', () {
    test('stores builder and tab branches', () {
      Widget shellBuilder(
        Widget navigationShell,
        int currentIndex,
        ValueChanged<int> onTap,
      ) => navigationShell;

      final branch = ShellBranch(
        routes: [
          FeatureRoute(
            name: 'feed',
            path: '/feed',
            builder: (_, _) => const SizedBox.shrink(),
          ),
        ],
      );

      final shellRoute = ShellTabRoute(
        builder: shellBuilder,
        branches: [branch],
      );

      expect(shellRoute, isA<RouteNode>());
      expect(shellRoute.builder, same(shellBuilder));
      expect(shellRoute.branches, [branch]);
    });
  });
}
