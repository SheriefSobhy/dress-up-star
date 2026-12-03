// Writes the SVG art for the Ramadan & Eid pack: Eid dresses, kids' kaftans
// and abayas, six hijab styles, the fanoos lantern, the Eid gift bag, the
// crescent-moon necklace and gold bangles.
//
//   dart run tool/generate_eid_art.dart
//
// It uses the drawing helpers of generate_clothes_art.dart.
// ignore_for_file: prefer_interpolation_to_compose_strings
import 'dart:math' as math;

import 'generate_beach_art.dart' show frill;
import 'generate_clothes_art.dart';

const String hennaGold = '#E0A81E';

// ------------------------------------------------------------------ helpers

/// A crescent moon of outer radius [r] centered on ([cx], [cy]), opening
/// towards [rot] degrees (0 = right).
String crescent(
  num cx,
  num cy,
  num r, {
  String fill = gold,
  String stroke = goldLine,
  double rot = -35,
  double width = 1.2,
}) {
  final inner = r * 0.78;
  final d = r * 0.42;
  final x = (d * d + r * r - inner * inner) / (2 * d);
  final y = math.sqrt(r * r - x * x);
  return '<path transform="translate(${n(cx)} ${n(cy)}) rotate(${n(rot)})" '
      'd="M${n(x)} ${n(-y)} A${n(r)} ${n(r)} 0 1 0 ${n(x)} ${n(y)} '
      'A${n(inner)} ${n(inner)} 0 0 1 ${n(x)} ${n(-y)} Z" '
      'fill="$fill" stroke="$stroke" stroke-width="${n(width)}" '
      'stroke-linejoin="round"/>';
}

/// Little sparkles scattered over the area with a fixed pattern.
String sparkles(Rect2 area, {int count = 14, int seed = 3, double size = 3.2}) {
  final rnd = math.Random(seed);
  final b = StringBuffer();
  for (var i = 0; i < count; i++) {
    final x = area.l + rnd.nextDouble() * (area.r - area.l);
    final y = area.t + rnd.nextDouble() * (area.b - area.t);
    if (i % 3 == 0) {
      b.write(glint(x, y, size * (0.8 + rnd.nextDouble() * 0.7)));
    } else {
      b.write(circle(x, y, 0.9 + rnd.nextDouble() * 0.8, white));
    }
  }
  return b.toString();
}

class Rect2 {
  const Rect2(this.l, this.t, this.r, this.b);
  final double l, t, r, b;
}

/// A little vine with leaves along a quadratic line.
String vine(num x0, num y0, num x1, num y1, {String color = gold}) {
  final mx = (x0 + x1) / 2, my = (y0 + y1) / 2 + 3;
  return line('M$x0 $y0 Q${n(mx)} ${n(my)} $x1 $y1', color, 1.4) +
      path(
        'M${n(mx - 5)} ${n(my - 2)} q3 -6 7 -4 q-2 6 -7 4 Z',
        leaf,
        extra: ' stroke="$leafLine" stroke-width="0.8"',
      );
}

/// A row of tiny flowers.
String flowerRow(num x0, num x1, num y, {int count = 6, double r = 2.6}) => [
  for (var i = 0; i < count; i++)
    flower(x0 + (x1 - x0) * i / (count - 1), y, r, white, deep),
].join();

/// Scallops (little arches) along the hem from [x0] to [x1].
String scallops(num x0, num x1, num y, String color, {int count = 9}) {
  final w = (x1 - x0) / count;
  final b = StringBuffer('M${n(x0)} ${n(y)}');
  for (var i = 0; i < count; i++) {
    b.write(' q${n(w / 2)} ${n(w * 0.8)} ${n(w)} 0');
  }
  return line(b.toString(), color, 2.4);
}

/// A narrow tulle layer of a skirt (drawn behind the main fabric).
String tier(num waist, num hem, num half, String fill) => shape(
  'M81 216 L119 216 C${n(100 + half * 0.85)} ${n(waist + 16)} '
  '${n(100 + half)} ${n(hem - 40)} ${n(100 + half)} ${n(hem - 4)} '
  'Q${n(100 + half * 0.5)} ${n(hem + 8)} 100 ${n(hem + 2)} '
  'Q${n(100 - half * 0.5)} ${n(hem + 8)} ${n(100 - half)} ${n(hem - 4)} '
  'C${n(100 - half)} ${n(hem - 40)} ${n(100 - half * 0.85)} '
  '${n(waist + 16)} 81 216 Z',
  fill: fill,
);

const String _bodice =
    'M86 168 Q100 179 114 168 Q126 169 127 181 L122 220 L78 220 L73 181 Q74 169 86 168 Z';

// -------------------------------------------------------------- Eid dresses

void eidDresses() {
  // 1. Sparkly: an A-line with sequins and glints.
  const sparkleSkirt =
      'M81 216 L119 216 C142 246 153 296 159 338 Q130 350 100 345 '
      'Q70 350 41 338 C47 296 58 246 81 216 Z';
  write(
    'eidSparkle',
    fabric(
          [sparkleSkirt, _bodice],
          inside: [
            for (var row = 0; row < 7; row++)
              for (var i = 0; i < 12; i++)
                circle(
                  46 + i * 9.4 + (row.isOdd ? 4.7 : 0),
                  236 + row * 15,
                  1.5,
                  row % 2 == 0 ? shine : white,
                ),
          ].join(),
        ) +
        line('M79 218 Q100 226 121 218', gold, 4) +
        sparkles(const Rect2(50, 176, 150, 338), count: 18) +
        star(100, 222, 5.4, gold, stroke: goldLine) +
        line('M86 169 Q100 179 114 169', gold, 2.4) +
        scallops(44, 156, 337, shine, count: 10),
  );
  write('eidSparkle_front', puffSleeves() + both(glint(76, 176, 3)));

  // 2. Embroidered: a straight dress with embroidery down the front.
  const straightSkirt =
      'M81 216 L119 216 C128 252 134 300 138 338 Q100 350 62 338 '
      'C66 300 72 252 81 216 Z';
  write(
    'eidEmbroidered',
    fabric([straightSkirt, _bodice]) +
        line('M86 169 Q100 179 114 169', gold, 3) +
        line('M100 180 L100 338', gold, 2) +
        [
          for (var y = 196.0; y < 330; y += 18)
            flower(100, y, 3.6, white, deep) +
                path(
                  'M95 ${n(y + 6)} q-5 -4 -8 1 q4 4 8 -1 Z M105 ${n(y + 6)} q5 -4 8 1 q-4 4 -8 -1 Z',
                  leaf,
                  extra: ' stroke="$leafLine" stroke-width="0.8"',
                ),
        ].join() +
        flowerRow(66, 134, 328, count: 8, r: 2.4) +
        line('M64 336 Q100 346 136 336', gold, 2.2) +
        line('M78 223 Q100 229 122 223', gold, 3) +
        both(vine(82, 190, 92, 212)),
  );
  write(
    'eidEmbroidered_front',
    shortSleeves(trim: gold) + both(flowerRow(68, 84, 192, count: 2, r: 2.2)),
  );

  // 3. Layered tulle.
  write(
    'eidTulle',
    tier(214, 346, 66, shine) +
        tier(214, 334, 54, light) +
        fabric(
          [
            'M81 216 L119 216 C140 240 148 276 152 316 '
                'Q130 326 100 320 Q70 326 48 316 C52 276 60 240 81 216 Z',
            _bodice,
          ],
          inside: [
            for (var i = 0; i < 6; i++)
              line(
                'M${52 + i * 3} ${290 + i * 6} Q100 ${300 + i * 6} ${148 - i * 3} ${290 + i * 6}',
                white,
                1.2,
                0.55,
              ),
          ].join(),
        ) +
        scallops(48, 152, 316, white, count: 8) +
        scallops(37, 163, 332, shine, count: 9) +
        line('M79 219 Q100 227 121 219', white, 4.6) +
        bow(100, 222, 0.7) +
        sparkles(const Rect2(54, 232, 146, 340), count: 12, seed: 8) +
        line('M86 169 Q100 179 114 169', white, 2.2),
  );
  write(
    'eidTulle_front',
    puffSleeves(fill: 'url(#puff)') + both(glint(77, 177, 3)),
  );

  // 4. Golden trim.
  const goldSkirt =
      'M81 216 L119 216 C138 248 148 296 153 340 Q128 350 100 346 '
      'Q72 350 47 340 C52 296 62 248 81 216 Z';
  write(
    'eidGolden',
    fabric([goldSkirt, _bodice]) +
        line('M86 169 Q100 179 114 169', gold, 3.4) +
        shape('M77 212 L123 212 L124 224 L76 224 Z', fill: gold) +
        line('M77 218 L123 218', goldLine, 1) +
        circle(100, 218, 4.4, shine, stroke: goldLine) +
        line('M49 330 Q100 346 151 330', gold, 6) +
        line('M49 330 Q100 346 151 330', goldLine, 1) +
        line('M51 338 Q100 354 149 338', gold, 2) +
        [
          for (var i = 0; i < 7; i++)
            glint(62 + i * 12.8, 334 + math.sin(i * 0.9) * 2 + 4, 2.6),
        ].join() +
        line('M86 188 Q100 196 114 188', gold, 1.6) +
        buttons(100, [196, 204], fill: gold),
  );
  write('eidGolden_front', shortSleeves(trim: gold));

  // 5. Pastel: soft tiers with a ribbon.
  write(
    'eidPastel',
    fabric(
          [
            'M81 216 L119 216 C132 224 144 256 148 284 Q100 296 52 284 C56 256 68 224 81 216 Z',
            'M52 280 Q100 292 148 280 C152 304 156 322 160 340 Q130 352 100 347 Q70 352 40 340 C44 322 48 304 52 280 Z',
            _bodice,
          ],
          inside:
              line('M52 284 Q100 296 148 284', deep, 1.4, 0.5) +
              flowerRow(60, 140, 306, count: 7, r: 2.6),
        ) +
        frill(52, 148, 284, fill: white, r: 4.2, bow: 5) +
        frill(42, 158, 340, fill: shine, r: 4.2, bow: 5) +
        line('M79 219 Q100 227 121 219', white, 4.4) +
        bow(100, 221, 0.9, fill: white) +
        flower(86, 188, 3.6, white, deep) +
        flower(114, 188, 3.6, white, deep) +
        sparkles(const Rect2(60, 226, 140, 272), count: 5, seed: 5),
  );
  write(
    'eidPastel_front',
    puffSleeves() + both(flower(73, 178, 3.2, white, deep)),
  );

  // 6. A long party gown with a sash.
  const gown =
      'M81 216 L119 216 Q124 250 133 288 Q146 322 162 347 Q130 358 100 352 '
      'Q70 358 38 347 Q54 322 67 288 Q76 250 81 216 Z';
  write(
    'eidGown',
    fabric(
          [gown, _bodice],
          inside:
              [
                for (var i = 0; i < 5; i++)
                  line(
                    'M${88 + i * 6} 224 Q${70 + i * 15} ${290 + i * 4} ${52 + i * 24} 350',
                    deep,
                    1.3,
                    0.3,
                  ),
              ].join() +
              line('M112 232 Q124 292 140 336', shine, 3.4, 0.6),
        ) +
        shape('M76 212 L124 212 L123 227 L77 227 Z', fill: gold) +
        line('M77 219 L123 219', goldLine, 1) +
        shape(
          'M112 226 Q132 246 128 290 L120 288 Q122 252 108 228 Z',
          fill: gold,
        ) +
        star(100, 219, 5.2, white, stroke: goldLine) +
        line('M86 169 Q100 179 114 169', gold, 2.6) +
        sparkles(const Rect2(48, 240, 152, 346), count: 16, seed: 11) +
        line('M40 346 Q100 360 160 346', gold, 3.4) +
        scallops(42, 158, 351, shine, count: 9),
  );
  write('eidGown_front', shortSleeves(trim: gold) + both(glint(76, 180, 3)));
}

// --------------------------------------------------------- kaftans, abayas

/// A loose kid's kaftan from the shoulders to just above the ankles.
const String kaftanBody =
    'M86 167 Q72 168 68 184 L72 214 L66 262 L57 330 Q100 342 143 330 '
    'L134 262 L128 214 L132 184 Q128 168 114 167 Q100 179 86 167 Z';

/// Wide sleeves with a [cuff] and [extra] decoration.
String kaftanSleeves({String cuff = gold, String extra = ''}) =>
    longSleeves(wide: true, cuff: cuff, extra: extra);

void kaftans() {
  // Floral embroidery: down the front, round the neck and along the hem.
  write(
    'eidKaftanFloral',
    fabric([kaftanBody]) +
        line('M86 169 Q100 181 114 169', gold, 2.6) +
        shape('M95 178 L105 178 L106 250 L94 250 Z', fill: light) +
        line('M100 178 L100 250', deep, 1, 0.5) +
        [
          for (final y in [190.0, 206, 222, 238])
            flower(100, y, 3.6, white, deep),
        ].join() +
        both(vine(78, 236, 90, 262) + flower(76, 252, 3, white, deep)) +
        flowerRow(63, 137, 322, count: 9, r: 2.6) +
        line('M58 328 Q100 340 142 328', gold, 2.4) +
        line('M58 314 Q100 326 142 314', gold, 1.2, 0.8),
  );
  write(
    'eidKaftanFloral_front',
    kaftanSleeves(extra: flower(66, 220, 3, white, deep)),
  );

  // Stars: a starry night with a golden border.
  write(
    'eidKaftanStars',
    fabric(
          [kaftanBody],
          inside: [
            for (var row = 0; row < 7; row++)
              for (var i = 0; i < 6; i++)
                star(
                  68 + i * 13 + (row.isOdd ? 6.5 : 0),
                  190 + row * 22,
                  3.6,
                  white,
                ),
          ].join(),
        ) +
        line('M86 169 Q100 181 114 169', gold, 2.6) +
        shape('M60 300 L140 300 L143 330 Q100 342 57 330 Z', fill: gold) +
        line('M59 308 L141 308', goldLine, 1) +
        [
          for (var i = 0; i < 7; i++) star(66 + i * 11.4, 318, 3.6, white),
        ].join() +
        crescent(100, 196, 7, rot: -30) +
        star(106, 192, 2.6, white),
  );
  write(
    'eidKaftanStars_front',
    kaftanSleeves(extra: star(66, 218, 3.6, white) + star(70, 200, 2.8, gold)),
  );

  // Gold: an arabesque border and golden collar.
  write(
    'eidKaftanGold',
    fabric([kaftanBody]) +
        shape(
          'M86 167 Q100 179 114 167 L108 176 Q100 188 92 176 Z',
          fill: gold,
        ) +
        line('M100 188 L100 232', gold, 2.4) +
        [
          for (final y in [196.0, 208, 220])
            path('M100 ${n(y - 5)} l4 5 l-4 5 l-4 -5 Z', gold),
        ].join() +
        shape('M61 296 L139 296 L143 330 Q100 342 57 330 Z', fill: gold) +
        [
          for (var i = 0; i < 6; i++)
            path(
              'M${66 + i * 11.6} 313 l5.8 -9 l5.8 9 l-5.8 9 Z',
              shine,
              extra: ' stroke="$goldLine" stroke-width="0.9"',
            ),
        ].join() +
        line('M60 300 L140 300', goldLine, 1) +
        line('M72 262 Q100 272 128 262', gold, 1.4, 0.8),
  );
  write(
    'eidKaftanGold_front',
    kaftanSleeves(
      extra:
          line('M62 226 L78 230', gold, 3) + line('M72 200 L66 214', gold, 2),
    ),
  );
}

void abayas() {
  // The front of an open abaya: left and right halves over a light dress.
  String left(num hem) =>
      'M87 167 Q72 168 69 184 L73 214 L66 270 L56 ${n(hem)} Q76 ${n(hem + 6)} 95 ${n(hem + 2)} '
      'L95 200 Q89 184 87 167 Z';
  String right(num hem) =>
      'M113 167 Q128 168 131 184 L127 214 L134 270 L144 ${n(hem)} Q124 ${n(hem + 6)} 105 ${n(hem + 2)} '
      'L105 200 Q111 184 113 167 Z';
  String abaya({String inside = '', num hem = 336}) =>
      shape(
        'M86 168 Q100 180 114 168 L110 ${n(hem)} Q100 ${n(hem + 6)} 90 ${n(hem)} Z',
        fill: cream,
      ) +
      line('M100 182 L100 ${n(hem)}', '#E6D2C0', 1) +
      fabric([left(hem), right(hem)], inside: inside) +
      line('M95 200 L95 ${n(hem + 2)}', gold, 2.2) +
      line('M105 200 L105 ${n(hem + 2)}', gold, 2.2) +
      line('M87 168 Q95 186 95 200 M113 168 Q105 186 105 200', gold, 2.2);

  // Flowers: embroidery up both fronts and round the hem.
  write(
    'eidAbayaFlowers',
    abaya() +
        both(
          [
                for (final y in [232.0, 262, 292, 318])
                  flower(84 - (y - 232) * 0.05, y, 3.8, pinkFlower, deep),
              ].join() +
              vine(78, 244, 90, 276) +
              vine(74, 280, 88, 306),
        ) +
        line('M56 332 Q100 344 144 332', gold, 2.2),
  );
  write(
    'eidAbayaFlowers_front',
    kaftanSleeves(extra: flower(66, 218, 3, pinkFlower, deep)),
  );

  // Crescent: a moon and stars on the chest and hem.
  write(
    'eidAbayaCrescent',
    abaya() +
        both(
          crescent(82, 196, 6.4, rot: -30) +
              star(88, 192, 2.2, white) +
              [
                for (var i = 0; i < 5; i++)
                  star(64 + i * 6.2, 322 + (i.isEven ? 0 : 4), 2.6, gold),
              ].join() +
              line('M69 296 Q82 304 94 297', gold, 1.4),
        ) +
        line('M56 332 Q100 344 144 332', gold, 2.2),
  );
  write(
    'eidAbayaCrescent_front',
    kaftanSleeves(
      extra: crescent(67, 216, 5, rot: -30) + star(72, 206, 2, white),
    ),
  );

  // Lace: scalloped lace edges and a lace yoke.
  write(
    'eidAbayaLace',
    abaya(
          inside: [
            for (var y = 178.0; y < 220; y += 7)
              for (var x = 66.0; x < 134; x += 7)
                circle(x + (y % 14 == 0 ? 3.5 : 0), y, 1.3, white),
          ].join(),
        ) +
        both(
          scallops(57, 95, 330, white, count: 6) +
              line('M62 306 Q78 312 94 306', white, 1.6, 0.8) +
              [
                for (var i = 0; i < 5; i++)
                  circle(66 + i * 7, 320 - (i.isEven ? 0 : 3), 1.6, white),
              ].join(),
        ) +
        line('M72 226 Q100 238 128 226', white, 1.6, 0.8),
  );
  write(
    'eidAbayaLace_front',
    kaftanSleeves(
      cuff: white,
      extra:
          scallops(58, 80, 240, white, count: 3) + circle(68, 224, 1.4, white),
    ),
  );
}

const String pinkFlower = '#FF9EC4';

// ------------------------------------------------------------------ hijabs

/// The face opening (it matches the hood of the burkinis).
const String _opening =
    'M100 70 C133 70 151 90 151 114 C151 140 130 157 100 157 '
    'C70 157 49 140 49 114 C49 90 67 70 100 70 Z';

/// A hijab: the cloth over her head and shoulders, with the face open.
/// [drop] is how far it falls over her shoulders (the bottom edge).
String veil(num drop, {double wide = 1}) {
  final w = 24 * wide;
  return 'M100 38 C150 38 172 74 171 112 C170 142 158 160 ${n(100 + w + 28)} 178 '
      'Q${n(100 + w + 27)} ${n(drop - 14)} ${n(100 + w + 10)} ${n(drop - 2)} '
      'Q100 ${n(drop + 12)} ${n(100 - w - 10)} ${n(drop - 2)} '
      'Q${n(100 - w - 27)} ${n(drop - 14)} ${n(100 - w - 28)} 178 '
      'C42 160 30 142 29 112 C28 74 50 38 100 38 Z';
}

/// The hijab fabric (with its pattern spot and shading), the face opening
/// edged in [trim], and soft folds.
String hijab(
  String outer, {
  String inside = '',
  String over = '',
  String trim = white,
  double trimWidth = 3.6,
  num foldY = 188,
}) {
  final both = '$outer $_opening';
  return '<clipPath id="fabric"><path d="$both" clip-rule="evenodd"/></clipPath>'
      '<path d="$both" fill="$base" fill-rule="evenodd"/>'
      '<g id="pattern"/>'
      '<path d="$both" fill="url(#shade)" fill-rule="evenodd"/>'
      '<path d="$both" fill="url(#down)" fill-rule="evenodd"/>'
      '<g clip-path="url(#fabric)">$inside'
      // Soft folds over her shoulders and a highlight on the crown.
      '${line('M44 150 Q62 $foldY 96 ${n(foldY + 24)}', deep, 1.5, 0.35)}'
      '${line('M156 150 Q138 $foldY 104 ${n(foldY + 24)}', deep, 1.5, 0.35)}'
      '${line('M70 190 Q100 204 130 190', white, 2.4, 0.28)}'
      '</g>'
      '<path d="$both" fill="none" stroke="$deep" stroke-width="1.8" '
      'stroke-linejoin="round" fill-rule="evenodd"/>'
      '${line(_opening, trim, trimWidth)}'
      '${line(_opening, deep, 1, 0.55)}'
      '${line('M56 66 Q72 50 94 47', white, 4, 0.5)}'
      '$over';
}

void hijabs() {
  final long = veil(214, wide: 0.85);

  // 1. A simple wrap with a crossed fold at the neck.
  write(
    'hijabWrap',
    hijab(
      long,
      over:
          path(
            'M58 176 Q84 184 102 204 Q76 202 56 188 Z',
            light,
            extra: ' opacity="0.75"',
          ) +
          line('M60 180 Q84 190 100 202', white, 1.4, 0.55),
    ),
  );

  // 2. A flower pin.
  write(
    'hijabFlower',
    hijab(
      long,
      over:
          line('M138 138 Q146 168 134 196', deep, 1.4, 0.4) +
          path(
            'M128 156 q-12 -2 -14 6 q8 8 14 -6 Z M134 168 q10 -4 16 2 q-8 8 -16 -2 Z',
            leaf,
            extra: ' stroke="$leafLine" stroke-width="0.9"',
          ) +
          flower(138, 152, 7, pinkFlower, deep) +
          flower(124, 164, 5, white, deep) +
          flower(148, 168, 4.4, shine, deep),
    ),
  );

  // 3. Sporty: close fitting, stopping at her shoulders, striped edge.
  final short = veil(200, wide: 0.5);
  write(
    'hijabSporty',
    hijab(
      short,
      trim: white,
      trimWidth: 5,
      over:
          line(_opening, shine, 1.4, 0.9) +
          line('M33 124 Q36 90 62 62', white, 2.2, 0.75) +
          line('M39 130 Q42 96 66 68', white, 2.2, 0.75) +
          line('M167 124 Q164 90 138 62', white, 2.2, 0.75) +
          line('M161 130 Q158 96 134 68', white, 2.2, 0.75) +
          star(100, 197, 6, white, stroke: deep) +
          line('M70 186 Q100 198 130 186', deep, 1.2, 0.4),
      foldY: 176,
    ),
  );

  // 4. Sparkle trim: gold edge and glints.
  write(
    'hijabSparkle',
    hijab(
      long,
      trim: gold,
      trimWidth: 3.4,
      over:
          line(_opening, '#FFF3B0', 1, 0.9) +
          scallops(70, 130, 212, gold, count: 6) +
          [
            for (var i = 0; i < 9; i++)
              circle(
                64 + i * 9,
                206 + math.sin(i * 1.3) * 3,
                1.8,
                i.isEven ? gold : white,
              ),
          ].join() +
          glint(62, 100, 4.4) +
          glint(142, 90, 3.6) +
          glint(138, 192, 3.4) +
          glint(60, 170, 3) +
          glint(106, 50, 3),
    ),
  );

  // 5. Bow: a bow at the side of her head.
  write(
    'hijabBow',
    hijab(
      long,
      over:
          line('M52 84 Q42 110 48 148', deep, 1.4, 0.4) +
          bow(142, 86, 1.55, fill: pinkFlower) +
          shape('M139 94 L135 114 L141 111 Z', fill: pinkFlower) +
          shape('M147 94 L153 112 L146 110 Z', fill: pinkFlower),
    ),
  );

  // 6. Two-tone: a lighter band around her face, a darker drape.
  write(
    'hijabTwoTone',
    hijab(
      long,
      inside: path(
        'M100 52 C148 52 164 84 163 116 C162 150 134 172 100 172 '
        'C66 172 38 150 37 116 C36 84 52 52 100 52 Z',
        light,
      ),
      over:
          line(
            'M100 52 C148 52 164 84 163 116 C162 150 134 172 100 172 '
            'C66 172 38 150 37 116 C36 84 52 52 100 52 Z',
            white,
            1.4,
            0.8,
          ) +
          line('M66 196 Q100 210 134 196', white, 2.6, 0.7),
    ),
  );
}

// ------------------------------------------------------------- accessories

/// Her hand, over what she holds.
const String hand =
    '<circle cx="135.5" cy="252" r="8.2" fill="#FFDCC8" stroke="#DE9F84" stroke-width="1.6"/>'
    '<ellipse cx="130" cy="249" rx="3" ry="4.2" fill="#FFDCC8" stroke="#DE9F84" '
    'stroke-width="1.2" transform="rotate(25 130 249)"/>';

void accessories() {
  // The fanoos: a lit lantern that hangs from her hand. The warm halo is
  // part of the picture; the game swings it and makes it breathe.
  const halo =
      '<defs><radialGradient id="halo" cx="0.5" cy="0.5" r="0.5">'
      '<stop offset="0" stop-color="#FFE9A0" stop-opacity="0.75"/>'
      '<stop offset="0.5" stop-color="#FFD060" stop-opacity="0.3"/>'
      '<stop offset="1" stop-color="#FFC040" stop-opacity="0"/></radialGradient>'
      '<radialGradient id="flame" cx="0.5" cy="0.62" r="0.5">'
      '<stop offset="0" stop-color="#FFFBE0"/><stop offset="0.5" stop-color="#FFE27A"/>'
      '<stop offset="1" stop-color="#FFB94A"/></radialGradient></defs>';
  const glass = 'M126 277 L145 277 L149 297 L145 313 L126 313 L122 297 Z';
  write(
    'handFanoos',
    halo +
        circle(135.5, 295, 36, 'url(#halo)') +
        line('M135.5 252 L135.5 262', goldLine, 1.8) +
        circle(135.5, 262, 3.4, 'none', stroke: goldLine, width: 1.6) +
        // The lit glass, with a flame and cut-out star and crescent.
        '<clipPath id="glass"><path d="$glass"/></clipPath>' +
        path(glass, 'url(#flame)') +
        '<g clip-path="url(#glass)">'
            '${circle(135.5, 297, 11, '#FFFFFF')}'
            '<g opacity="0.55">${circle(135.5, 297, 16, '#FFE9A0')}</g>'
            '</g>' +
        crescent(131, 292, 5.4, fill: base, stroke: deep, rot: -20, width: 1) +
        star(140, 287, 3, base, stroke: deep) +
        circle(138, 303, 1.6, base) +
        circle(130, 305, 1.2, base) +
        line(
          'M126 277 L122 297 L126 313 M145 277 L149 297 L145 313',
          deep,
          1.8,
        ) +
        line('M135.5 277 L135.5 313', deep, 1, 0.45) +
        line(glass, deep, 1.8) +
        // Cap, finial and base.
        shape('M121 277 L150 277 L143 267 L128 267 Z', fill: base) +
        line('M126 271 L145 271', shine, 1.4, 0.8) +
        circle(135.5, 265.5, 3.2, gold, stroke: goldLine) +
        shape('M120 313 L151 313 L147 321 L124 321 Z', fill: base) +
        circle(135.5, 324, 2.4, gold, stroke: goldLine) +
        line('M126 281 Q124 290 124.6 298', white, 2, 0.7) +
        hand,
  );

  // The Eid gift bag: tissue paper, a ribbon and a crescent.
  const bag = 'M122 276 L151 276 L155 322 Q137 329 119 322 Z';
  write(
    'handGiftBag',
    // Handles.
    line('M127 277 Q130 252 135.5 252 Q141 252 146 277', deep, 4.6) +
        line('M127 277 Q130 252 135.5 252 Q141 252 146 277', gold, 2.6) +
        // Tissue paper.
        shape(
          'M126 277 L124 262 L131 270 L135 260 L140 270 L147 262 L146 277 Z',
          fill: white,
        ) +
        line('M131 270 L130 277 M140 270 L141 277', pinkFlower, 1.2) +
        fabric(
          [bag],
          inside:
              line('M120 288 L154 288', white, 2.4, 0.5) +
              [
                for (var i = 0; i < 4; i++)
                  star(126 + i * 9.5, 314 + (i.isEven ? 0 : -3), 2.2, white),
              ].join(),
        ) +
        crescent(137, 301, 8.4, rot: -25) +
        star(145, 294, 3.2, gold, stroke: goldLine) +
        line('M124 281 Q122 300 123 318', white, 2.2, 0.55) +
        shape('M133 276 L137.5 281 L142 276 Z', fill: gold) +
        glint(150, 312, 3) +
        hand,
  );

  // The crescent-moon necklace.
  write(
    'neckCrescent',
    line('M82 165 C80 196 120 196 118 165', '#B07A12', 2.9) +
        line('M82 165 C80 196 120 196 118 165', 'url(#gold)', 1.3) +
        line('M82 165 C80 196 120 196 118 165', '#FFF6C8', 0.5, 0.9) +
        '<path d="M82 165 C80 196 120 196 118 165" fill="none" stroke="#FFF6C8" stroke-width="0.5" stroke-dasharray="1.2 1.6" opacity="0.9"/>' +
        circle(100, 190.5, 1.8, 'none', stroke: goldLine, width: 1.6) +
        '<g transform="translate(100 201)">'
            '<path d="M5.5 -7 A9 9 0 1 0 5.5 7 A7 7 0 0 1 5.5 -7 Z" fill="url(#metal)" '
            'stroke="$deep" stroke-width="1.5" stroke-linejoin="round"/>'
            '</g>' +
        star(104.5, 201, 2.6, gold, stroke: goldLine) +
        glint(95, 197, 2.6) +
        glint(106, 209, 2),
  );

  // Gold bangles: a stack on her left wrist.
  String bangle(num y) =>
      '<g transform="translate(66.4 $y) rotate(11) scale(1.3)">'
      '<path d="M-8.2 -1 Q0 4.2 8.2 -1" fill="none" stroke="$deep" stroke-width="3.4" '
      'stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M-8.2 -1 Q0 4.2 8.2 -1" fill="none" stroke="url(#metal)" stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round"/>'
      '<path d="M-6.4 0.5 Q-2 2.8 2 2.8" fill="none" stroke="#FFFFFF" stroke-width="0.7" '
      'stroke-linecap="round" opacity="0.9"/></g>';
  write(
    'wristGoldBangles',
    bangle(232.6) +
        bangle(237.4) +
        bangle(242.2) +
        bangle(247) +
        glint(61.6, 236, 3) +
        glint(71, 244, 2.4),
  );
}

void main() {
  eidDresses();
  kaftans();
  abayas();
  hijabs();
  accessories();
}
