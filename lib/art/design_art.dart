import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/game_item.dart';
import '../models/outfit.dart';
import 'doll_art.dart';
import 'art_library.dart';

// =============================================================================
//  "Design your own dress": the art.
//
//  A designed dress is drawn by code as SVG (never from a file per dress):
//    * `dressDesign.svg`        the bodice, skirt and trim (under her arms)
//    * `dressDesign_front.svg`  the sleeves (over her arms)
//  Those two files are empty placeholders; `ArtLayer.edit` swaps in the real
//  drawing, so a designed dress goes through exactly the same pipeline as
//  every other dress: 2.5D shading, swinging skirt, poses, dance, photos.
//
//  Paint, patterns and stickers are drawn inside clip paths of the dress, so
//  they never leave its shape; the folds, shading and outline are drawn on
//  top, so the paint follows them.
// =============================================================================

const String _placeholder = 'assets/svg/items/dressDesign.svg';

/// The asset behind a designed dress layer ([suffix] '' or '_front').
String designAsset(String suffix) =>
    _placeholder.replaceFirst('.svg', '$suffix.svg');

/// The layer for [design]; [suffix] is '' (the dress) or '_front' (sleeves).
ArtLayer designLayer(DressDesign design, [String suffix = '']) => ArtLayer(
  designAsset(suffix),
  slot: Slot.dress,
  variant: design.key,
  edit: (_) => designSvg(design, suffix),
);

/// The part of doll space that shows a dress best.
const Rect kDressFrame = Rect.fromLTRB(22, 150, 178, 362);

// ---------------------------------------------------------------- geometry

String _n(double v) => v.toStringAsFixed(1);

/// A scalloped hem from x [from] to x [to] along y [y] (path commands).
String _scallop(double from, double to, double y, int count, double depth) {
  final step = (to - from) / count;
  final b = StringBuffer();
  for (var i = 0; i < count; i++) {
    final x0 = from + step * i;
    b.write(
      'Q${_n(x0 + step / 2)} ${_n(y + depth)} ${_n(x0 + step)} ${_n(y)} ',
    );
  }
  return b.toString();
}

/// Where the parts of one dress shape are (all in doll space).
class DressGeometry {
  const DressGeometry({
    required this.skirt,
    required this.hemTop,
    required this.widths,
    required this.sleeve,
    required this.bodice,
    this.seams = const [],
  });

  /// One path (SVG path data) for each part.
  final String skirt;
  final String bodice;

  /// One sleeve's ellipse (rx, ry); the other is its mirror image.
  final (double, double) sleeve;

  /// The hem band starts here (it is the "trim" with the belt).
  final double hemTop;

  /// Half the skirt's width at some heights (for fold lines).
  final List<(double, double)> widths;

  /// Wavy tier lines across the skirt (heights), for the ruffle dress.
  final List<double> seams;

  double halfWidthAt(double y) {
    if (y <= widths.first.$1) return widths.first.$2;
    for (var i = 1; i < widths.length; i++) {
      if (y <= widths[i].$1) {
        final a = widths[i - 1], b = widths[i];
        final t = (y - a.$1) / (b.$1 - a.$1);
        return a.$2 + (b.$2 - a.$2) * t;
      }
    }
    return widths.last.$2;
  }

  double get hemY => widths.last.$1;
}

const String _bodiceRound =
    'M86 168 Q93 166 100 175 Q107 166 114 168 Q126 169 127 181 '
    'L122 220 L78 220 L73 181 Q74 169 86 168 Z';
const String _bodiceStraps =
    'M80 198 L82 172 L90 172 Q100 188 110 172 L118 172 L120 198 '
    'L121 220 L79 220 Z';

final Map<DesignShape, DressGeometry> _geometry = {
  DesignShape.princess: DressGeometry(
    skirt:
        'M82 216 L118 216 C134 250 160 296 170 340 '
        '${_scallop(170, 30, 340, 8, 11)}'
        'C40 296 66 250 82 216 Z',
    bodice: _bodiceRound,
    sleeve: (13.5, 12),
    hemTop: 322,
    widths: const [(216, 18), (280, 48), (340, 70)],
  ),
  DesignShape.aline: DressGeometry(
    skirt:
        'M82 216 L118 216 C128 246 146 288 154 318 '
        'Q100 332 46 318 C54 288 72 246 82 216 Z',
    bodice: _bodiceRound,
    sleeve: (9.5, 8),
    hemTop: 302,
    widths: const [(216, 18), (270, 38), (318, 54)],
  ),
  DesignShape.ruffle: DressGeometry(
    skirt:
        'M82 216 L118 216 C130 248 146 288 156 322 '
        '${_scallop(156, 44, 322, 7, 9)}'
        'C54 288 70 248 82 216 Z',
    bodice: _bodiceRound,
    sleeve: (12, 10),
    hemTop: 306,
    widths: const [(216, 18), (270, 40), (322, 56)],
    seams: const [258, 292],
  ),
  DesignShape.mermaid: DressGeometry(
    skirt:
        'M82 216 L118 216 C128 250 124 292 126 318 '
        'C134 330 148 342 156 348 Q100 364 44 348 '
        'C52 342 66 330 74 318 C76 292 72 250 82 216 Z',
    bodice: _bodiceStraps,
    sleeve: (8.5, 7),
    hemTop: 330,
    widths: const [(216, 18), (260, 26), (318, 26), (348, 56)],
  ),
  DesignShape.party: DressGeometry(
    skirt:
        'M81 216 L119 216 C152 226 154 262 126 270 '
        'Q100 278 74 270 C46 262 48 226 81 216 Z',
    bodice: _bodiceRound,
    sleeve: (10.5, 9.5),
    hemTop: 258,
    widths: const [(216, 19), (240, 50), (270, 30)],
  ),
  DesignShape.gown: DressGeometry(
    skirt:
        'M82 216 L118 216 C130 262 152 306 160 344 '
        'Q100 358 40 344 C48 306 70 262 82 216 Z',
    bodice: _bodiceStraps,
    sleeve: (9, 7.5),
    hemTop: 328,
    widths: const [(216, 18), (280, 44), (344, 60)],
  ),
};

DressGeometry geometryFor(DesignShape shape) => _geometry[shape]!;

/// The belt (trim): a band around her waist.
const Rect kBelt = Rect.fromLTWH(77, 211, 46, 10);

/// Shoulder centers of the two sleeves.
const Offset kSleeveLeft = Offset(77, 180);
const Offset kSleeveRight = Offset(123, 180);

/// Tiny parser for the absolute SVG path commands used above
/// (M L C Q Z), so the same shapes can be used for clipping and tapping.
Path parseDressPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MLCQZ]|-?\d+(?:\.\d+)?').allMatches(d).toList();
  var i = 0;
  double num() => double.parse(tokens[i++][0]!);
  var cmd = '';
  while (i < tokens.length) {
    final t = tokens[i][0]!;
    if (RegExp('[MLCQZ]').hasMatch(t)) {
      cmd = t;
      i++;
      if (cmd == 'Z') {
        path.close();
        continue;
      }
    }
    switch (cmd) {
      case 'M':
        path.moveTo(num(), num());
        cmd = 'L';
      case 'L':
        path.lineTo(num(), num());
      case 'C':
        path.cubicTo(num(), num(), num(), num(), num(), num());
      case 'Q':
        path.quadraticBezierTo(num(), num(), num(), num());
      default:
        i++;
    }
  }
  return path;
}

Path _ellipsePath(Offset c, (double, double) r) =>
    Path()
      ..addOval(Rect.fromCenter(center: c, width: r.$1 * 2, height: r.$2 * 2));

/// The area of the dress at [p] (doll space), or null outside the dress.
DesignArea? areaAt(DesignShape shape, Offset p) {
  final g = geometryFor(shape);
  if (_ellipsePath(kSleeveLeft, g.sleeve).contains(p) ||
      _ellipsePath(kSleeveRight, g.sleeve).contains(p)) {
    return DesignArea.sleeves;
  }
  if (kBelt.contains(p)) return DesignArea.trim;
  final skirt = parseDressPath(g.skirt);
  if (skirt.contains(p)) {
    return p.dy >= g.hemTop
        ? DesignArea.trim
        : (p.dy < 221 ? DesignArea.bodice : DesignArea.skirt);
  }
  if (parseDressPath(g.bodice).contains(p)) return DesignArea.bodice;
  return null;
}

/// Everything painted on the body of the dress (not the sleeves), for
/// clipping live strokes in the editor.
Path dressBodyPath(DesignShape shape) {
  final g = geometryFor(shape);
  return Path()
    ..addPath(parseDressPath(g.skirt), Offset.zero)
    ..addPath(parseDressPath(g.bodice), Offset.zero)
    ..addRect(kBelt);
}

/// The two sleeves, for clipping live strokes in the editor.
Path dressSleevesPath(DesignShape shape) {
  final g = geometryFor(shape);
  return Path()
    ..addPath(_ellipsePath(kSleeveLeft, g.sleeve), Offset.zero)
    ..addPath(_ellipsePath(kSleeveRight, g.sleeve), Offset.zero);
}

// ------------------------------------------------------------------ paint

const String _line = '#7A3A6A';
const String _glitterBase = '#E6D3FF';

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

/// The flat color of paint number [paint] (glitter is a sparkly lilac).
String paintHex(int paint) =>
    paint >= glitterPaint ? _glitterBase : _hex(designColors[paint]);

Color paintColor(int paint) => paint >= glitterPaint
    ? const Color(0xFFE6D3FF)
    : designColors[paint.clamp(0, designColors.length - 1)];

/// Brush widths (doll units) for sizes 0, 1, 2.
const List<double> brushWidths = [3.2, 6.5, 11];

String _starD(double x, double y, double r) =>
    'M${_n(x)} ${_n(y - r)} Q${_n(x)} ${_n(y)} ${_n(x + r)} ${_n(y)} '
    'Q${_n(x)} ${_n(y)} ${_n(x)} ${_n(y + r)} Q${_n(x)} ${_n(y)} '
    '${_n(x - r)} ${_n(y)} Q${_n(x)} ${_n(y)} ${_n(x)} ${_n(y - r)} Z';

/// A few tiny stars at [points], white and gold.
String _sparkles(Iterable<Offset> points, double size) {
  final white = StringBuffer(), gold = StringBuffer();
  var i = 0;
  for (final p in points) {
    final r = size * (0.8 + 0.25 * ((i * 7) % 4)) + 1.2;
    // A little off the line, so it sparkles around the stroke.
    final dx = ((i * 5) % 7 - 3) * size * 0.22;
    final dy = ((i * 3) % 5 - 2) * size * 0.22;
    (i.isEven ? white : gold).write(_starD(p.dx + dx, p.dy + dy, r));
    i++;
  }
  return '<path d="$white" fill="#FFFFFF"/><path d="$gold" fill="#FFC93C"/>';
}

String _strokeSvg(StrokeOp s) {
  final pts = s.points;
  if (pts.isEmpty) return '';
  final w = brushWidths[s.size];
  final d = StringBuffer('M${_n(pts[0].dx)} ${_n(pts[0].dy)} ');
  if (pts.length == 1) {
    d.write('L${_n(pts[0].dx + 0.01)} ${_n(pts[0].dy)}');
  } else {
    for (var i = 1; i < pts.length - 1; i++) {
      final mid = (pts[i] + pts[i + 1]) / 2;
      d.write(
        'Q${_n(pts[i].dx)} ${_n(pts[i].dy)} ${_n(mid.dx)} ${_n(mid.dy)} ',
      );
    }
    d.write('L${_n(pts.last.dx)} ${_n(pts.last.dy)}');
  }
  final line =
      '<path d="$d" fill="none" stroke="${paintHex(s.paint)}" '
      'stroke-width="${_n(w)}" stroke-linecap="round" stroke-linejoin="round"/>';
  if (s.paint < glitterPaint) return line;
  // Glitter: sparkles along the stroke (about every 5 units).
  final spots = <Offset>[];
  var since = 99.0;
  for (var i = 0; i < pts.length; i++) {
    if (i > 0) since += (pts[i] - pts[i - 1]).distance;
    if (since >= 4.5) {
      spots.add(pts[i]);
      since = 0;
    }
  }
  return line + _sparkles(spots, w * 0.55);
}

/// Where each area's fill, pattern and sparkles are clipped to.
String _region(
  DesignArea area,
  String content,
  DressGeometry g, {
  required bool front,
}) {
  if (front) {
    return area == DesignArea.sleeves
        ? '<g clip-path="url(#sleeves)">$content</g>'
        : '';
  }
  switch (area) {
    case DesignArea.bodice:
      return '<g clip-path="url(#bodice)"><g clip-path="url(#above)">$content</g></g>';
    case DesignArea.skirt:
      return '<g clip-path="url(#skirt)"><g clip-path="url(#mid)">$content</g></g>';
    case DesignArea.trim:
      return '<g clip-path="url(#belt)">$content</g>'
          '<g clip-path="url(#skirt)"><g clip-path="url(#hem)">$content</g></g>';
    case DesignArea.sleeves:
      return '';
  }
}

Rect _areaBounds(DesignArea area, DressGeometry g) {
  switch (area) {
    case DesignArea.bodice:
      return const Rect.fromLTRB(68, 164, 132, 212);
    case DesignArea.skirt:
      return Rect.fromLTRB(24, 220, 176, g.hemTop + 1);
    case DesignArea.trim:
      return Rect.fromLTRB(24, math.min(g.hemTop, 211), 176, 366);
    case DesignArea.sleeves:
      return const Rect.fromLTRB(60, 164, 140, 198);
  }
}

String _fillSvg(DesignArea area, int paint, DressGeometry g, bool front) {
  final r = _areaBounds(area, g);
  var content =
      '<rect x="${_n(r.left)}" y="${_n(r.top)}" width="${_n(r.width)}" '
      'height="${_n(r.height)}" fill="${paintHex(paint)}"/>';
  if (paint >= glitterPaint) {
    // Sparkles on a loose grid (the same every time).
    final spots = <Offset>[];
    final rnd = math.Random(area.index * 31 + 5);
    for (var y = r.top + 3; y < r.bottom; y += 9) {
      for (var x = r.left + 3; x < r.right; x += 9) {
        spots.add(Offset(x + rnd.nextDouble() * 5, y + rnd.nextDouble() * 5));
      }
    }
    content += _sparkles(spots, 1.6);
  }
  return _region(area, content, g, front: front);
}

String _patternSvg(PatternOp op, DressGeometry g, bool front) {
  final markup = patternMarkup(op.pattern, paintColor(op.paint), Slot.dress);
  return _region(op.area, markup, g, front: front);
}

// ---------------------------------------------------------------- stickers

/// The size multipliers of a sticker's sizes 0, 1, 2.
const List<double> stickerScales = [0.85, 1.3, 1.9];

/// A sticker drawn around (0, 0), about 20 units across.
String stickerBody(DressSticker kind) {
  switch (kind) {
    case DressSticker.bow:
      return '<path d="M0 0 L-6 11 L-1.5 9 Z M0 0 L6 11 L1.5 9 Z" fill="#FF6FA8" '
          'stroke="$_line" stroke-width="1.1" stroke-linejoin="round"/>'
          '<path d="M0 0 C-5 -9 -16 -7 -14 0 C-16 7 -5 9 0 0 Z '
          'M0 0 C5 -9 16 -7 14 0 C16 7 5 9 0 0 Z" fill="#FF6FA8" '
          'stroke="$_line" stroke-width="1.1" stroke-linejoin="round"/>'
          '<path d="M-4 -1 Q-9 -4 -11 -1" fill="none" stroke="#FFFFFF" '
          'stroke-width="1.2" opacity="0.7" stroke-linecap="round"/>'
          '<circle r="3.4" fill="#FF3D8B" stroke="$_line" stroke-width="1.1"/>';
    case DressSticker.flower:
      final petals = StringBuffer();
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * 2 * math.pi / 5;
        petals.write(
          '<circle cx="${_n(math.cos(a) * 5.6)}" cy="${_n(math.sin(a) * 5.6)}" '
          'r="4.6" fill="#C9A8FF" stroke="$_line" stroke-width="1"/>',
        );
      }
      return '$petals<circle r="3.6" fill="#FFD84D" stroke="$_line" '
          'stroke-width="1"/>';
    case DressSticker.gem:
      return '<path d="M-8 -3 L-4 -8 L4 -8 L8 -3 L0 9 Z" fill="#6FE0F0" '
          'stroke="$_line" stroke-width="1.1" stroke-linejoin="round"/>'
          '<path d="M-8 -3 L8 -3 M-4 -8 L-2 -3 L0 9 M4 -8 L2 -3 L0 9" '
          'fill="none" stroke="#FFFFFF" stroke-width="0.9" opacity="0.85"/>'
          '<path d="M-5 -6 L-3 -6 L-4.4 -4" fill="#FFFFFF"/>';
    case DressSticker.lace:
      final dots = StringBuffer();
      for (var x = -12.0; x <= 12; x += 6) {
        dots.write(
          '<circle cx="${_n(x)}" cy="2" r="2.1" fill="#FFFFFF" '
          'stroke="#D9B8CF" stroke-width="0.8"/>',
        );
      }
      return '<path d="M-15 -4 L15 -4 L15 3 ${_scallop(15, -15, 3, 5, 5)}Z" '
          'fill="#FFFFFF" stroke="#D9B8CF" stroke-width="1"/>$dots';
    case DressSticker.heart:
      return '<path d="M0 8 C-12 -1 -7 -11 0 -4 C7 -11 12 -1 0 8 Z" '
          'fill="#FF4F6D" stroke="$_line" stroke-width="1.1" '
          'stroke-linejoin="round"/>'
          '<path d="M-5 -3 Q-7 -6 -4 -6" fill="none" stroke="#FFFFFF" '
          'stroke-width="1.3" opacity="0.8" stroke-linecap="round"/>';
  }
}

String _stickerSvg(StickerOp s) =>
    '<g transform="translate(${_n(s.at.dx)} ${_n(s.at.dy)}) '
    'scale(${stickerScales[s.scale]})">${stickerBody(s.kind)}</g>';

/// A sticker for the tray and the editor: a small standalone SVG.
String stickerPictureSvg(DressSticker kind) =>
    '<svg xmlns="http://www.w3.org/2000/svg" width="40" height="40" '
    'viewBox="-20 -20 40 40">${stickerBody(kind)}</svg>';

// ----------------------------------------------------------------- the SVG

const String _defs =
    '<linearGradient id="shade" x1="0" y1="0" x2="1" y2="0">'
    '<stop offset="0" stop-color="$_line" stop-opacity="0.34"/>'
    '<stop offset="0.28" stop-color="$_line" stop-opacity="0.03"/>'
    '<stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0.2"/>'
    '<stop offset="0.72" stop-color="$_line" stop-opacity="0.03"/>'
    '<stop offset="1" stop-color="$_line" stop-opacity="0.34"/></linearGradient>'
    '<linearGradient id="down" x1="0" y1="0" x2="0" y2="1">'
    '<stop offset="0" stop-color="$_line" stop-opacity="0.16"/>'
    '<stop offset="0.35" stop-color="$_line" stop-opacity="0"/>'
    '<stop offset="1" stop-color="$_line" stop-opacity="0.2"/></linearGradient>'
    '<radialGradient id="puff" cx="0.4" cy="0.35" r="0.7">'
    '<stop offset="0" stop-color="#FFFFFF" stop-opacity="0.38"/>'
    '<stop offset="0.5" stop-color="#FFFFFF" stop-opacity="0"/>'
    '<stop offset="1" stop-color="$_line" stop-opacity="0.34"/></radialGradient>';

String _clipPath(String id, String content) =>
    '<clipPath id="$id">$content</clipPath>';

String _sleevePaths(DressGeometry g) {
  final (rx, ry) = g.sleeve;
  return '<ellipse cx="${kSleeveLeft.dx}" cy="${kSleeveLeft.dy}" rx="$rx" ry="$ry"/>'
      '<ellipse cx="${kSleeveRight.dx}" cy="${kSleeveRight.dy}" rx="$rx" ry="$ry"/>';
}

/// Fold lines, a few streaks of light and (for the ruffle dress) the tier
/// lines. Drawn over the paint, so the paint seems to follow them.
String _folds(DressGeometry g) {
  final fold = StringBuffer(), light = StringBuffer();
  final y0 = 228.0, y1 = g.hemY - 10, ym = (y0 + y1) / 2;
  for (final k in const [-0.8, -0.3, 0.3, 0.8]) {
    double x(double y, [double dk = 0]) => 100 + (k + dk) * g.halfWidthAt(y);
    final bend = k * 6;
    fold.write(
      'M${_n(x(y0))} ${_n(y0)} Q${_n(x(ym) + bend)} ${_n(ym)} '
      '${_n(x(y1))} ${_n(y1)} ',
    );
    light.write(
      'M${_n(x(y0, 0.1))} ${_n(y0 + 6)} Q${_n(x(ym, 0.1) + bend)} ${_n(ym)} '
      '${_n(x(y1, 0.1))} ${_n(y1 - 6)} ',
    );
  }
  final b = StringBuffer(
    '<path d="$fold" fill="none" stroke="$_line" stroke-width="1.5" '
    'opacity="0.26" stroke-linecap="round"/>'
    '<path d="$light" fill="none" stroke="#FFFFFF" stroke-width="3" '
    'opacity="0.3" stroke-linecap="round"/>',
  );
  for (final y in g.seams) {
    final w = g.halfWidthAt(y) + 4;
    final seam = StringBuffer('M${_n(100 - w)} ${_n(y)} ');
    seam.write(_scallop(100 - w, 100 + w, y, 6, 5));
    b.write(
      '<path d="$seam" fill="none" stroke="$_line" stroke-width="5" '
      'opacity="0.1" transform="translate(0 3)"/>'
      '<path d="$seam" fill="none" stroke="$_line" stroke-width="1.6" '
      'opacity="0.5" stroke-linecap="round"/>',
    );
  }
  return b.toString();
}

/// The SVG of [design]'s main layer ('') or its sleeves ('_front').
String designSvg(DressDesign design, String suffix) {
  final front = suffix == '_front';
  final g = geometryFor(design.shape);
  final skirtD = g.skirt, bodiceD = g.bodice;
  final b = StringBuffer(
    '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="400" '
    'viewBox="0 0 200 400"><defs>$_defs',
  );
  if (front) {
    b.write(_clipPath('sleeves', _sleevePaths(g)));
    b.write(_clipPath('fabric', _sleevePaths(g)));
  } else {
    b.write(_clipPath('bodice', '<path d="$bodiceD"/>'));
    b.write(_clipPath('skirt', '<path d="$skirtD"/>'));
    b.write(
      _clipPath(
        'fabric',
        '<path d="$bodiceD"/><path d="$skirtD"/>'
            '<rect x="${kBelt.left}" y="${kBelt.top}" width="${kBelt.width}" '
            'height="${kBelt.height}"/>',
      ),
    );
    b.write(
      _clipPath('above', '<rect x="0" y="0" width="200" height="211.6"/>'),
    );
    b.write(
      _clipPath(
        'mid',
        '<rect x="0" y="219.4" width="200" height="${_n(g.hemTop - 219.4 + 0.6)}"/>',
      ),
    );
    b.write(
      _clipPath(
        'hem',
        '<rect x="0" y="${_n(g.hemTop)}" width="200" height="${_n(400 - g.hemTop)}"/>',
      ),
    );
    b.write(
      _clipPath(
        'belt',
        '<rect x="${kBelt.left}" y="${kBelt.top}" width="${kBelt.width}" '
            'height="${kBelt.height}" rx="4"/>',
      ),
    );
  }
  b.write('</defs>');

  String blank(DesignArea a) => _hex(blankColors[a]!);
  // The blank dress.
  if (front) {
    b.write(
      '<g clip-path="url(#sleeves)"><rect x="50" y="160" width="100" '
      'height="50" fill="${blank(DesignArea.sleeves)}"/></g>',
    );
  } else {
    b.write(
      '<path d="$skirtD" fill="${blank(DesignArea.skirt)}"/>'
      '<path d="$bodiceD" fill="${blank(DesignArea.bodice)}"/>'
      '<g clip-path="url(#skirt)"><rect x="0" y="${_n(g.hemTop)}" width="200" '
      'height="${_n(400 - g.hemTop)}" fill="${blank(DesignArea.trim)}"/></g>'
      '<rect x="${kBelt.left}" y="${kBelt.top}" width="${kBelt.width}" '
      'height="${kBelt.height}" rx="4" fill="${blank(DesignArea.trim)}"/>',
    );
  }

  // What she did, in order.
  for (final op in design.ops) {
    switch (op) {
      case FillOp():
        b.write(_fillSvg(op.area, op.paint, g, front));
      case PatternOp():
        b.write(_patternSvg(op, g, front));
      case StrokeOp():
        b.write('<g clip-path="url(#fabric)">${_strokeSvg(op)}</g>');
      case StickerOp():
        b.write('<g clip-path="url(#fabric)">${_stickerSvg(op)}</g>');
    }
  }

  // Shading, folds and the outline, over everything.
  if (front) {
    final (rx, ry) = g.sleeve;
    for (final c in [kSleeveLeft, kSleeveRight]) {
      b.write(
        '<ellipse cx="${c.dx}" cy="${c.dy}" rx="$rx" ry="$ry" fill="url(#puff)"/>'
        '<ellipse cx="${c.dx}" cy="${c.dy}" rx="$rx" ry="$ry" fill="none" '
        'stroke="$_line" stroke-width="1.8"/>',
      );
    }
  } else {
    b.write(
      '<path d="$skirtD" fill="url(#shade)"/>'
      '<path d="$skirtD" fill="url(#down)"/>'
      '<path d="$bodiceD" fill="url(#shade)"/>'
      '<path d="$bodiceD" fill="url(#down)"/>'
      '<g clip-path="url(#skirt)">${_folds(g)}'
      '<path d="M0 ${_n(g.hemTop)} L200 ${_n(g.hemTop)}" stroke="$_line" '
      'stroke-width="1.2" opacity="0.4"/></g>'
      '<path d="$skirtD" fill="none" stroke="$_line" stroke-width="1.8" '
      'stroke-linejoin="round"/>'
      '<path d="$bodiceD" fill="none" stroke="$_line" stroke-width="1.8" '
      'stroke-linejoin="round"/>'
      '<rect x="${kBelt.left}" y="${kBelt.top}" width="${kBelt.width}" '
      'height="${kBelt.height}" rx="4" fill="none" stroke="$_line" '
      'stroke-width="1.8"/>',
    );
  }
  b.write('</svg>');
  return b.toString();
}

// ------------------------------------------------------------- the editor

/// Draws [design] (dress and sleeves, with the 2.5D shading) so that
/// [frame] of doll space fills [pixels]. Not cached: the editor draws a lot
/// of different dresses.
Future<ui.Image> rasterizeDesign(
  DressDesign design,
  Rect frame,
  Size pixels, {
  bool depth = true,
}) async {
  final infos = await Future.wait([
    vg.loadPicture(SvgStringLoader(designSvg(design, '')), null),
    vg.loadPicture(SvgStringLoader(designSvg(design, '_front')), null),
  ]);
  try {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final fit = FitTransform(frame, pixels);
    canvas.translate(fit.dx, fit.dy);
    canvas.scale(fit.scale);
    for (final info in infos) {
      void draw() => canvas.drawPicture(info.picture);
      depth ? paintRounded(canvas, draw, bounds: frame.inflate(8)) : draw();
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      math.max(1, pixels.width.round()),
      math.max(1, pixels.height.round()),
    );
    picture.dispose();
    return image;
  } finally {
    for (final info in infos) {
      info.picture.dispose();
    }
  }
}

final Map<DressSticker, Future<ui.Picture>> _stickerPictures = {};

/// A sticker's picture (centered on 0, 0, 40 x 40 units), cached.
Future<ui.Picture> stickerPicture(DressSticker kind) =>
    _stickerPictures.putIfAbsent(kind, () async {
      final info = await vg.loadPicture(
        SvgStringLoader(stickerPictureSvg(kind)),
        null,
      );
      return info.picture;
    });

/// What she starts from in the shape cards: a pretty sample dress.
DressDesign sampleDesign(DesignShape shape) => DressDesign(
  id: 'sample_${shape.name}',
  shape: shape,
  ops: const [
    FillOp(DesignArea.bodice, 7),
    FillOp(DesignArea.skirt, 0),
    FillOp(DesignArea.sleeves, 7),
    FillOp(DesignArea.trim, 11),
  ],
);
