import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nemu/app.dart';
import 'package:nemu/core/game.dart';
import 'package:nemu/core/palette.dart';
import 'package:nemu/core/scenery.dart';
import 'package:nemu/core/ui.dart';

import 'fixture.dart';

void main() {
  test('neutral surfaces and square controls throughout the day', () {
    // Titanium is the coolest grey in the base palette (#858C95).
    const maxChannelSpread = (0x95 - 0x85) / 255;
    for (final light in Daylight.values) {
      final data = theme(light);
      final colors = data.colorScheme;
      for (final color in [
        data.scaffoldBackgroundColor,
        colors.surface,
        colors.primary,
        colors.secondary,
        colors.tertiary,
        colors.onTertiary,
        colors.primaryContainer,
        colors.secondaryContainer,
        Color(light.zenith),
        Color(light.horizon),
        ...regionColors,
        ...regionTints,
      ]) {
        final channels = [color.r, color.g, color.b]..sort();
        expect(
          channels.last - channels.first,
          lessThanOrEqualTo(maxChannelSpread),
          reason: '$light $color',
        );
      }
      for (final shape in [
        data.filledButtonTheme.style!.shape!.resolve({}),
        data.textButtonTheme.style!.shape!.resolve({}),
        data.chipTheme.shape,
        data.dialogTheme.shape,
        data.bottomSheetTheme.shape,
      ]) {
        expect(
          (shape as RoundedRectangleBorder).borderRadius,
          BorderRadius.zero,
        );
      }
      final input = data.inputDecorationTheme.border! as OutlineInputBorder;
      expect(input.borderRadius, BorderRadius.zero);
    }
  });

  test('local palette boundaries and action contrast', () {
    expect(
      [
        for (final h in [4, 5, 10, 11, 15, 16, 18, 19, 23])
          Daylight.at(h).label,
      ],
      [
        'Malam',
        'Pagi',
        'Pagi',
        'Siang',
        'Siang',
        'Senja',
        'Senja',
        'Malam',
        'Malam',
      ],
    );
    expect(Daylight.values.map((d) => d.page).toSet(), hasLength(4));
    expect(Daylight.values.map((d) => d.neon).toSet(), hasLength(4));
    for (final light in Daylight.values) {
      expect(
        (Color(light.neon).computeLuminance() + .05) /
            (Color(light.ink).computeLuminance() + .05),
        greaterThanOrEqualTo(4.5),
      );
      for (final tone in [light.primary, light.secondary]) {
        expect(
          1.05 / (Color(tone).computeLuminance() + .05),
          greaterThanOrEqualTo(4.5),
        );
      }
    }
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('atlas controls and changing light at text scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      var hour = 8;
      final game = Game(
        Memory(),
        sensor: FakeSteps(),
        clock: () => DateTime(2026, 12, 27, hour),
      );
      await game.rename('Mochi');
      await game.skip();
      await game.motion();
      await t.pumpWidget(Nemu(game));
      expect(find.text('mochi'), findsOneWidget);
      expect(game.name, 'Mochi');
      expect(find.byType(Icon), findsNothing);
      await t.tap(find.text('jelajah'));
      await t.pumpAndSettle();
      expect(find.byType(Icon), findsNothing);
      for (final label in [
        'jelajah dari rumah',
        'jalan bersama',
        'scan benda',
      ]) {
        final button = find.widgetWithText(FilledButton, label);
        if (scale != 1) {
          await t.ensureVisible(button);
          await t.pumpAndSettle();
        }
        expect(button.hitTestable(), findsOneWidget);
        expect(
          t.getRect(button).bottom,
          lessThanOrEqualTo(
            t.getTopLeft(find.widgetWithText(InkWell, 'jelajah').last).dy,
          ),
        );
      }
      await t.drag(find.byType(ListView), const Offset(0, 800));
      await t.pumpAndSettle();
      hour = 17;
      await t.pump(const Duration(minutes: 1));
      await t.pumpAndSettle();
      expect(
        Theme.of(t.element(find.byType(Scaffold))).colorScheme.primary,
        Color(Daylight.sunset.primary),
      );
      final painters = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<DistrictMap>();
      expect(painters.single.hour, 17);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }
}
