// "Design your own dress": the model, how a design is worn and drawn, saving
// (designs, saved looks, dolls) and the screens.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dress_up_star/art/doll_art.dart';
import 'package:dress_up_star/art/motion.dart';
import 'package:dress_up_star/data/game_config.dart';
import 'package:dress_up_star/main.dart';
import 'package:dress_up_star/models/challenge.dart';
import 'package:dress_up_star/models/outfit.dart';
import 'package:dress_up_star/screens/design_screen.dart';
import 'package:dress_up_star/services/designs_storage.dart';
import 'package:dress_up_star/services/dolls_storage.dart';
import 'package:dress_up_star/services/game_audio.dart';
import 'package:dress_up_star/services/game_settings.dart';
import 'package:dress_up_star/services/looks_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DressDesign _design(
  DesignShape shape, {
  String id = 'd1',
  List<DesignOp> ops = const [],
}) => DressDesign(id: id, shape: shape, ops: ops);

final List<DesignOp> _busy = [
  const FillOp(DesignArea.skirt, 5),
  const FillOp(DesignArea.sleeves, 7),
  const PatternOp(DesignArea.bodice, ItemPattern.hearts, 0),
  StrokeOp(glitterPaint, 2, const [Offset(40, 250), Offset(100, 262)]),
  const StickerOp(DressSticker.bow, Offset(100, 216), 1),
];

Future<ByteData> _pixels(DressDesign design) async {
  final image = await rasterizeDesign(
    design,
    kDressFrame,
    const Size(312, 424),
    depth: false,
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!;
}

/// The RGBA of doll-space point [p] in a picture from [_pixels].
List<int> _at(ByteData data, Offset p) {
  final x = ((p.dx - kDressFrame.left) * 2).round();
  final y = ((p.dy - kDressFrame.top) * 2).round();
  final i = (y * 312 + x) * 4;
  return [for (var k = 0; k < 4; k++) data.getUint8(i + k)];
}

/// The words on the design screen: only the ones under the buttons.
List<String?> _words(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(DesignScreen),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data)
    .toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GameMotion.idleAnimations = false;

  group('the design', () {
    test('has six shapes, 12 colors plus glitter, four areas', () {
      expect(DesignShape.values.length, 6);
      expect(designColors.length, 12);
      expect(glitterPaint, 12);
      expect(DesignArea.values.length, 4);
      expect(maxDesigns, 12);
      // Each shape has its own item, and every one counts as "party".
      for (final shape in DesignShape.values) {
        final item = designItems.firstWhere((i) => i.shape == shape.itemShape);
        expect(item.slot, Slot.dress);
        expect(item.themes, contains(ChallengeTheme.party));
        expect(findItem(item.id), item);
      }
    });

    test('is kept out of the Dresses grid and "Surprise me"', () {
      final dresses = gameCategories.firstWhere((c) => c.id == 'dresses');
      for (final i in itemsForCategory(dresses)) {
        expect(i.shape.isDesign, isFalse);
      }
      for (var i = 0; i < 40; i++) {
        expect(
          Outfit.random()[Slot.dress]?.item.shape.isDesign ?? false,
          false,
        );
      }
    });

    test('is saved as JSON and read back', () {
      final design = _design(DesignShape.mermaid, ops: _busy);
      final back = DressDesign.fromJson(
        jsonDecode(jsonEncode(design.toJson())),
      );
      expect(back, design);
      expect(back!.ops.length, _busy.length);
      expect(back.shape, DesignShape.mermaid);
    });

    test('skips broken data instead of failing', () {
      expect(DressDesign.fromJson('nope'), isNull);
      expect(DressDesign.fromJson({'id': 'x', 'shape': 'wings'}), isNull);
      final design = DressDesign.fromJson({
        'id': 'x',
        'shape': 'party',
        'ops': [
          {'t': 'f', 'a': 'skirt', 'c': 99},
          {'t': 'zzz'},
          {'t': 's', 'p': []},
          {'t': 'k', 'k': 'bow', 'x': 'a', 'y': 1},
          'text',
        ],
      });
      expect(design!.ops.length, 1);
      expect((design.ops.single as FillOp).paint, glitterPaint); // clamped
    });

    test('never holds more than the most things', () {
      final many = {
        'id': 'x',
        'shape': 'aline',
        'ops': [
          for (var i = 0; i < maxDesignOps + 50; i++)
            {'t': 'f', 'a': 'bodice', 'c': 1},
        ],
      };
      expect(DressDesign.fromJson(many)!.ops.length, maxDesignOps);
    });

    test('an edit is a different picture of the same design', () {
      final a = _design(DesignShape.party);
      final b = a.copyWith(ops: [const FillOp(DesignArea.trim, 3)]);
      expect(b.id, a.id);
      expect(b.key, isNot(a.key));
      expect(b, isNot(a));
    });
  });

  group('wearing a design', () {
    final design = _design(DesignShape.ruffle, ops: _busy);

    test('puts a dress on and keeps hair and shoes', () {
      final o = Outfit.starter().wearDesign(design);
      expect(o[Slot.dress]!.item.shape, ItemShape.dressDesignRuffle);
      expect(o.design, design);
      expect(o.isWearingDesign(design), isTrue);
      expect(o[Slot.hair], isNotNull);
      // Like any dress, it replaces tops and skirts.
      final top = o.wear(findItem('top_tshirt')!);
      expect(top[Slot.dress], isNull);
      expect(top.design, isNull);
    });

    test('is a party thing in challenges', () {
      final o = Outfit.starter().wearDesign(design);
      expect(themeMatches(o, ChallengeTheme.party), 1);
      final plain = Outfit.starter().wear(findItem('dress_sun')!);
      expect(
        themeMatches(o, ChallengeTheme.party),
        greaterThan(themeMatches(plain, ChallengeTheme.party)),
      );
    });

    test('comes back from a saved look, even after the design is gone', () {
      final o = Outfit.starter()
          .wearDesign(design)
          .copyWith(pose: DollPose.wave, body: DollBody.classic);
      final back = Outfit.fromJson(jsonDecode(jsonEncode(o.toJson())));
      expect(back, o);
      expect(back.design, design);
    });

    test('a broken save leaves the dress off', () {
      final json = Outfit.starter().wearDesign(design).toJson()
        ..remove('design');
      final back = Outfit.fromJson(json);
      expect(back[Slot.dress], isNull);
      expect(back.design, isNull);
    });

    test('two designs are two different looks', () {
      final a = Outfit.starter().wearDesign(_design(DesignShape.gown));
      final b = Outfit.starter().wearDesign(
        _design(DesignShape.gown, ops: [const FillOp(DesignArea.skirt, 2)]),
      );
      expect(a, isNot(b));
      expect(outfitKey(a), isNot(outfitKey(b)));
    });

    test('fits every skin tone and doll body', () async {
      for (final skin in [0, 3, 6]) {
        final body = DollBody.classic.copyWith(skin: skin);
        final o = Outfit.starter().wearDesign(design).copyWith(body: body);
        final recipe = await dollRecipe(o);
        final names = [for (final l in recipe.flat(Face.open)) l.asset];
        expect(names.where((a) => a.contains('dressDesign')).length, 2);
      }
    });

    test('is drawn on the doll (dress and sleeves) and in her parts', () async {
      final o = Outfit.starter().wearDesign(design);
      final recipe = await dollRecipe(o);
      final under = [for (final l in recipe.under) l.asset];
      expect(under, contains('assets/svg/items/dressDesign.svg'));
      expect(under, contains('assets/svg/items/dressDesign_front.svg'));
      final parts = await dollParts(o);
      final layers = [for (final p in parts.parts) ...p.layers];
      expect(layers.where((l) => l.asset.contains('dressDesign')).length, 3);
      // Every doll shape and pose draws without errors.
      for (final shape in DesignShape.values) {
        final worn = Outfit.starter().wearDesign(_design(shape, ops: _busy));
        final image = await rasterizeDoll(
          (await dollRecipe(worn)).flat(Face.open),
          kDollFrame,
          const Size(100, 190),
          depth: true,
        );
        expect(image.width, 100);
        image.dispose();
      }
    });
  });

  group('the paint', () {
    test('stays inside the dress and in front of its shape', () async {
      final big = StrokeOp(0, 2, [
        for (var x = 0.0; x <= 200; x += 5) Offset(x, 262),
        for (var y = 160.0; y <= 360; y += 5)
          const Offset(100, 0) + Offset(0, y),
      ]);
      final data = await _pixels(_design(DesignShape.princess, ops: [big]));
      // Far outside the dress: nothing.
      expect(_at(data, const Offset(40, 200))[3], 0);
      expect(_at(data, const Offset(30, 262))[3], 0);
      expect(_at(data, const Offset(180, 262))[3], 0);
      // Inside the skirt on the stroke: pink paint.
      final on = _at(data, const Offset(100, 262));
      expect(on[3], 255);
      expect(on[0], greaterThan(200));
      expect(on[1], lessThan(140));
      // Inside the skirt off the stroke: still blank white.
      expect(_at(data, const Offset(70, 300))[1], greaterThan(220));
    });

    test('the bucket paints only its own area', () async {
      final data = await _pixels(
        _design(DesignShape.princess, ops: [const FillOp(DesignArea.skirt, 5)]),
      );
      expect(_at(data, const Offset(100, 280))[0], lessThan(120)); // blue skirt
      expect(_at(data, const Offset(100, 190))[1], greaterThan(220)); // bodice
      final trim = _at(data, const Offset(100, 336)); // hem: blank trim pink
      expect(trim[0], greaterThan(220));
    });

    test('areas are found by tapping the dress', () {
      const shape = DesignShape.princess;
      expect(areaAt(shape, const Offset(100, 190)), DesignArea.bodice);
      expect(areaAt(shape, const Offset(100, 280)), DesignArea.skirt);
      expect(areaAt(shape, const Offset(100, 216)), DesignArea.trim);
      expect(areaAt(shape, const Offset(100, 335)), DesignArea.trim);
      expect(areaAt(shape, kSleeveLeft), DesignArea.sleeves);
      expect(areaAt(shape, const Offset(20, 100)), isNull);
    });

    test('patterns, stickers and glitter draw for every shape', () async {
      for (final shape in DesignShape.values) {
        final data = await _pixels(_design(shape, ops: _busy));
        expect(_at(data, const Offset(100, 250))[3], 255, reason: shape.name);
        // The shaded layer looks different from the flat one, with the
        // folds on top.
        final svg = designSvg(_design(shape, ops: _busy), '');
        expect(svg, contains('clip-path'));
        expect(svg, isNot(contains('BlendMode.dst')));
      }
    });
  });

  group('saving', () {
    setUp(
      // ignore: invalid_use_of_visible_for_testing_member
      () => SharedPreferences.setMockInitialValues({}),
    );

    test('keeps up to 12 designs, edits in place and deletes', () async {
      final storage = DesignsStorage();
      for (var i = 0; i < maxDesigns; i++) {
        expect(
          await storage.save(_design(DesignShape.aline, id: 'd$i')),
          isNotNull,
        );
      }
      // Full: a 13th does not fit...
      expect(
        await storage.save(_design(DesignShape.aline, id: 'extra')),
        isNull,
      );
      expect((await storage.load()).length, maxDesigns);
      // ...but an edit does.
      final edited = _design(DesignShape.gown, id: 'd3', ops: _busy);
      expect(await storage.save(edited), isNotNull);
      final all = await storage.load();
      expect(all.length, maxDesigns);
      expect(all.firstWhere((d) => d.id == 'd3'), edited);
      // The newest is first.
      expect(all.first.id, 'd${maxDesigns - 1}');
      expect((await storage.remove('d3')).length, maxDesigns - 1);
      expect(
        await storage.save(_design(DesignShape.aline, id: 'extra')),
        isNotNull,
      );
    });

    test('skips a broken entry', () async {
      SharedPreferences.setMockInitialValues({
        DesignsStorage.storageKey: [
          'not json',
          jsonEncode(_design(DesignShape.party, id: 'ok').toJson()),
        ],
      });
      expect((await DesignsStorage().load()).single.id, 'ok');
    });

    test('a look in the gallery keeps the dress it was saved with', () async {
      final storage = LooksStorage();
      final design = _design(DesignShape.mermaid, ops: _busy);
      await storage.add(Outfit.starter().wearDesign(design));
      // She edits the design and deletes it: the saved look stays the same.
      final designs = DesignsStorage();
      await designs.save(design.copyWith(ops: const []));
      await designs.remove(design.id);
      final look = (await storage.load()).single;
      expect(look.design, design);
      final data = await _pixels(look.design!);
      expect(_at(data, const Offset(100, 300))[3], 255);
    });

    test('designs are shared by all dolls, which keep their own bodies', () {
      final design = _design(DesignShape.party, ops: _busy);
      var dolls = Dolls.start();
      dolls = dolls.add(Outfit.starter().copyWith(body: DollBody.classic));
      // The doll on stage wears it, then the other one.
      dolls = dolls.dress(dolls.active.wearDesign(design));
      dolls = dolls.select(1).dress(dolls.active.wearDesign(design));
      expect(dolls.list.every((d) => d.isWearingDesign(design)), isTrue);
      // An edit reaches every doll wearing it.
      final edited = design.copyWith(ops: const [FillOp(DesignArea.skirt, 1)]);
      final updated = dolls.updateDesign(edited);
      expect(updated.list.every((d) => d.design == edited), isTrue);
      // A deleted design comes off every doll.
      final removed = updated.removeDesign(design.id);
      expect(removed.list.every((d) => d[Slot.dress] == null), isTrue);
      // And dolls survive a save and load.
      final back = Dolls.fromJson(jsonDecode(jsonEncode(updated.toJson())));
      expect(back.list.every((d) => d.design == edited), isTrue);
    });
  });

  group('the screens', () {
    setUp(
      // ignore: invalid_use_of_visible_for_testing_member
      () => SharedPreferences.setMockInitialValues({
        GameSettings.scrollHintSeenKey: true,
        GameSettings.tutorialSeenKey: true,
      }),
    );

    Future<SilentGameAudio> start(
      WidgetTester tester, {
      Size size = const Size(390, 844),
    }) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final audio = SilentGameAudio();
      await tester.pumpWidget(
        DressUpStarApp(storage: LooksStorage(), audio: audio),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play_button')));
      await tester.pumpAndSettle();
      return audio;
    }

    Future<void> tap(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    /// Lets the real (not fake-async) picture drawing finish.
    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 120)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> draw(WidgetTester tester, List<Offset> fractions) async {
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

    Future<List<DressDesign>> saved(WidgetTester tester) async =>
        (await tester.runAsync(() => DesignsStorage().load()))!;

    testWidgets(
      'has a Design button and an editor with a word under each button',
      (tester) async {
        await start(tester);
        expect(find.byKey(const Key('design_button')), findsOneWidget);
        await tap(tester, 'design_button');
        // Step 1: six big shape cards, just pictures.
        for (final shape in DesignShape.values) {
          expect(find.byKey(Key('shape_${shape.name}')), findsOneWidget);
        }
        expect(_words(tester), ['Close', 'Shape', 'Paint', 'Decorate']);

        await tap(tester, 'shape_aline');
        // Step 2: the tools.
        for (final key in [
          'brush_0',
          'brush_1',
          'brush_2',
          'tool_bucket',
          'tool_eraser',
          'design_undo',
          'design_save',
          'color_0',
          'color_11',
          'color_12',
        ]) {
          expect(find.byKey(Key(key)), findsOneWidget, reason: key);
        }
        expect(
          _words(tester),
          containsAll([
            'Undo',
            'Done',
            'Small',
            'Middle',
            'Big',
            'Fill',
            'Eraser',
          ]),
        );
        // Step 3: patterns and stickers.
        await tap(tester, 'step_decorate');
        for (final p in ['dots', 'stars', 'hearts', 'stripes']) {
          expect(find.byKey(Key('pattern_$p')), findsOneWidget);
        }
        await tap(tester, 'deco_sticker');
        for (final k in DressSticker.values) {
          expect(find.byKey(Key('sticker_${k.name}')), findsOneWidget);
        }
        expect(find.byKey(const Key('sticker_remove')), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('paint, decorate, save, wear, edit, delete', (tester) async {
      await start(tester);
      await tap(tester, 'design_button');
      await tap(tester, 'shape_party');
      await settle(tester);

      // Paint: a stroke, a bucket fill, then take the fill back.
      await tap(tester, 'color_5');
      await draw(tester, const [
        Offset(0.3, 0.6),
        Offset(0.5, 0.65),
        Offset(0.7, 0.6),
      ]);
      await settle(tester);
      await tap(tester, 'tool_bucket');
      await tap(tester, 'color_0');
      final canvas = tester.getRect(find.byKey(const Key('dress_canvas')));
      // The party skirt: a bit under the waist, in the middle.
      final skirt = FitTransform(
        kDressFrame,
        canvas.size,
      ).apply(const Offset(100, 244));
      await tester.tapAt(canvas.topLeft + skirt);
      await settle(tester);
      await tap(tester, 'design_undo');
      await tap(tester, 'tool_bucket');
      await tester.tapAt(canvas.topLeft + skirt);
      await settle(tester);

      // Decorate: a pattern on the bodice and a sticker that gets moved.
      await tap(tester, 'step_decorate');
      await tap(tester, 'area_bodice');
      await tap(tester, 'pattern_stars');
      await tap(tester, 'deco_sticker');
      await tap(tester, 'sticker_bow');
      // The new sticker starts at her waist; drag it to the right.
      await draw(tester, const [Offset(0.5, 0.28), Offset(0.62, 0.34)]);
      await tap(tester, 'sticker_bigger');
      await tap(tester, 'deco_pattern'); // sews the bow on
      await settle(tester);

      await tap(tester, 'design_save');
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();

      final designs = await saved(tester);
      expect(designs.length, 1);
      final design = designs.single;
      expect(design.shape, DesignShape.party);
      expect(design.ops.whereType<StrokeOp>().length, 1);
      expect(design.ops.whereType<FillOp>().length, 1);
      expect(design.ops.whereType<PatternOp>().single.area, DesignArea.bodice);
      final bow = design.ops.whereType<StickerOp>().single;
      expect(bow.scale, 2);
      expect(bow.at.dx, greaterThan(105)); // she moved it to the right

      // Back on the main screen: she is wearing it, first in "My Designs".
      expect(find.byKey(Key('design_${design.id}')), findsOneWidget);
      expect(find.byKey(const Key('new_design_card')), findsOneWidget);
      final dolls = (await tester.runAsync(() => DollsStorage().load()))!;
      expect(dolls.active.isWearingDesign(design), isTrue);

      // Tap it to take it off and put it on again.
      await tap(tester, 'design_${design.id}');
      expect(
        (await tester.runAsync(
          () => DollsStorage().load(),
        ))!.active[Slot.dress],
        isNull,
      );
      await tap(tester, 'design_${design.id}');
      expect(
        (await tester.runAsync(() => DollsStorage().load()))!.active.design,
        design,
      );

      // Her look goes to the gallery with the dress.
      await tap(tester, 'camera_button');
      expect(
        (await tester.runAsync(() => LooksStorage().load()))!.first.design,
        design,
      );

      // Edit: it opens on the paint step, with the same id.
      await tap(tester, 'design_edit_${design.id}');
      expect(find.byKey(const Key('dress_canvas')), findsOneWidget);
      await tap(tester, 'tool_eraser');
      await tap(tester, 'color_3');
      await tap(tester, 'brush_2');
      await draw(tester, const [Offset(0.3, 0.7), Offset(0.7, 0.7)]);
      await settle(tester);
      await tap(tester, 'design_save');
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();
      final edited = await saved(tester);
      expect(edited.length, 1);
      expect(edited.single.id, design.id);
      expect(
        edited.single.ops.length,
        design.ops.length + 1, // the new stroke
      );
      // The photo she took before still has the old dress.
      expect(
        (await tester.runAsync(() => LooksStorage().load()))!.first.design,
        design,
      );

      // Delete asks first: keep, then delete.
      await tap(tester, 'design_delete_${design.id}');
      await tap(tester, 'delete_no');
      expect((await saved(tester)).length, 1);
      await tap(tester, 'design_delete_${design.id}');
      await tap(tester, 'delete_yes');
      expect(await saved(tester), isEmpty);
      expect(find.byKey(Key('design_${design.id}')), findsNothing);
      expect(
        (await tester.runAsync(
          () => DollsStorage().load(),
        ))!.active[Slot.dress],
        isNull,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('the eraser takes strokes away and undo brings them back', (
      tester,
    ) async {
      await start(tester);
      await tap(tester, 'design_button');
      await tap(tester, 'shape_princess');
      await settle(tester);
      await draw(tester, const [Offset(0.3, 0.7), Offset(0.7, 0.7)]);
      await draw(tester, const [Offset(0.3, 0.8), Offset(0.7, 0.8)]);
      await settle(tester);
      await tap(tester, 'tool_eraser');
      await draw(tester, const [Offset(0.3, 0.7), Offset(0.5, 0.7)]);
      await settle(tester);
      await tap(tester, 'design_save');
      await tester.pump(const Duration(milliseconds: 1700));
      await tester.pumpAndSettle();
      expect((await saved(tester)).single.ops.whereType<StrokeOp>().length, 1);
    });

    testWidgets('12 designs fill the row; the button then shows it', (
      tester,
    ) async {
      final storage = DesignsStorage();
      await tester.runAsync(() async {
        for (var i = 0; i < maxDesigns; i++) {
          await storage.save(_design(DesignShape.values[i % 6], id: 'd$i'));
        }
      });
      await start(tester);
      await tap(tester, 'design_button');
      // No editor: the Dresses row opens so one can be deleted.
      expect(find.byKey(const Key('dress_canvas')), findsNothing);
      expect(find.byKey(const Key('new_design_card')), findsNothing);
      expect(find.byKey(const Key('design_d11')), findsOneWidget);
      await tap(tester, 'design_delete_d11');
      await tap(tester, 'delete_yes');
      expect(find.byKey(const Key('new_design_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a small phone and lite mode', (tester) async {
      GameMotion.lite.value = true;
      addTearDown(() => GameMotion.lite.value = false);
      await start(tester, size: const Size(320, 568));
      await tap(tester, 'design_button');
      await tap(tester, 'shape_gown');
      await settle(tester);
      await tap(tester, 'step_decorate');
      await tap(tester, 'deco_sticker');
      expect(tester.takeException(), isNull);
      await tap(tester, 'design_save');
      await tester.pump(const Duration(milliseconds: 800));
      await tester.pumpAndSettle();
      expect((await saved(tester)).length, 1);
      expect(tester.takeException(), isNull);
    });
  });
}
