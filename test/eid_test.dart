// Ramadan & Eid: the dresses, kaftans and abayas, the hijabs, the
// accessories, Ramadan room things, the Eid picture card and the Eid gift.
import 'dart:convert';
import 'dart:io';

import 'package:dress_up_star/art/doll_art.dart';
import 'package:dress_up_star/art/room_art.dart' show lampCenters;
import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/data/game_config.dart';
import 'package:dress_up_star/data/room_config.dart';
import 'package:dress_up_star/main.dart';
import 'package:dress_up_star/models/challenge.dart';
import 'package:dress_up_star/models/fashion_show.dart';
import 'package:dress_up_star/models/outfit.dart';
import 'package:dress_up_star/models/room.dart';
import 'package:dress_up_star/screens/activities/makeup_screen.dart';
import 'package:dress_up_star/services/eid.dart';
import 'package:dress_up_star/services/game_audio.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:dress_up_star/services/looks_storage.dart';
import 'package:dress_up_star/services/rewards.dart';
import 'package:dress_up_star/services/room_storage.dart';
import 'package:dress_up_star/widgets/doll_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameItem _item(String id) => findItem(id)!;

Outfit _wear(List<String> ids) =>
    ids.fold(Outfit.starter(), (o, id) => o.wear(_item(id)));

final GameCategory _eid = gameCategories.firstWhere((c) => c.id == 'eid');
final GameCategory _hats = gameCategories.firstWhere((c) => c.id == 'hats');

List<GameItem> get _all =>
    gameItems.where((i) => i.themes.contains(ChallengeTheme.eid)).toList();

List<GameItem> get _hijabs => _all.where((i) => i.shape.isHijab).toList();

Future<List<String>> _layers(Outfit outfit) async {
  final recipe = await dollRecipe(outfit);
  return [
    for (final l in [...recipe.under, ...recipe.over]) l.asset.split('/').last,
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GameMotion.idleAnimations = false;
  setUp(() {
    Rewards.now = () => DateTime(2026, 11, 24, 9);
    SharedPreferences.setMockInitialValues({});
  });

  group('the pack', () {
    test('12 Eid dresses, kaftans and abayas in their own category', () {
      final items = itemsForCategory(_eid);
      int count(String prefix) =>
          items.where((i) => i.shape.name.startsWith(prefix)).length;
      expect(items, hasLength(12));
      expect(count('eidKaftan'), 3);
      expect(count('eidAbaya'), 3);
      expect(items.where((i) => i.slot == Slot.dress), hasLength(12));
      expect(File(_eid.iconArt!).existsSync(), isTrue);
    });

    test('six hijabs have a row in the Hats category', () {
      expect(_hijabs, hasLength(6));
      final shown = itemsForCategory(_hats);
      for (final hijab in _hijabs) {
        expect(shown, contains(hijab));
        expect(hijab.slot, Slot.hijab);
      }
      // The old hats are still there.
      expect(shown.where((i) => i.slot == Slot.hat), hasLength(12));
    });

    test('accessories are in their usual places', () {
      expect(_item('hand_fanoos').slot, Slot.hand);
      expect(_item('hand_gift_bag').slot, Slot.hand);
      expect(_item('neck_crescent').slot, Slot.neck);
      expect(_item('wrist_gold_bangles').slot, Slot.wrist);
      expect(_all, hasLength(12 + 6 + 4));
    });

    test('everything is free, tagged eid, and has its art', () {
      for (final item in _all) {
        expect(item.isSpecial, isFalse, reason: item.id);
        expect(item.themes, contains(ChallengeTheme.eid), reason: item.id);
        expect(
          File(itemAsset(item.shape)).existsSync(),
          isTrue,
          reason: item.id,
        );
        if (item.shape.isEidClothes) {
          expect(
            File(itemAsset(item.shape, '_front')).existsSync(),
            isTrue,
            reason: '${item.id} sleeves',
          );
        }
      }
    });

    test('the six Eid dresses are party dresses too', () {
      final dresses = _all.where(
        (i) => i.shape.isEidClothes && !i.shape.name.contains('Kaftan'),
      );
      final party = dresses
          .where((i) => i.themes.contains(ChallengeTheme.party))
          .toList();
      expect(party, hasLength(6));
      for (final item in party) {
        expect(item.id, startsWith('eid_dress_'));
      }
    });

    test('Eid clothes are worn like a dress', () {
      final look = _wear(['top_tshirt', 'pants_jeans', 'eid_dress_golden']);
      expect(look[Slot.top], isNull);
      expect(look[Slot.pants], isNull);
      expect(look[Slot.dress]!.item.id, 'eid_dress_golden');
      expect(look.wear(_item('skirt_tutu'))[Slot.dress], isNull);
      // Long sleeves for kaftans and abayas.
      for (final item in _all.where(
        (i) =>
            i.shape.name.startsWith('eidKaftan') ||
            i.shape.name.startsWith('eidAbaya'),
      )) {
        expect(longSleeveShapes, contains(item.shape), reason: item.id);
      }
    });

    test('Eid clothes can be recolored and patterned', () async {
      final o = _wear([
        'eid_abaya_lace',
      ]).recolor(Slot.dress, const Color(0xFF7CB8FF));
      expect(o[Slot.dress]!.color, const Color(0xFF7CB8FF));
      final names = await _layers(o);
      expect(names, contains('eidAbayaLace.svg'));
      expect(names, contains('eidAbayaLace_front.svg'));
    });
  });

  group('hijab', () {
    test('it hides her hair, with every hairstyle', () async {
      for (final hair in itemsForSlot(Slot.hair)) {
        for (final hijab in _hijabs) {
          final names = await _layers(_wear([hair.id, hijab.id]));
          expect(names, contains('${hijab.shape.name}.svg'));
          expect(
            names.where((n) => n.startsWith('hair')),
            isEmpty,
            reason: '${hair.id} + ${hijab.id}',
          );
        }
      }
      // Without it the hair is back.
      expect(await _layers(_wear(['hair_bun'])), contains('hairBun.svg'));
    });

    test('it hides her hair when she moves too', () async {
      final parts = await dollParts(_wear(['hair_curly', 'hijab_wrap']));
      final assets = [
        for (final p in parts.parts) ...p.layers.map((l) => l.asset),
      ];
      expect(assets.where((a) => a.contains('/hair')), isEmpty);
      expect(assets.any((a) => a.endsWith('hijabWrap.svg')), isTrue);
    });

    test('it works with every doll body and skin tone', () async {
      for (final skin in List.generate(skinTones.length, (i) => i)) {
        for (var face = 0; face < faceShapeCount; face++) {
          final o = _wear(['hijab_flower', 'eid_dress_gown']).copyWith(
            body: DollBody(skin: skin, face: face),
          );
          expect(await _layers(o), contains('hijabFlower.svg'));
          for (final pose in DollPose.values) {
            await posedDollPainter(o, heldPoseFrame(pose));
          }
        }
      }
    });

    test('it replaces hats and crowns, which replace it', () {
      final hijab = _wear(['hat_sun', 'hijab_wrap']);
      expect(hijab[Slot.hijab]!.item.id, 'hijab_wrap');
      expect(hijab[Slot.hat], isNull);
      final crowned = _wear(['head_crown', 'hijab_wrap']);
      expect(crowned[Slot.head], isNull);
      expect(crowned[Slot.hijab], isNotNull);
      // And the other way round.
      expect(_wear(['hijab_wrap', 'hat_beret'])[Slot.hijab], isNull);
      expect(_wear(['hijab_wrap', 'head_crown'])[Slot.hijab], isNull);
      expect(_wear(['hijab_wrap', 'head_bow'])[Slot.hijab], isNull);
      // Switching hijabs keeps one.
      final other = _wear(['hijab_wrap', 'hijab_bow']);
      expect(other[Slot.hijab]!.item.id, 'hijab_bow');
    });

    test('tiaras and flower crowns sit on top', () async {
      for (final id in ['head_tiara', 'head_flower']) {
        final a = _wear(['hijab_sparkle', id]);
        expect(a[Slot.hijab], isNotNull, reason: id);
        expect(a[Slot.head]!.item.id, id);
        final b = _wear([id, 'hijab_sparkle']);
        expect(b[Slot.hijab], isNotNull, reason: id);
        expect(b[Slot.head]!.item.id, id);
        final names = await _layers(a);
        expect(names, contains('hijabSparkle.svg'));
        expect(names, contains('${a[Slot.head]!.item.shape.name}.svg'));
      }
    });

    test('a hijab can be taken off and is saved with the look', () {
      final look = _wear(['hijab_two_tone', 'head_tiara', 'hand_fanoos']);
      expect(look.toggle(_item('hijab_two_tone'))[Slot.hijab], isNull);
      expect(Outfit.fromJson(look.toJson()), look);
      expect(
        Outfit.fromJson(look.toJson())[Slot.hijab]!.item.id,
        'hijab_two_tone',
      );
    });

    test('the hair makeovers still see her hair', () {
      final close = closeUpOutfit(_wear(['hijab_wrap', 'eid_dress_gown']));
      expect(close[Slot.hijab], isNull);
      expect(close[Slot.hair], isNotNull);
    });

    test('earrings are hidden under a hijab', () async {
      final o = _wear(['ears_hoop', 'hijab_wrap']);
      expect(o[Slot.ears], isNotNull);
      expect(await _layers(o), isNot(contains('earsHoop.svg')));
      expect(await _layers(o.remove(Slot.hijab)), contains('earsHoop.svg'));
    });

    test('Surprise me never breaks the hijab rules', () {
      for (var i = 0; i < 80; i++) {
        final o = Outfit.random();
        if (o[Slot.hijab] != null) {
          expect(o[Slot.hat], isNull);
        }
      }
    });
  });

  group('lantern', () {
    test('the fanoos glows and swings in her hand', () async {
      expect(_item('hand_fanoos').shape.isLantern, isTrue);
      final parts = await dollParts(_wear(['hand_fanoos']));
      expect(parts.parts.where((p) => p.lantern), hasLength(1));
      final gift = await dollParts(_wear(['hand_gift_bag']));
      expect(gift.parts.where((p) => p.lantern), isEmpty);
      for (final pose in DollPose.values) {
        await posedDollPainter(_wear(['hand_fanoos']), heldPoseFrame(pose));
      }
    });
  });

  group('fashion show and challenges', () {
    test('there is an Eid picture card', () {
      expect(ChallengeTheme.values, contains(ChallengeTheme.eid));
      expect(themeCardColors[ChallengeTheme.eid], hasLength(2));
      expect(File(themeArt(ChallengeTheme.eid)).existsSync(), isTrue);
      expect(themeIdeas(ChallengeTheme.eid), isNotEmpty);
    });

    test('Eid things earn stars for the Eid card', () {
      final look = _wear([
        'eid_dress_golden',
        'hijab_wrap',
        'neck_crescent',
        'hand_fanoos',
      ]);
      expect(themeMatches(look, ChallengeTheme.eid), 4);
      expect(challengeStars(look, ChallengeTheme.eid), 3);
      expect(challengeStars(Outfit.starter(), ChallengeTheme.eid), 1);
      // The Eid dresses are party dresses too.
      expect(
        challengeStars(_wear(['eid_dress_tulle']), ChallengeTheme.party),
        1,
      );
      expect(themeMatches(_wear(['eid_dress_tulle']), ChallengeTheme.party), 1);
      expect(themeMatches(_wear(['eid_kaftan_gold']), ChallengeTheme.party), 0);
    });

    test('the Fashion Show judges the Eid theme', () {
      final look = _wear([
        'eid_dress_pastel',
        'hijab_flower',
        'hand_gift_bag',
        'wrist_gold_bangles',
        'bg_night',
      ]);
      final score = ShowScore.of(look, ChallengeTheme.eid);
      expect(score.cards[Judge.cat], 5);
      expect(score.shopStars, greaterThanOrEqualTo(2));
      expect(
        ShowScore.of(Outfit.starter(), ChallengeTheme.eid).cards[Judge.cat],
        2,
      );
    });
  });

  group('Ramadan room', () {
    test('seven Ramadan things, lit ones glow at night', () {
      final things = roomItemsIn(RoomCategory.ramadan);
      expect(things, hasLength(7));
      for (final item in things) {
        expect(File(item.asset).existsSync(), isTrue, reason: item.id);
        expect(item.isSpecial, isFalse, reason: item.id);
      }
      RoomItem thing(String id) => findRoomItem(id)!;
      expect(thing('ramadan_lights').lights, hasLength(6));
      expect(thing('ramadan_fanoos').isLit, isTrue);
      expect(thing('ramadan_fanoos_trio').lights, hasLength(3));
      expect(thing('ramadan_crescent').isLit, isTrue);
      expect(thing('ramadan_stars').isLit, isTrue);
      expect(thing('ramadan_banner').isLit, isFalse);
      expect(thing('ramadan_dates').isLit, isFalse);
      // The old lamps still glow.
      expect(thing('lamp_moon').lights, hasLength(1));
      // Hangings go on the wall, dates stand on the floor.
      expect(thing('ramadan_banner').layer, 0);
      expect(thing('ramadan_lights').layer, 0);
      expect(thing('ramadan_dates').layer, 2);
    });

    test('lights stay inside their picture and follow a flip', () {
      final item = findRoomItem('ramadan_lights')!;
      final placed = PlacedThing(item, 0.5, 0.2);
      const room = Size(400, 800);
      final r = placed.rect(room);
      final centers = lampCenters(placed, room);
      expect(centers, hasLength(6));
      for (final c in centers) {
        expect(r.inflate(1).contains(c), isTrue);
      }
      final flipped = lampCenters(placed.copyWith(flipped: true), room);
      expect(flipped.first.dx, closeTo(r.left + r.right - centers.first.dx, 1));
    });

    testWidgets('they glow at night and can be placed from the room', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
        Rewards.dailyStarKey: '2026-11-24',
      });
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room_cat_ramadan')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room_item_ramadan_lights')));
      await tester.pumpAndSettle();
      final room = await RoomStorage().load(Outfit.firstDollId);
      expect(room.things.any((t) => t.item.id == 'ramadan_lights'), isTrue);
      // Day: no glow. Night: the glow layer is there.
      expect(find.byKey(const Key('room_glow')), findsNothing);
      await tester.tap(find.byKey(const Key('room_night')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room_glow')), findsOneWidget);
    });

    testWidgets('an old saved room still opens', (tester) async {
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
        Rewards.dailyStarKey: '2026-11-24',
        RoomStorage.storageKey: jsonEncode({
          '1': Room(
            wallpaper: 'wall_dots',
            floor: 'floor_wood',
            night: true,
            things: [PlacedThing(findRoomItem('lamp_moon')!, 0.5, 0.8)],
          ).toJson(),
        }),
      });
      final room = await RoomStorage().load(1);
      expect(room.things.single.item.id, 'lamp_moon');
    });
  });

  group('Eid days', () {
    test('Eid al-Fitr and Eid al-Adha come from the Hijri calendar', () {
      expect(eidOn(DateTime(2026, 3, 20)), Eid.fitr); // 1 Shawwal 1447
      expect(eidOn(DateTime(2026, 5, 27)), Eid.adha); // 10 Dhu al-Hijjah 1447
      expect(eidOn(DateTime(2027, 3, 10)), Eid.fitr);
      expect(eidOn(DateTime(2027, 5, 16)), Eid.adha);
      // Every other day is an ordinary day.
      expect(eidOn(DateTime(2026, 12, 3)), isNull);
      expect(eidOn(DateTime(2026, 3, 15)), isNull); // Ramadan
      expect(eidOn(DateTime(2026, 3, 25)), isNull);
      expect(eidOn(DateTime(2026, 5, 20)), isNull);
    });

    test(
      'there is one gift of 3 stars per Eid day, not on other days',
      () async {
        final rewards = Rewards();
        await rewards.load();
        Rewards.now = () => DateTime(2026, 12, 3);
        expect(await rewards.claimEidGift(), isFalse);
        expect(rewards.stars, 0);
        Rewards.now = () => DateTime(2026, 3, 20, 8);
        expect(await rewards.claimEidGift(), isTrue);
        expect(rewards.stars, 3);
        // Once a day.
        Rewards.now = () => DateTime(2026, 3, 20, 20);
        expect(await rewards.claimEidGift(), isFalse);
        expect(rewards.stars, 3);
        // It is remembered after the game is closed.
        final again = Rewards();
        await again.load();
        expect(await again.claimEidGift(), isFalse);
        expect(again.stars, 3);
        // The next Eid day has a new gift.
        Rewards.now = () => DateTime(2026, 3, 21);
        expect(await again.claimEidGift(), isTrue);
        expect(again.stars, 6);
        // Eid al-Adha too.
        Rewards.now = () => DateTime(2026, 5, 27);
        expect(await again.claimEidGift(), isTrue);
        expect(again.stars, 9);
      },
    );

    testWidgets('the Eid gift shows once on an Eid day', (tester) async {
      Future<void> open() async {
        tester.view.physicalSize = const Size(390, 844) * 3;
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
        );
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.byKey(const Key('play_button')));
        await tester.pump(const Duration(milliseconds: 100));
      }

      Rewards.now = () => DateTime(2026, 3, 20, 9);
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
      });
      await open();
      // First the daily star, then the Eid gift.
      for (var i = 0; i < 100; i++) {
        if (find.byKey(const Key('eid_gift')).evaluate().isNotEmpty) break;
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(find.byKey(const Key('eid_gift')), findsOneWidget);
      expect(find.byKey(const Key('eid_gift_text')), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      expect(find.byKey(const Key('eid_gift')), findsNothing);
      final rewards = Rewards();
      await rewards.load();
      expect(rewards.stars, 1 + Rewards.eidGiftStars);

      // Opening the game again the same day: no gift.
      await tester.pumpWidget(const SizedBox());
      await open();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const Key('eid_gift')), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      final after = Rewards();
      await after.load();
      expect(after.stars, 1 + Rewards.eidGiftStars);
    });

    testWidgets('no Eid gift on an ordinary day', (tester) async {
      Rewards.now = () => DateTime(2026, 12, 3, 9);
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
      });
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const Key('play_button')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byKey(const Key('eid_gift')), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 4));
      final rewards = Rewards();
      await rewards.load();
      expect(rewards.stars, 1); // only the daily star
    });
  });

  group('the dress-up screen', () {
    testWidgets('the Hijab row leads the Hats category', (tester) async {
      SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
        Rewards.dailyStarKey: '2026-11-24',
      });
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        DressUpStarApp(storage: LooksStorage(), audio: SilentGameAudio()),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play_button')));
      await tester.pumpAndSettle();
      Future<void> tapIn(String key, String row, [double by = 80]) async {
        await tester.scrollUntilVisible(
          find.byKey(Key(key)),
          by,
          scrollable: find.descendant(
            of: find.byKey(Key(row)),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
      }

      await tapIn('category_hats', 'category_bar');
      expect(find.byKey(const Key('hijab_row_label')), findsOneWidget);
      await tapIn('item_hijab_wrap', 'item_row');
      expect(
        tester.widget<DollView>(find.byType(DollView)).outfit[Slot.hijab],
        isNotNull,
      );
      // A hat takes it off; a hijab takes the hat off again.
      await tapIn('item_hat_beret', 'item_row');
      var worn = tester.widget<DollView>(find.byType(DollView)).outfit;
      expect(worn[Slot.hijab], isNull);
      expect(worn[Slot.hat]!.item.id, 'hat_beret');
      await tapIn('item_hijab_bow', 'item_row', -80);
      worn = tester.widget<DollView>(find.byType(DollView)).outfit;
      expect(worn[Slot.hat], isNull);
      expect(worn[Slot.hijab]!.item.id, 'hijab_bow');
      // A tiara can go on top of it.
      await tapIn('category_accessories', 'category_bar');
      await tapIn('item_head_tiara', 'item_row');
      worn = tester.widget<DollView>(find.byType(DollView)).outfit;
      expect(worn[Slot.hijab]!.item.id, 'hijab_bow');
      expect(worn[Slot.head]!.item.id, 'head_tiara');
    });
  });
}
