import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

final class _FakeRouterDriver implements RouterDriver {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('RouterDriverScope', () {
    testWidgets(
      'provides RouterDriver via RouterDriverScope.of and context.router',
      (tester) async {
        final driver = _FakeRouterDriver();
        late RouterDriver resolvedViaOf;
        late RouterDriver resolvedViaExtension;

        await tester.pumpWidget(
          RouterDriverScope(
            driver: driver,
            child: Builder(
              builder: (context) {
                resolvedViaOf = RouterDriverScope.of(context);
                resolvedViaExtension = context.router;

                return const SizedBox.shrink();
              },
            ),
          ),
        );

        expect(resolvedViaOf, same(driver));
        expect(resolvedViaExtension, same(driver));
      },
    );

    testWidgets(
      'resolves the nearest ancestor RouterDriverScope when nested',
      (tester) async {
        final rootDriver = _FakeRouterDriver();
        final nestedDriver = _FakeRouterDriver();
        late RouterDriver resolvedDriver;

        await tester.pumpWidget(
          RouterDriverScope(
            driver: rootDriver,
            child: RouterDriverScope(
              driver: nestedDriver,
              child: Builder(
                builder: (context) {
                  resolvedDriver = context.router;

                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        );

        expect(resolvedDriver, same(nestedDriver));
      },
    );

    testWidgets(
      'throws FlutterError when RouterDriverScope is missing in context',
      (tester) async {
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              expect(
                () => RouterDriverScope.of(context),
                throwsA(isA<FlutterError>()),
              );
              expect(
                () => context.router,
                throwsA(isA<FlutterError>()),
              );

              return const SizedBox.shrink();
            },
          ),
        );
      },
    );

    testWidgets(
      'does not notify dependents when rebuilt with a new driver instance',
      (tester) async {
        final driver1 = _FakeRouterDriver();
        final driver2 = _FakeRouterDriver();
        var buildCount = 0;

        final child = Builder(
          builder: (context) {
            context.router;
            buildCount++;

            return const SizedBox.shrink();
          },
        );

        await tester.pumpWidget(
          RouterDriverScope(driver: driver1, child: child),
        );
        expect(buildCount, 1);

        await tester.pumpWidget(
          RouterDriverScope(driver: driver2, child: child),
        );
        expect(buildCount, 1);
      },
    );
  });
}
