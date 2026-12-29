// The words under the dress design buttons and the first-time pointing hand.
import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/l10n/app_strings.dart';
import 'package:dress_up_star/main.dart';
import 'package:dress_up_star/models/outfit.dart';
import 'package:dress_up_star/screens/design_screen.dart';
import 'package:dress_up_star/services/app_settings.dart';
import 'package:dress_up_star/services/designs_storage.dart';
import 'package:dress_up_star/services/game_audio.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:dress_up_star/services/looks_storage.dart';
import 'package:dress_up_star/widgets/tutorial_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _start(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String language = 'en',
  double textScale = 1,
  bool seen = false,
}) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    GameSettings.scrollHintSeenKey: true,
    GameSettings.tutorialSeenKey: true,
    AppSettings.languageKey: language,
    if (seen) GameSettings.designGuideSeenKey: true,
  });
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  // A status bar, as on a real phone.
  tester.view.padding = const FakeViewPadding(top: 24 * 3);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('play_button')));
  await tester.pumpAndSettle();
  await _tap(tester, 'design_button');
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _stroke(WidgetTester tester) async {
  final r = tester.getRect(find.byKey(const Key('dress_canvas')));
  await tester.dragFrom(
    Offset(r.left + r.width * 0.35, r.top + r.height * 0.7),
    Offset(r.width * 0.3, 0),
  );
  await tester.pumpAndSettle();
}

Finder get _hand => find.byType(PointingHand);

/// Where the hand is pointing.
Rect _pointsAt(WidgetTester tester) =>
    tester.widget<PointingHand>(_hand).targetOf()!;

void _expectPointsAt(WidgetTester tester, String key) {
  expect(
    _pointsAt(tester).center,
    offsetMoreOrLessEquals(tester.getCenter(find.byKey(Key(key))), epsilon: 1),
    reason: key,
  );
}

/// Every button is on screen, big enough, and its word is under it.
void _expectButtons(
  WidgetTester tester,
  Size size,
  Map<String, String> buttons,
) {
  final strings = tester.element(find.byType(DesignScreen));
  final words = AppStrings.wordsOf(AppStrings.of(strings).languageCode);
  // The size the decorate buttons had before they got words.
  final smallest = (size.width - 48) / 7;
  for (final MapEntry(:key, value: word) in buttons.entries) {
    final button = tester.getRect(find.byKey(Key(key)));
    expect(button.shortestSide, greaterThan(smallest - 0.1), reason: key);
    final text = find.descendant(
      of: find.byType(DesignScreen),
      matching: find.text(words[word]!),
    );
    expect(text, findsOneWidget, reason: word);
    final label = tester.getRect(text);
    expect(label.left, greaterThanOrEqualTo(0), reason: word);
    expect(label.right, lessThanOrEqualTo(size.width), reason: word);
    expect(label.bottom, lessThanOrEqualTo(size.height), reason: word);
    expect(label.center.dx, closeTo(button.center.dx, 2), reason: word);
    expect(label.center.dy, greaterThan(button.center.dy), reason: word);
  }
}

const _bars = {
  'design_close': 'designClose',
  'design_undo': 'designUndo',
  'design_save': 'designDone',
  'step_shape': 'designShape',
  'step_paint': 'paint',
  'step_decorate': 'decorate',
};

void main() {
  GameMotion.idleAnimations = false;

  test('every word is short, in both languages', () {
    for (final code in ['en', 'ar']) {
      final words = AppStrings.wordsOf(code);
      for (final key in words.keys.where(
        (k) => RegExp(
          '^(design[A-Z]|brush|tool|deco[A-Z]|area|pattern|sticker)',
        ).hasMatch(k),
      )) {
        expect(words[key]!.split(' ').length, 1, reason: '$code $key');
        expect(AppStrings.wordsOf('en').containsKey(key), isTrue);
        expect(AppStrings.wordsOf('ar').containsKey(key), isTrue);
      }
    }
  });

  for (final size in const [Size(320, 568), Size(360, 640)]) {
    for (final language in ['en', 'ar']) {
      testWidgets('words fit ${size.width.round()}x${size.height.round()}, '
          '$language, large text', (tester) async {
        await _start(tester, size: size, language: language, textScale: 2);
        expect(tester.takeException(), isNull);
        await _tap(tester, 'shape_gown');
        _expectButtons(tester, size, {
          ..._bars,
          'brush_0': 'brushSmall',
          'brush_1': 'brushMiddle',
          'brush_2': 'brushBig',
          'tool_bucket': 'toolFill',
          'tool_eraser': 'toolEraser',
        });
        // The dress still has room to paint on.
        expect(
          tester.getSize(find.byKey(const Key('dress_canvas'))).height,
          greaterThan(110),
        );
        await _tap(tester, 'step_decorate');
        _expectButtons(tester, size, {
          ..._bars,
          'deco_pattern': 'decoPattern',
          'deco_sticker': 'decoSticker',
          'area_bodice': 'areaBodice',
          'area_skirt': 'areaSkirt',
          'area_sleeves': 'areaSleeves',
          'area_trim': 'areaTrim',
          'pattern_dots': 'patternDots',
          'pattern_stars': 'patternStars',
          'pattern_hearts': 'patternHearts',
          'pattern_stripes': 'patternStripes',
        });
        await _tap(tester, 'deco_sticker');
        _expectButtons(tester, size, {
          ..._bars,
          'deco_pattern': 'decoPattern',
          'deco_sticker': 'decoSticker',
          'sticker_smaller': 'stickerSmaller',
          'sticker_bigger': 'stickerBigger',
          'sticker_remove': 'stickerRemove',
          'sticker_bow': 'stickerBow',
          'sticker_flower': 'stickerFlower',
          'sticker_gem': 'stickerGem',
          'sticker_lace': 'stickerLace',
          'sticker_heart': 'stickerHeart',
        });
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('tapping a word works like its button', (tester) async {
    await _start(tester, seen: true);
    await _tap(tester, 'shape_aline');
    await tester.tap(find.text('Decorate'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pattern_dots')), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(DesignScreen), findsNothing);
  });

  testWidgets('the hand leads: shape, paint, decorate, done; then never '
      'again', (tester) async {
    await _start(tester);
    _expectPointsAt(tester, 'shape_princess');
    await _tap(tester, 'shape_party'); // Any shape will do.
    expect(tester.widget<PointingHand>(_hand).swipe, isTrue);
    expect(
      tester
          .getRect(find.byKey(const Key('dress_canvas')))
          .contains(_pointsAt(tester).center),
      isTrue,
    );
    // It hides while she draws.
    final canvas = tester.getRect(find.byKey(const Key('dress_canvas')));
    final g = await tester.startGesture(canvas.center);
    await tester.pump();
    expect(_hand, findsNothing);
    await g.up();
    await tester.pumpAndSettle();
    _expectPointsAt(tester, 'step_decorate');
    // Undo: back to painting.
    await _tap(tester, 'design_undo');
    expect(tester.widget<PointingHand>(_hand).swipe, isTrue);
    await _stroke(tester);
    await _tap(tester, 'step_decorate');
    _expectPointsAt(tester, 'pattern_dots');
    await _tap(tester, 'deco_sticker');
    _expectPointsAt(tester, 'sticker_bow');
    await _tap(tester, 'sticker_bow');
    _expectPointsAt(tester, 'design_save');

    await tester.tap(find.byKey(const Key('design_save')));
    await tester.pump();
    expect(_hand, findsNothing);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pumpAndSettle();
    expect((await DesignsStorage().load()).length, 1);
    expect(await GameSettings.designGuideSeen(), isTrue);

    await _tap(tester, 'design_button');
    if (find.byKey(const Key('new_design_card')).evaluate().isNotEmpty) {
      await _tap(tester, 'new_design_card');
    }
    expect(find.byType(DesignScreen), findsOneWidget);
    expect(_hand, findsNothing);
  });

  testWidgets('skipping paint sends the hand back to the paint tab', (
    tester,
  ) async {
    await _start(tester);
    await _tap(tester, 'shape_aline');
    await _tap(tester, 'step_decorate');
    _expectPointsAt(tester, 'step_paint');
    await _tap(tester, 'pattern_dots');
    _expectPointsAt(tester, 'design_save');
  });

  testWidgets('closing without saving keeps the hand for next time', (
    tester,
  ) async {
    await _start(tester);
    await _tap(tester, 'shape_aline');
    await _tap(tester, 'design_close');
    expect(await GameSettings.designGuideSeen(), isFalse);
    await _tap(tester, 'design_button');
    expect(_hand, findsOneWidget);
  });

  testWidgets('the hand stands still in lite mode and lets touches through', (
    tester,
  ) async {
    GameMotion.idleAnimations = true;
    GameMotion.lite.value = true;
    addTearDown(() {
      GameMotion.idleAnimations = false;
      GameMotion.lite.value = false;
    });
    // Only the design screen: the rest of the game keeps moving.
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: DesignScreen(audio: SilentGameAudio(), storage: DesignsStorage()),
      ),
    );
    // Settles: nothing loops.
    await tester.pumpAndSettle();
    expect(_hand, findsOneWidget);
    // Tap right where the hand is.
    await _tap(tester, 'shape_${DesignShape.values.first.name}');
    expect(find.byKey(const Key('dress_canvas')), findsOneWidget);
  });

  test('replay and reset bring the hand back', () async {
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    await GameSettings.markDesignGuideSeen();
    await GameSettings.setTutorialSeen(true);
    expect(await GameSettings.designGuideSeen(), isTrue);
    await GameSettings.setTutorialSeen(false);
    expect(await GameSettings.designGuideSeen(), isFalse);
    await GameSettings.markDesignGuideSeen();
    await GameSettings.resetProgress();
    expect(await GameSettings.designGuideSeen(), isFalse);
  });
}
