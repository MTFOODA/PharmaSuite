import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greencare/app/greencare_theme.dart';
import 'package:greencare/app/pharma_design.dart';

void main() {
  testWidgets(
    'Android glass entrance keeps translation without inherited opacity',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GreenCareTheme.create(Brightness.dark)
              .copyWith(platform: TargetPlatform.android),
          home: const Scaffold(
            body: PharmaGlassCard(
              child: Text('Native glass', key: ValueKey('native-glass')),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        find.ancestor(
          of: find.byKey(const ValueKey('native-glass')),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.byType(Transform), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();
    },
  );
  test(
    'theme extension interpolates glass colors without mutating endpoints',
    () {
      final middle = PharmaVisuals.light.lerp(PharmaVisuals.night, .5);
      expect(
        middle.canvas,
        Color.lerp(PharmaVisuals.light.canvas, PharmaVisuals.night.canvas, .5),
      );
      expect(middle.glass, isNot(PharmaVisuals.light.glass));
      expect(PharmaVisuals.light.dark, isFalse);
    },
  );
  testWidgets(
    'nested glass surfaces share one clipped blur instead of stacking filters',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GreenCareTheme.create(Brightness.dark),
          home: const Scaffold(
            body: PharmaGlassCard(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: PharmaGlassCard(child: Text('Nested surface')),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reduced motion makes loading static and high contrast removes glass transparency',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: GreenCareTheme.create(Brightness.dark),
          home: MediaQuery(
            data: const MediaQueryData(
              disableAnimations: true,
              highContrast: true,
              size: Size(390, 844),
            ),
            child: const Scaffold(
              body: PharmaGlassCard(child: PharmaSkeleton()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byType(ShaderMask), findsNothing);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
}
