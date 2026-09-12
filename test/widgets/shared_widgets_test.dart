import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:casood/widgets/shared_widgets.dart';
import 'package:casood/theme/xakame_theme.dart';

void main() {
  group('AnimatedPrimaryButton', () {
    testWidgets('should display text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: Scaffold(
            body: AnimatedPrimaryButton(text: 'Bilow', onPressed: () {}),
          ),
        ),
      );

      expect(find.text('Bilow'), findsOneWidget);
    });

    testWidgets('should be tappable when onPressed is provided', (
      tester,
    ) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: Scaffold(
            body: AnimatedPrimaryButton(
              text: 'Riix',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Riix'));
      await tester.pumpAndSettle();
      expect(tapped, true);
    });

    testWidgets('should be disabled when onPressed is null', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: const Scaffold(
            body: AnimatedPrimaryButton(text: 'Disabled', onPressed: null),
          ),
        ),
      );

      expect(find.text('Disabled'), findsOneWidget);
    });

    testWidgets('should display icon when provided', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: Scaffold(
            body: AnimatedPrimaryButton(
              text: 'With Icon',
              icon: Icons.arrow_forward,
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
      expect(find.text('With Icon'), findsOneWidget);
    });
  });

  group('GlassCard', () {
    testWidgets('should render child widget', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: const Scaffold(body: GlassCard(child: Text('Card Content'))),
        ),
      );

      expect(find.text('Card Content'), findsOneWidget);
    });
  });

  group('StatTile', () {
    testWidgets('should display label, value, and icon', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: XakameTheme.theme,
          home: const Scaffold(
            body: StatTile(label: 'Sessions', value: '12', icon: Icons.timer),
          ),
        ),
      );

      expect(find.text('Sessions'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.byIcon(Icons.timer), findsOneWidget);
    });
  });
}
