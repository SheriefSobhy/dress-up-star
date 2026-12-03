// Renders "Design your own dress" for reviewing (390 wide only).
//
//   flutter test tool/design_screenshots_test.dart
//
// Pictures are written to build/screenshots/ (or $SCREENSHOT_DIR).
import 'package:dress_up_star/art/doll_art.dart';
import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/models/game_item.dart';
import 'package:dress_up_star/models/outfit.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clothes_screenshots_test.dart' show look, sheet;
import 'screenshots_test.dart' show loadFonts, pumpApp, shot, tap;

/// A busy example dress for [shape].
DressDesign demoDesign(DesignShape shape, {int seed = 0}) => DressDesign(
  id: 'demo_${shape.name}',
  shape: shape,
  ops: [
    const FillOp(DesignArea.bodice, 7),
    const FillOp(DesignArea.skirt, 5),
    const FillOp(DesignArea.sleeves, 7),
    const FillOp(DesignArea.trim, 2),
    const PatternOp(DesignArea.skirt, ItemPattern.stars, 11),
    const PatternOp(DesignArea.bodice, ItemPattern.hearts, 0),
    StrokeOp(glitterPaint, 2, [
      for (var i = 0; i <= 12; i++) Offset(50 + i * 8.0, 250 + (i % 3) * 8.0),
    ]),
    StrokeOp(8, 1, [
      for (var i = 0; i <= 12; i++) Offset(60 + i * 6.0, 190 + (i % 2) * 5.0),
    ]),
    const StickerOp(DressSticker.bow, Offset(100, 216), 1),
    const StickerOp(DressSticker.flower, Offset(76, 275), 1),
    const StickerOp(DressSticker.gem, Offset(124, 285), 1),
    const StickerOp(DressSticker.heart, Offset(110, 195), 0),
    const StickerOp(DressSticker.lace, Offset(100, 318), 2),
    const StickerOp(DressSticker.flower, Offset(78, 180), 0),
  ],
);

void main() {
  GameMotion.idleAnimations = false;
  setUpAll(loadFonts);
  setUp(
    // ignore: invalid_use_of_visible_for_testing_member
    () => SharedPreferences.setMockInitialValues({
      GameSettings.scrollHintSeenKey: true,
      GameSettings.tutorialSeenKey: true,
    }),
  );

  screens();

  testWidgets('dress sheets', (tester) async {
    await sheet(tester, 'design_blank', [
      for (final s in DesignShape.values)
        look([]).wearDesign(DressDesign(id: 'b', shape: s)),
    ], columns: 6);
    await sheet(tester, 'design_demo', [
      for (final s in DesignShape.values) look([]).wearDesign(demoDesign(s)),
    ], columns: 6);
  });
}

/// A stroke across the dress, [fractions] of the canvas.
Future<void> _draw(WidgetTester tester, List<Offset> fractions) async {
  final rect = tester.getRect(find.byKey(const Key('dress_canvas')));
  Offset at(Offset f) =>
      rect.topLeft + Offset(rect.width * f.dx, rect.height * f.dy);
  final g = await tester.startGesture(at(fractions.first));
  for (final f in fractions.skip(1)) {
    await g.moveTo(at(f));
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await tester.pump();
}

void screens() {
  testWidgets('design screens at 390', (tester) async {
    await pumpApp(tester, const Size(390, 844));
    await shot(tester, 'design_main');
    await tap(tester, 'design_button');
    await shot(tester, 'design_step1');
    await tap(tester, 'shape_princess');
    await shot(tester, 'design_step2_blank');
    // Paint: fill, brush and glitter.
    await tap(tester, 'tool_bucket');
    await tap(tester, 'color_7');
    final canvas = tester.getRect(find.byKey(const Key('dress_canvas')));
    final fit = FitTransform(kDressFrame, canvas.size);
    await tester.tapAt(canvas.topLeft + fit.apply(const Offset(100, 190)));
    await tap(tester, 'color_5');
    await tester.tapAt(canvas.topLeft + fit.apply(const Offset(100, 270)));
    await tap(tester, 'color_2');
    await tester.tapAt(canvas.topLeft + fit.apply(const Offset(100, 336)));
    await tap(tester, 'color_0');
    await tester.tapAt(canvas.topLeft + fit.apply(kSleeveLeft));
    await tester.tapAt(canvas.topLeft + fit.apply(kSleeveRight));
    await tap(tester, 'tool_eraser');
    await tap(tester, 'brush_2');
    await tap(tester, 'color_11');
    await _draw(tester, const [
      Offset(0.3, 0.62),
      Offset(0.5, 0.7),
      Offset(0.7, 0.62),
    ]);
    await tap(tester, 'color_12');
    await tap(tester, 'brush_1');
    await _draw(tester, const [
      Offset(0.32, 0.8),
      Offset(0.5, 0.86),
      Offset(0.68, 0.8),
    ]);
    await shot(tester, 'design_step2_painted');
    await tap(tester, 'step_decorate');
    await tap(tester, 'area_bodice');
    await tap(tester, 'color_11');
    await tap(tester, 'pattern_hearts');
    await shot(tester, 'design_step3_patterns');
    await tap(tester, 'deco_sticker');
    await tap(tester, 'sticker_flower');
    await _draw(tester, const [Offset(0.5, 0.28), Offset(0.5, 0.55)]);
    await tap(tester, 'sticker_bigger');
    await shot(tester, 'design_step3_stickers');
    await tap(tester, 'design_save');
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, 'design_saved');
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await shot(tester, 'design_worn');
    await tap(tester, 'pose_button');
    await shot(tester, 'design_pose');
  });
}
