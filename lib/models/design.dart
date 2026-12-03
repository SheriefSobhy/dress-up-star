import 'dart:convert';
import 'dart:ui';

import 'game_item.dart';

/// "Design your own dress": the shapes she can start from.
enum DesignShape {
  princess(ItemShape.dressDesignPrincess),
  aline(ItemShape.dressDesignAline),
  ruffle(ItemShape.dressDesignRuffle),
  mermaid(ItemShape.dressDesignMermaid),
  party(ItemShape.dressDesignParty),
  gown(ItemShape.dressDesignGown);

  const DesignShape(this.itemShape);

  /// The shape the doll "wears" (it drives swinging, shoes and so on).
  final ItemShape itemShape;
}

/// The parts of a dress the bucket and the patterns can color.
enum DesignArea { bodice, skirt, sleeves, trim }

/// The 12 paint colors; index [glitterPaint] is glitter.
const List<Color> designColors = [
  Color(0xFFFF4F8B), // pink
  Color(0xFFFF7A45), // orange
  Color(0xFFFFD84D), // yellow
  Color(0xFF5CCB6A), // green
  Color(0xFF39C6C6), // teal
  Color(0xFF4A9BFF), // blue
  Color(0xFF9B6BF0), // purple
  Color(0xFFFF9BD0), // light pink
  Color(0xFFE63946), // red
  Color(0xFF7A4A2B), // brown
  Color(0xFF2B2B3A), // black
  Color(0xFFFFFFFF), // white
];

/// The paint number of glitter.
const int glitterPaint = 12;

/// How many designs she can keep.
const int maxDesigns = 12;

/// The most things (strokes, fills, stickers) one design can hold, so the
/// dress stays quick to draw on the doll.
const int maxDesignOps = 260;

/// What a new dress looks like before it is painted.
const Map<DesignArea, Color> blankColors = {
  DesignArea.bodice: Color(0xFFFFFFFF),
  DesignArea.skirt: Color(0xFFFFFFFF),
  DesignArea.sleeves: Color(0xFFFFFFFF),
  DesignArea.trim: Color(0xFFFFE3F0),
};

/// The stickers she can put on the dress.
enum DressSticker { bow, flower, gem, lace, heart }

/// One thing done to the dress, in the order it was done.
sealed class DesignOp {
  const DesignOp();

  Map<String, dynamic> toJson();

  static DesignOp? fromJson(Object? data) {
    if (data is! Map) return null;
    int paint(Object? v) => v is int ? v.clamp(0, glitterPaint) : 0;
    try {
      switch (data['t']) {
        case 'f':
          final area = DesignArea.values.asNameMap()[data['a']];
          if (area == null) return null;
          return FillOp(area, paint(data['c']));
        case 's':
          final raw = data['p'];
          if (raw is! List || raw.length < 2) return null;
          final nums = [for (final n in raw) (n as num).toDouble()];
          final points = <Offset>[
            for (var i = 0; i + 1 < nums.length; i += 2)
              Offset(nums[i], nums[i + 1]),
          ];
          final size = data['z'] is int ? (data['z'] as int).clamp(0, 2) : 1;
          return StrokeOp(paint(data['c']), size, points);
        case 'p':
          final area = DesignArea.values.asNameMap()[data['a']];
          final pattern = ItemPattern.values.asNameMap()[data['n']];
          if (area == null || pattern == null) return null;
          return PatternOp(area, pattern, paint(data['c']));
        case 'k':
          final kind = DressSticker.values.asNameMap()[data['k']];
          if (kind == null) return null;
          final scale = data['z'] is int ? (data['z'] as int).clamp(0, 2) : 1;
          return StickerOp(
            kind,
            Offset(
              (data['x'] as num).toDouble(),
              (data['y'] as num).toDouble(),
            ),
            scale,
          );
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}

/// The bucket: one area of the dress in one paint.
class FillOp extends DesignOp {
  const FillOp(this.area, this.paint);
  final DesignArea area;
  final int paint;

  @override
  Map<String, dynamic> toJson() => {'t': 'f', 'a': area.name, 'c': paint};
}

/// A brush stroke (points in doll space). [size] is 0, 1 or 2.
class StrokeOp extends DesignOp {
  const StrokeOp(this.paint, this.size, this.points);
  final int paint;
  final int size;
  final List<Offset> points;

  @override
  Map<String, dynamic> toJson() => {
    't': 's',
    'c': paint,
    'z': size,
    'p': [
      for (final p in points) ...[_r(p.dx), _r(p.dy)],
    ],
  };
}

/// A pattern printed on one area.
class PatternOp extends DesignOp {
  const PatternOp(this.area, this.pattern, this.paint);
  final DesignArea area;
  final ItemPattern pattern;
  final int paint;

  @override
  Map<String, dynamic> toJson() => {
    't': 'p',
    'a': area.name,
    'n': pattern.name,
    'c': paint,
  };
}

/// A sticker sewn on the dress. [scale] is 0, 1 or 2.
class StickerOp extends DesignOp {
  const StickerOp(this.kind, this.at, this.scale);
  final DressSticker kind;
  final Offset at;
  final int scale;

  StickerOp copyWith({Offset? at, int? scale}) =>
      StickerOp(kind, at ?? this.at, scale ?? this.scale);

  @override
  Map<String, dynamic> toJson() => {
    't': 'k',
    'k': kind.name,
    'x': _r(at.dx),
    'y': _r(at.dy),
    'z': scale,
  };
}

double _r(double v) => (v * 10).round() / 10;

/// A dress she designed. Never changes: every edit makes a new design with
/// the same [id].
class DressDesign {
  const DressDesign({
    required this.id,
    required this.shape,
    this.ops = const [],
  });

  /// Names this dress in her "My Designs" row.
  final String id;
  final DesignShape shape;
  final List<DesignOp> ops;

  DressDesign copyWith({DesignShape? shape, List<DesignOp>? ops}) =>
      DressDesign(id: id, shape: shape ?? this.shape, ops: ops ?? this.ops);

  /// The shape the doll wears.
  ItemShape get itemShape => shape.itemShape;

  Map<String, dynamic> toJson() => {
    'id': id,
    'shape': shape.name,
    if (ops.isNotEmpty) 'ops': [for (final op in ops) op.toJson()],
  };

  /// Reads a saved design (null when it is broken).
  static DressDesign? fromJson(Object? data) {
    if (data is! Map) return null;
    final shape = DesignShape.values.asNameMap()['${data['shape']}'];
    final id = data['id'];
    if (shape == null || id is! String) return null;
    final ops = <DesignOp>[];
    final raw = data['ops'];
    if (raw is List) {
      for (final entry in raw) {
        final op = DesignOp.fromJson(entry);
        if (op != null && ops.length < maxDesignOps) ops.add(op);
      }
    }
    return DressDesign(id: id, shape: shape, ops: ops);
  }

  /// Changes whenever what the dress looks like changes (picture caches).
  String get key => '$id:${jsonEncode(toJson()).hashCode}';

  @override
  bool operator ==(Object other) => other is DressDesign && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
