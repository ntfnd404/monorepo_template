import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

void main() {
  group('RouteTransition', () {
    test('PlatformRouteTransition has null durations by default', () {
      const transition = PlatformRouteTransition();

      expect(transition, isA<RouteTransition>());
      expect(transition.transitionDuration, isNull);
      expect(transition.reverseTransitionDuration, isNull);
    });

    test('FadeRouteTransition stores optional forward and reverse durations', () {
      const defaultFade = FadeRouteTransition();
      expect(defaultFade.transitionDuration, isNull);
      expect(defaultFade.reverseTransitionDuration, isNull);

      const customFade = FadeRouteTransition(
        transitionDuration: Duration(milliseconds: 300),
        reverseTransitionDuration: Duration(milliseconds: 150),
      );
      expect(
        customFade.transitionDuration,
        const Duration(milliseconds: 300),
      );
      expect(
        customFade.reverseTransitionDuration,
        const Duration(milliseconds: 150),
      );
    });

    test('CustomRouteTransition has expected defaults and stores parameters', () {
      Widget transitionsBuilder(
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
        Widget child,
      ) => child;

      final defaultCustom = CustomRouteTransition(
        transitionsBuilder: transitionsBuilder,
      );

      expect(defaultCustom, isA<RouteTransition>());
      expect(defaultCustom.transitionsBuilder, same(transitionsBuilder));
      expect(defaultCustom.transitionDuration, isNull);
      expect(defaultCustom.reverseTransitionDuration, isNull);
      expect(defaultCustom.opaque, isTrue);
      expect(defaultCustom.barrierDismissible, isFalse);
      expect(defaultCustom.barrierColor, isNull);

      const barrierColor = Color(0x80000000);
      final configuredCustom = CustomRouteTransition(
        transitionsBuilder: transitionsBuilder,
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        opaque: false,
        barrierDismissible: true,
        barrierColor: barrierColor,
      );

      expect(
        configuredCustom.transitionDuration,
        const Duration(milliseconds: 250),
      );
      expect(
        configuredCustom.reverseTransitionDuration,
        const Duration(milliseconds: 200),
      );
      expect(configuredCustom.opaque, isFalse);
      expect(configuredCustom.barrierDismissible, isTrue);
      expect(configuredCustom.barrierColor, barrierColor);
    });
  });
}
