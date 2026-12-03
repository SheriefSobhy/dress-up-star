// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the Ramadan & Eid pack for reviewing the art (390 wide only).
//
//   flutter test tool/eid_screenshots_test.dart --plain-name "eid sheets"
//   flutter test tool/eid_screenshots_test.dart --plain-name "eid screens"
//   flutter test tool/eid_screenshots_test.dart --plain-name "eid room"
//
// Run them one at a time (art caches are shared between tests).
// Pictures are written to build/screenshots/ (or $SCREENSHOT_DIR).
import 'dart:convert';

import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/data/game_config.dart';
import 'package:dress_up_star/data/room_config.dart';
import 'package:dress_up_star/models/outfit.dart';
import 'package:dress_up_star/models/room.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:dress_up_star/services/rewards.dart';
import 'package:dress_up_star/services/game_audio.dart';
import 'package:dress_up_star/services/room_storage.dart';
import 'package:dress_up_star/widgets/challenge_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clothes_screenshots_test.dart' show idsOf, look, sheet;
import 'room_screenshots_test.dart' show capture;
import 'screenshots_test.dart'
    show loadFonts, poseGrid, pumpApp, rootKey, tap, tapInRow;

List<String> eidIds(String category) => [
  for (final id in idsOf(category))
    if (findItem(id)!.themes.contains(ChallengeTheme.eid)) id,
];

const List<String> hijabIds = [
  'hijab_wrap',
  'hijab_flower',
  'hijab_sporty',
  'hijab_sparkle',
  'hijab_bow',
  'hijab_two_tone',
];

void main() {
  GameMotion.idleAnimations = false;
  setUpAll(loadFonts);
  setUp(() {
    Rewards.now = () => DateTime(2026, 11, 24);
    SharedPreferences.setMockInitialValues({
      GameSettings.scrollHintSeenKey: true,
      GameSettings.tutorialSeenKey: true,
      GameSettings.challengeStarsKey: 40,
      Rewards.dailyStarKey: '2026-11-24',
    });
  });

  testWidgets('eid sheets', (tester) async {
    await sheet(tester, 'eid_dresses', [
      for (final id in idsOf('eid')) look([id, 'shoes_flats']),
    ], columns: 6);
    await sheet(tester, 'eid_hijabs', [
      for (final id in hijabIds) look(['hair_long', 'dress_party', id]),
      for (final id in hijabIds) look(['hair_curly', 'eid_dress_gown', id]),
    ], columns: 6);
    await sheet(
      tester,
      'eid_hijab_faces',
      [
        for (final id in hijabIds)
          look([
            'eid_dress_golden',
            id,
          ]).copyWith(body: const DollBody(skin: 7, face: 1)),
        for (final id in hijabIds)
          look([
            'eid_abaya_flowers',
            id,
          ]).copyWith(body: const DollBody(skin: 3, face: 2)),
      ],
      frame: const Rect.fromLTRB(10, 10, 190, 250),
      columns: 6,
      cell: 200,
    );
    await sheet(
      tester,
      'eid_hijab_toppers',
      [
        look(['hijab_wrap', 'head_tiara', 'eid_dress_golden']),
        look(['hijab_flower', 'head_flower', 'eid_dress_pastel']),
        // Crowns, bows and hats replace a hijab...
        look(['hijab_wrap', 'head_crown', 'eid_dress_golden']),
        look(['hijab_wrap', 'hat_sun', 'eid_dress_golden']),
        // ...and a hijab replaces them.
        look(['head_crown', 'hijab_sparkle', 'eid_dress_golden']),
        look(['hat_beret', 'hijab_two_tone', 'eid_dress_golden']),
      ],
      frame: const Rect.fromLTRB(10, 10, 190, 250),
      columns: 6,
      cell: 200,
    );
    await sheet(tester, 'eid_accessories', [
      for (final id in eidIds('accessories'))
        look(['eid_dress_pastel', 'hijab_wrap', id, 'shoes_flats']),
      look(['eid_dress_golden', 'neck_crescent', 'wrist_gold_bangles']),
      look(['eid_kaftan_gold', 'neck_crescent', 'wrist_gold_bangles']),
    ], columns: 4);
  });

  testWidgets('eid poses', (tester) async {
    await poseGrid(tester, 'eid_poses_a', [
      look(['eid_dress_sparkle', 'hijab_flower', 'hand_fanoos']),
      look(['eid_kaftan_stars', 'hijab_sporty', 'hand_gift_bag']),
      look(['eid_abaya_crescent', 'hijab_bow', 'neck_crescent']),
      look(['eid_dress_tulle', 'hijab_sparkle', 'wrist_gold_bangles']),
    ]);
  });

  testWidgets('eid screens 390', (tester) async {
    await pumpApp(tester, const Size(390, 844));
    await tapInRow(tester, 'category_eid', 'category_bar');
    await tapInRow(tester, 'item_eid_dress_golden', 'item_row');
    await capture(tester, 'eid_01_category');
    await tapInRow(tester, 'item_eid_abaya_crescent', 'item_row');
    await capture(tester, 'eid_02_abaya');
    await tapInRow(tester, 'category_hats', 'category_bar');
    await capture(tester, 'eid_03_hats');
    await tapInRow(tester, 'item_hijab_flower', 'item_row');
    await capture(tester, 'eid_04_hijab_flower');
    await tapInRow(tester, 'category_accessories', 'category_bar');
    await tapInRow(tester, 'item_hand_fanoos', 'item_row');
    await capture(tester, 'eid_05_fanoos');
    await tapInRow(tester, 'category_jewelry', 'category_bar');
    await tapInRow(tester, 'item_neck_crescent', 'item_row');
    await tapInRow(tester, 'item_wrist_gold_bangles', 'item_row');
    await capture(tester, 'eid_06_jewelry');
  });

  testWidgets('eid gift 390', (tester) async {
    // 2026-03-20 is Eid al-Fitr.
    Rewards.now = () => DateTime(2026, 3, 20);
    SharedPreferences.setMockInitialValues({
      GameSettings.scrollHintSeenKey: true,
      GameSettings.tutorialSeenKey: true,
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await pumpApp(tester, const Size(390, 844));
    for (final ms in [1500, 600, 900]) {
      await tester.pump(Duration(milliseconds: ms));
      await capture(tester, 'eid_07_gift_$ms');
    }
  });

  testWidgets('eid room 390', (tester) async {
    PlacedThing put(String id, double x, double y, [double s = 1]) =>
        PlacedThing(findRoomItem(id)!, x, y, scale: s);
    for (final night in [false, true]) {
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
        Rewards.dailyStarKey: '2026-11-24',
        RoomStorage.storageKey: jsonEncode({
          '1': Room(
            wallpaper: 'wall_stripes',
            floor: 'floor_carpet',
            night: night,
            things: [
              put('ramadan_lights', 0.5, 0.17, 1.9),
              put('ramadan_banner', 0.5, 0.38, 0.9),
              put('ramadan_crescent', 0.12, 0.4, 0.8),
              put('ramadan_stars', 0.88, 0.42, 0.8),
              put('ramadan_fanoos', 0.28, 0.5, 0.8),
              put('ramadan_fanoos_trio', 0.74, 0.58, 0.9),
              put('rug_round', 0.5, 0.93),
              put('doll', 0.52, 0.85),
              put('ramadan_dates', 0.2, 0.9),
            ],
          ).toJson(),
        }),
      });
      await pumpApp(tester, const Size(390, 844));
      await tap(tester, 'room_button');
      await tap(tester, 'room_cat_ramadan');
      await capture(tester, 'eid_08_room_${night ? 'night' : 'day'}');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('eid card 390', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: rootKey,
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open_card'),
                  onPressed: () => showThemeCard(
                    context,
                    theme: ChallengeTheme.eid,
                    audio: SilentGameAudio(),
                  ),
                  child: const Text('card'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open_card')));
    await tester.pump(const Duration(seconds: 1));
    await capture(tester, 'eid_09_card');
  });
}
