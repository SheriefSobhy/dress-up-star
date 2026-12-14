import 'package:dress_up_star/data/game_config.dart';
import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/main.dart';
import 'package:dress_up_star/services/game_audio.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:dress_up_star/services/looks_storage.dart';
import 'package:dress_up_star/widgets/idle_hint.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  GameMotion.idleAnimations = false;

  test('shop_boots_gold costs 2 stars and is still the cheapest shop item', () {
    final boots = gameItems.firstWhere((i) => i.id == 'shop_boots_gold');
    expect(boots.price, 2);
    final prices = gameItems.where((i) => i.price > 0).map((i) => i.price);
    expect(prices.reduce((a, b) => a < b ? a : b), 2);
  });

  group('IdleHint timer', () {
    test('turns on after 20 seconds, off on touch, on again after 20', () {
      fakeAsync((async) {
        final idle = IdleHint()..poke();
        async.elapse(const Duration(seconds: 19));
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 1));
        expect(idle.active.value, isTrue);

        idle.poke(); // a touch
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 19));
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 1));
        expect(idle.active.value, isTrue);
        idle.dispose();
      });
    });

    test('repeats every 20 s while idle and stops on touch', () {
      fakeAsync((async) {
        final idle = IdleHint()..poke();
        final seen = <bool>[];
        idle.active.addListener(() => seen.add(idle.active.value));
        async.elapse(const Duration(seconds: 20));
        expect(idle.active.value, isTrue);
        async.elapse(const Duration(milliseconds: 2400));
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 19));
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 1));
        expect(idle.active.value, isTrue); // second wiggle
        async.elapse(const Duration(milliseconds: 2400));
        async.elapse(const Duration(seconds: 20));
        expect(idle.active.value, isTrue); // third wiggle
        expect(seen, [true, false, true, false, true]);

        idle.poke(); // touch stops it and restarts the wait
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 19));
        expect(idle.active.value, isFalse);
        idle.dispose();
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('a touch before 20 seconds restarts the wait', () {
      fakeAsync((async) {
        final idle = IdleHint()..poke();
        async.elapse(const Duration(seconds: 15));
        idle.poke();
        async.elapse(const Duration(seconds: 15));
        expect(idle.active.value, isFalse);
        async.elapse(const Duration(seconds: 5));
        expect(idle.active.value, isTrue);
        idle.dispose();
      });
    });
  });

  group('wiggle on the dress-up screen', () {
    setUp(
      () => SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
      }),
    );

    Future<void> open(WidgetTester tester, {bool lite = false}) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      GameMotion.lite.value = lite;
      addTearDown(() => GameMotion.lite.value = false);
      await tester.pumpWidget(
        DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play_button')));
      await tester.pumpAndSettle();
    }

    /// The active item turns (a rotation) only while it wiggles.
    bool wiggling(WidgetTester tester) {
      final active = find.byWidgetPredicate((w) => w is IdleWiggle && w.active);
      final turn = find.descendant(
        of: active,
        matching: find.byType(Transform),
      );
      if (turn.evaluate().isEmpty) return false;
      return tester.widget<Transform>(turn.first).transform.storage[1] != 0;
    }

    /// Steps time forward until the wiggle starts (max 25 s).
    Future<void> waitActive(WidgetTester tester) async {
      final on = find.byWidgetPredicate((w) => w is IdleWiggle && w.active);
      for (var i = 0; i < 250 && on.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    for (final lite in [false, true]) {
      testWidgets('wiggles at 20 s, stops on touch (lite: $lite)', (
        tester,
      ) async {
        await open(tester, lite: lite);
        expect(
          find.byWidgetPredicate((w) => w is IdleWiggle && w.active),
          findsNothing,
        );
        await waitActive(tester);
        expect(
          find.byWidgetPredicate((w) => w is IdleWiggle && w.active),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(wiggling(tester), isTrue);

        await tester.tap(find.byKey(const Key('category_hair')));
        await tester.pump();
        expect(
          find.byWidgetPredicate((w) => w is IdleWiggle && w.active),
          findsNothing,
        );
        await waitActive(tester);
        expect(
          find.byWidgetPredicate((w) => w is IdleWiggle && w.active),
          findsOneWidget,
        );
      });
    }

    testWidgets('no wiggle when the phone asks for less motion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await open(tester);
      await tester.pump(const Duration(seconds: 21));
      await tester.pump(const Duration(milliseconds: 200));
      expect(wiggling(tester), isFalse);
    });
  });
}
