import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../art/doll_art.dart';
import '../art/motion.dart';
import '../l10n/app_strings.dart';
import '../models/game_item.dart';
import '../models/outfit.dart';
import '../painting/confetti_painter.dart';
import '../painting/shapes.dart';
import '../painting/sparkle_painter.dart';
import '../services/designs_storage.dart';
import '../services/game_audio.dart';
import '../services/game_settings.dart';
import '../widgets/art_image.dart';
import '../widgets/big_round_button.dart';
import '../widgets/tutorial_overlay.dart';

/// "Design your own dress": pictures, with one short word under each button.
///
/// Step 1 picks a dress shape, step 2 paints it with a finger, step 3 adds
/// patterns and stickers. The green check saves the design and pops it back
/// to the caller. Until a first dress is saved, a pointing hand shows what to
/// tap next.
class DesignScreen extends StatefulWidget {
  const DesignScreen({
    super.key,
    required this.audio,
    required this.storage,
    this.initial,
  });

  final GameAudio audio;
  final DesignsStorage storage;

  /// The design to edit (null: a new one).
  final DressDesign? initial;

  @override
  State<DesignScreen> createState() => _DesignScreenState();
}

enum _Step { shape, paint, decorate }

enum _Tool { brush, bucket, eraser }

enum _Deco { pattern, sticker }

const Color _ink = Color(0xFF7A3A6A);
const List<ItemPattern> _patterns = [
  ItemPattern.dots,
  ItemPattern.stars,
  ItemPattern.hearts,
  ItemPattern.stripes,
];

class _Pending {
  _Pending(this.stroke, this.version);
  final StrokeOp stroke;
  final int version;
}

class _DesignScreenState extends State<DesignScreen>
    with SingleTickerProviderStateMixin {
  late DressDesign _design;
  _Step _step = _Step.shape;
  _Tool _tool = _Tool.brush;
  int _brush = 1;
  int _paint = 0;
  DesignArea _area = DesignArea.skirt;
  _Deco _deco = _Deco.pattern;

  /// What can be undone: the lists of things before each change.
  final List<List<DesignOp>> _history = [];

  /// The sticker she is moving: it floats above the dress until she lets go
  /// of it (taps elsewhere), and is part of the design after that.
  StickerOp? _float;

  /// Where a picked-up sticker was in the list (-1: a new sticker) and what
  /// the list was before she picked it up.
  int _floatIndex = -1;
  List<DesignOp> _floatBefore = const [];

  /// The stroke being drawn, and strokes the picture does not show yet.
  List<Offset>? _live;
  final List<_Pending> _pending = [];

  /// Goes up with every change to the design.
  int _version = 0;
  ui.Image? _image;
  Size _pixels = Size.zero;
  bool _rendering = false;
  bool _again = false;
  final ValueNotifier<int> _tick = ValueNotifier(0);

  int? _pointer;
  bool _erased = false;
  bool _saving = false;
  Size _canvas = Size.zero;

  late final AnimationController _done;

  /// The pointing hand is shown (a new dress, and none was ever saved).
  bool _guide = false;

  /// Where the hand can point.
  final GlobalKey _guideShape = GlobalKey();
  final GlobalKey _guideCanvas = GlobalKey();
  final GlobalKey _guidePaintTab = GlobalKey();
  final GlobalKey _guideDecorateTab = GlobalKey();
  final GlobalKey _guidePattern = GlobalKey();
  final GlobalKey _guideSticker = GlobalKey();
  final GlobalKey _guideDone = GlobalKey();

  GameAudio get _audio => widget.audio;
  List<DesignOp> get _ops => _design.ops;
  bool get _lite => GameMotion.lite.value;

  @override
  void initState() {
    super.initState();
    _done = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    final initial = widget.initial;
    _design =
        initial ?? DressDesign(id: newDesignId(), shape: DesignShape.princess);
    // Editing starts at the paint step; a new dress at the shapes.
    if (initial != null) _step = _Step.paint;
    _DressPainter.warmUp(_tick);
    if (initial == null) _startGuide();
  }

  Future<void> _startGuide() async {
    if (await GameSettings.designGuideSeen() || !mounted) return;
    setState(() => _guide = true);
  }

  // ---------------------------------------------------------------- guide

  /// What the hand points at, worked out from what she has done so far: a
  /// shape, then paint, then decorate, then the green check.
  GlobalKey _guideTarget() {
    if (_step == _Step.shape) return _guideShape;
    if (_float != null || _ops.any((o) => o is PatternOp || o is StickerOp)) {
      return _guideDone;
    }
    final painted = _ops.any((o) => o is StrokeOp || o is FillOp);
    if (_step == _Step.paint) {
      return painted ? _guideDecorateTab : _guideCanvas;
    }
    if (!painted) return _guidePaintTab;
    return _deco == _Deco.pattern ? _guidePattern : _guideSticker;
  }

  Rect? _guideRect(GlobalKey target) {
    // Runs while painting: a part being removed this frame is skipped.
    final box = target.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (target != _guideCanvas) return rect;
    // A finger stroke across the skirt.
    return Rect.fromCenter(
      center: Offset(rect.center.dx, rect.top + rect.height * 0.68),
      width: rect.width * 0.7,
      height: 40,
    );
  }

  /// The hand, out of the way while she is drawing.
  Widget _guideHand() {
    return ValueListenableBuilder<int>(
      valueListenable: _tick,
      builder: (context, _, _) {
        if (_pointer != null) return const SizedBox.shrink();
        final target = _guideTarget();
        return PointingHand(
          key: const Key('design_guide'),
          swipe: target == _guideCanvas,
          targetOf: () => _guideRect(target),
        );
      },
    );
  }

  @override
  void dispose() {
    _done.dispose();
    _image?.dispose();
    _tick.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ rendering

  void _changed() {
    _version++;
    _render();
  }

  Future<void> _render() async {
    if (_pixels.isEmpty) return;
    if (_rendering) {
      _again = true;
      return;
    }
    _rendering = true;
    do {
      _again = false;
      final version = _version;
      try {
        final image = await rasterizeDesign(_design, kDressFrame, _pixels);
        if (!mounted) {
          image.dispose();
          break;
        }
        final old = _image;
        _image = image;
        _pending.removeWhere((p) => p.version <= version);
        _tick.value++;
        if (old != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        }
      } catch (e) {
        debugPrint('Could not draw the dress: $e');
      }
    } while (_again && mounted);
    _rendering = false;
  }

  void _sized(Size logical, double ratio) {
    final pixels = logical * ratio;
    if ((pixels.width - _pixels.width).abs() < 1 &&
        (pixels.height - _pixels.height).abs() < 1) {
      return;
    }
    _pixels = pixels;
    WidgetsBinding.instance.addPostFrameCallback((_) => _render());
  }

  // -------------------------------------------------------------- changes

  void _push([List<DesignOp>? before]) {
    _history.add(List.of(before ?? _ops));
    if (_history.length > 60) _history.removeAt(0);
  }

  bool get _full => _ops.length >= maxDesignOps;

  /// Adds [op] as one undo step. False when the dress is full.
  bool _add(DesignOp op) {
    if (_full) {
      _audio.play(Sfx.notYet);
      return false;
    }
    _push();
    _setOps([..._ops, op]);
    return true;
  }

  void _setOps(List<DesignOp> ops) {
    setState(() => _design = _design.copyWith(ops: ops));
    _changed();
  }

  void _undo() {
    _audio.play(Sfx.itemOff);
    if (_float != null) {
      // Drop a new sticker, or put a picked-up one back as it was.
      final before = _floatIndex >= 0 ? _floatBefore : null;
      setState(() {
        _float = null;
        _floatIndex = -1;
      });
      if (before != null) _setOps(before);
      _tick.value++;
      return;
    }
    if (_history.isEmpty) return;
    _pending.clear();
    _setOps(_history.removeLast());
  }

  /// Sews the floating sticker onto the dress.
  void _commitFloat() {
    final s = _float;
    if (s == null) return;
    final index = _floatIndex;
    setState(() {
      _float = null;
      _floatIndex = -1;
    });
    if (index >= 0) {
      final original = _floatBefore[index] as StickerOp;
      final moved = original.at != s.at || original.scale != s.scale;
      if (moved) _push(_floatBefore);
      _setOps([..._ops]..insert(math.min(index, _ops.length), s));
    } else {
      _add(s);
    }
    _tick.value++;
  }

  void _goTo(_Step step) {
    if (step == _step) return;
    _commitFloat();
    _audio.play(Sfx.tap);
    setState(() {
      _step = step;
      _live = null;
    });
  }

  // ------------------------------------------------------------- pointers

  FitTransform get _fit => FitTransform(kDressFrame, _canvas);

  void _down(PointerDownEvent e) {
    if (_pointer != null || _saving || _canvas.isEmpty) return;
    _pointer = e.pointer;
    final p = _fit.invert(e.localPosition);
    if (_step == _Step.paint) {
      switch (_tool) {
        case _Tool.brush:
          if (_full) {
            _audio.play(Sfx.notYet);
            return;
          }
          _audio.play(Sfx.brush);
          _live = [p];
        case _Tool.bucket:
          final area = areaAt(_design.shape, p);
          if (area == null) {
            _audio.play(Sfx.notYet);
          } else if (_add(FillOp(area, _paint))) {
            _audio.play(Sfx.sparkle);
          }
        case _Tool.eraser:
          _push();
          _erased = false;
          _erase(p);
      }
    } else if (_step == _Step.decorate) {
      if (_deco == _Deco.pattern) {
        final area = areaAt(_design.shape, p);
        if (area != null) {
          _audio.play(Sfx.tap);
          setState(() => _area = area);
        }
      } else {
        _pickSticker(p);
      }
    }
    _tick.value++;
  }

  void _move(PointerEvent e) {
    if (e.pointer != _pointer) return;
    final p = _fit.invert(e.localPosition);
    final live = _live;
    if (live != null) {
      if ((p - live.last).distance >= 1.8 && live.length < 150) {
        live.add(p);
        _tick.value++;
      }
    } else if (_step == _Step.paint && _tool == _Tool.eraser) {
      _erase(p);
    } else if (_float != null) {
      _float = _float!.copyWith(at: _clampToDress(p));
      _tick.value++;
    }
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    final live = _live;
    _live = null;
    if (live != null) {
      final stroke = StrokeOp(_paint, _brush, List.of(live));
      if (_add(stroke)) _pending.add(_Pending(stroke, _version));
    } else if (_step == _Step.paint && _tool == _Tool.eraser) {
      // Nothing was erased: that was no undo step.
      if (!_erased && _history.isNotEmpty) _history.removeLast();
    }
    _tick.value++;
  }

  Offset _clampToDress(Offset p) {
    final box = dressBodyPath(
      _design.shape,
    ).getBounds().expandToInclude(dressSleevesPath(_design.shape).getBounds());
    return Offset(
      p.dx.clamp(box.left, box.right),
      p.dy.clamp(box.top, box.bottom),
    );
  }

  // --------------------------------------------------------------- eraser

  double _distToStroke(StrokeOp s, Offset p) {
    var best = double.infinity;
    for (var i = 0; i < s.points.length; i++) {
      final a = s.points[i];
      final b = i + 1 < s.points.length ? s.points[i + 1] : a;
      final ab = b - a;
      final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
      final t = len2 == 0
          ? 0.0
          : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / len2).clamp(0.0, 1.0);
      best = math.min(best, (p - (a + ab * t)).distance);
    }
    return best - brushWidths[s.size] / 2;
  }

  void _erase(Offset p) {
    final keep = <DesignOp>[];
    var removed = false;
    for (final op in _ops) {
      final hit = switch (op) {
        StrokeOp() => _distToStroke(op, p) < 6,
        StickerOp() => _stickerHit(op, p),
        _ => false,
      };
      if (hit) {
        removed = true;
      } else {
        keep.add(op);
      }
    }
    if (!removed) return;
    if (!_erased) _audio.play(Sfx.snip);
    _erased = true;
    _pending.clear();
    _setOps(keep);
  }

  // ------------------------------------------------------------- stickers

  bool _stickerHit(StickerOp s, Offset p) {
    final r =
        (s.kind == DressSticker.lace ? 17.0 : 12.0) * stickerScales[s.scale];
    return (p - s.at).distance <= r;
  }

  void _pickSticker(Offset p) {
    final floating = _float;
    if (floating != null && _stickerHit(floating, p)) return;
    // The topmost sticker under her finger.
    _commitFloat();
    final at = _ops.lastIndexWhere((o) => o is StickerOp && _stickerHit(o, p));
    if (at < 0) return;
    _audio.play(Sfx.tap);
    setState(() {
      _float = _ops[at] as StickerOp;
      _floatIndex = at;
      _floatBefore = List.of(_ops);
    });
    _setOps([..._ops]..removeAt(at));
  }

  void _newSticker(DressSticker kind) {
    _commitFloat();
    if (_full) {
      _audio.play(Sfx.notYet);
      return;
    }
    _audio.play(Sfx.itemOn);
    final box = dressBodyPath(_design.shape).getBounds();
    setState(() {
      _float = StickerOp(kind, Offset(100, box.top + box.height * 0.38), 1);
      _floatIndex = -1;
    });
    _tick.value++;
  }

  void _resize(int delta) {
    final s = _float;
    if (s == null) return;
    _audio.play(Sfx.tap);
    setState(() => _float = s.copyWith(scale: (s.scale + delta).clamp(0, 2)));
    _tick.value++;
  }

  void _removeSticker() {
    if (_float == null) return;
    _audio.play(Sfx.snip);
    // Taking a sticker off the dress is an undo step; a new one that was
    // never sewn on just goes away.
    if (_floatIndex >= 0) _push(_floatBefore);
    setState(() {
      _float = null;
      _floatIndex = -1;
    });
    _tick.value++;
  }

  // ------------------------------------------------------------- patterns

  void _applyPattern(ItemPattern pattern) {
    if (_add(PatternOp(_area, pattern, _paint))) _audio.play(Sfx.sparkle);
  }

  // ----------------------------------------------------------------- save

  Future<void> _save() async {
    if (_saving) return;
    _commitFloat();
    setState(() => _saving = true);
    final saved = await widget.storage.save(_design);
    if (!mounted) return;
    if (saved == null) {
      _audio.play(Sfx.notYet);
      setState(() => _saving = false);
      return;
    }
    _audio.play(Sfx.cheer);
    unawaited(GameSettings.markDesignGuideSeen());
    _done.duration = Duration(milliseconds: _lite ? 600 : 1500);
    await _done.forward(from: 0);
    if (mounted) Navigator.of(context).pop(_design);
  }

  // ----------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final small = MediaQuery.sizeOf(context).width < 380;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE8F4), Color(0xFFEFE3FF)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _topBar(strings, small),
                Expanded(child: _body(small)),
                _tabBar(strings, small),
              ],
            ),
          ),
          if (_guide && !_saving) _guideHand(),
          if (_saving) _celebration(),
        ],
      ),
    );
  }

  Widget _topBar(AppStrings strings, bool small) {
    final size = small ? 48.0 : 54.0;
    final editing = _step != _Step.shape;
    Widget button({
      required Key key,
      required IconData icon,
      required Color color,
      required String word,
      required double size,
      required VoidCallback onTap,
      Key? guide,
    }) => _Labeled(
      width: 72,
      word: word,
      onTap: onTap,
      child: KeyedSubtree(
        key: guide,
        child: BigRoundButton(
          key: key,
          icon: icon,
          color: color,
          semanticLabel: word,
          size: size,
          onTap: onTap,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          button(
            key: const Key('design_close'),
            icon: Icons.close_rounded,
            color: const Color(0xFFB79CFF),
            word: strings.designClose,
            size: size,
            onTap: () {
              _audio.play(Sfx.tap);
              Navigator.of(context).pop();
            },
          ),
          const Spacer(),
          if (editing) ...[
            button(
              key: const Key('design_undo'),
              icon: Icons.undo_rounded,
              color: const Color(0xFFFFB347),
              word: strings.designUndo,
              size: size,
              onTap: _undo,
            ),
            button(
              key: const Key('design_save'),
              icon: Icons.check_rounded,
              color: const Color(0xFF3FBF55),
              word: strings.designDone,
              size: size + 6,
              onTap: _save,
              guide: _guideDone,
            ),
          ],
        ],
      ),
    );
  }

  Widget _tabBar(AppStrings strings, bool small) {
    final size = small ? 50.0 : 56.0;
    Widget tab(
      Key key,
      _Step step,
      IconData icon,
      Color color,
      String word, [
      Key? guide,
    ]) {
      final selected = _step == step;
      return Expanded(
        child: _Labeled(
          word: word,
          onTap: () => _goTo(step),
          child: KeyedSubtree(
            key: guide,
            child: AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: Opacity(
                opacity: selected ? 1 : 0.75,
                child: _GlossyButton(
                  key: key,
                  size: size,
                  color: color,
                  selected: selected,
                  semanticLabel: word,
                  onTap: () => _goTo(step),
                  child: Icon(icon, color: Colors.white, size: size * 0.52),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Row(
        children: [
          tab(
            const Key('step_shape'),
            _Step.shape,
            Icons.checkroom_rounded,
            const Color(0xFF7CB8FF),
            strings.designShape,
          ),
          tab(
            const Key('step_paint'),
            _Step.paint,
            Icons.brush_rounded,
            const Color(0xFFFF6FA5),
            strings.paint,
            _guidePaintTab,
          ),
          tab(
            const Key('step_decorate'),
            _Step.decorate,
            Icons.auto_awesome_rounded,
            const Color(0xFFB079F2),
            strings.decorate,
            _guideDecorateTab,
          ),
        ],
      ),
    );
  }

  Widget _body(bool small) {
    if (_step == _Step.shape) return _shapes();
    return Column(
      children: [
        Expanded(child: _canvasCard()),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
          child: _step == _Step.paint
              ? _paintPanel(small)
              : _decoratePanel(small),
        ),
      ],
    );
  }

  // --------------------------------------------------------------- step 1

  Widget _shapes() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: LayoutBuilder(
        builder: (context, c) {
          const gap = 12.0;
          final cardW = (c.maxWidth - gap) / 2;
          final cardH = math.min((c.maxHeight - gap * 2) / 3, cardW * 1.25);
          return Center(
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              alignment: WrapAlignment.center,
              children: [
                for (final shape in DesignShape.values)
                  KeyedSubtree(
                    key: shape == DesignShape.values.first ? _guideShape : null,
                    child: _shapeCard(shape, cardW, cardH),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _shapeCard(DesignShape shape, double w, double h) {
    final selected = _design.shape == shape && widget.initial != null;
    return Pressable(
      key: Key('shape_${shape.name}'),
      onTap: () {
        _audio.play(Sfx.itemOn);
        setState(() {
          _design = _design.copyWith(shape: shape);
          _step = _Step.paint;
        });
        _changed();
      },
      builder: (pressed) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFFFE3F2)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: selected ? const Color(0xFFFF6FA5) : Colors.white,
            width: selected ? 4 : 3,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x337A4A8A),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: DesignThumbnail(design: sampleDesign(shape)),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ the dress

  Widget _canvasCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2E7A4A8A),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: LayoutBuilder(
            builder: (context, c) {
              final aspect = kDressFrame.width / kDressFrame.height;
              final w = math.min(c.maxWidth, c.maxHeight * aspect);
              final size = Size(w, w / aspect);
              _canvas = size;
              _sized(
                size,
                artPixelRatio(MediaQuery.devicePixelRatioOf(context)),
              );
              return Center(
                child: SizedBox.fromSize(
                  key: _guideCanvas,
                  size: size,
                  child: Listener(
                    key: const Key('dress_canvas'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: _up,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: size,
                        painter: _DressPainter(this),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- panels

  Widget _paintPanel(bool small) {
    final size = small ? 46.0 : 52.0;
    final strings = AppStrings.of(context);
    Widget tool({
      required Key key,
      required Color color,
      required String word,
      required bool selected,
      required VoidCallback onTap,
      required Widget child,
    }) => Expanded(
      child: _Labeled(
        word: word,
        onTap: onTap,
        child: _GlossyButton(
          key: key,
          size: size,
          color: color,
          selected: selected,
          semanticLabel: word,
          onTap: onTap,
          child: child,
        ),
      ),
    );
    Widget brush(int i, String word) => tool(
      key: Key('brush_$i'),
      color: const Color(0xFFFFB6DA),
      word: word,
      selected: _tool == _Tool.brush && _brush == i,
      onTap: () {
        _audio.play(Sfx.tap);
        setState(() {
          _tool = _Tool.brush;
          _brush = i;
        });
      },
      child: Container(
        width: 8.0 + i * 7,
        height: 8.0 + i * 7,
        decoration: BoxDecoration(
          color: paintColor(_paint),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1.5),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            brush(0, strings.brushSmall),
            brush(1, strings.brushMiddle),
            brush(2, strings.brushBig),
            tool(
              key: const Key('tool_bucket'),
              color: const Color(0xFF7CB8FF),
              word: strings.toolFill,
              selected: _tool == _Tool.bucket,
              onTap: () {
                _audio.play(Sfx.tap);
                setState(() => _tool = _Tool.bucket);
              },
              child: Icon(
                Icons.format_color_fill_rounded,
                color: Colors.white,
                size: size * 0.55,
              ),
            ),
            tool(
              key: const Key('tool_eraser'),
              color: const Color(0xFFB79CFF),
              word: strings.toolEraser,
              selected: _tool == _Tool.eraser,
              onTap: () {
                _audio.play(Sfx.tap);
                setState(() => _tool = _Tool.eraser);
              },
              child: const _EraserIcon(),
            ),
          ],
        ),
        const SizedBox(height: 6),
        _palette(small),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _decoratePanel(bool small) {
    // The size that once fitted seven buttons in a row.
    final size = math.min(48.0, (MediaQuery.sizeOf(context).width - 48) / 7);
    final strings = AppStrings.of(context);
    Widget button({
      required Key key,
      required Color color,
      required String word,
      required VoidCallback onTap,
      required Widget child,
      double? side,
      bool selected = false,
      Key? guide,
    }) => Expanded(
      child: _Labeled(
        word: word,
        onTap: onTap,
        child: KeyedSubtree(
          key: guide,
          child: _GlossyButton(
            key: key,
            size: side ?? size,
            color: color,
            selected: selected,
            semanticLabel: word,
            onTap: onTap,
            child: child,
          ),
        ),
      ),
    );
    final modes = [
      button(
        key: const Key('deco_pattern'),
        color: const Color(0xFF5CCB6A),
        word: strings.decoPattern,
        selected: _deco == _Deco.pattern,
        onTap: () {
          _commitFloat();
          _audio.play(Sfx.tap);
          setState(() => _deco = _Deco.pattern);
        },
        child: Icon(Icons.grain_rounded, color: Colors.white, size: size * 0.6),
      ),
      button(
        key: const Key('deco_sticker'),
        color: const Color(0xFFFF8FC7),
        word: strings.decoSticker,
        selected: _deco == _Deco.sticker,
        onTap: () {
          _audio.play(Sfx.tap);
          setState(() => _deco = _Deco.sticker);
        },
        child: Icon(
          Icons.favorite_rounded,
          color: Colors.white,
          size: size * 0.55,
        ),
      ),
      // Sets the two kinds of decoration apart from their settings.
      const SizedBox(width: 8),
    ];
    if (_deco == _Deco.pattern) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              ...modes,
              for (final area in DesignArea.values)
                button(
                  key: Key('area_${area.name}'),
                  color: const Color(0xFFFFD84D),
                  word: switch (area) {
                    DesignArea.bodice => strings.areaBodice,
                    DesignArea.skirt => strings.areaSkirt,
                    DesignArea.sleeves => strings.areaSleeves,
                    DesignArea.trim => strings.areaTrim,
                  },
                  selected: _area == area,
                  onTap: () {
                    _audio.play(Sfx.tap);
                    setState(() => _area = area);
                  },
                  child: CustomPaint(
                    size: Size.square(size * 0.7),
                    painter: _AreaIcon(_design.shape, area),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final p in _patterns)
                button(
                  key: Key('pattern_${p.name}'),
                  side: size + 6,
                  color: const Color(0xFF6FA8F0),
                  word: switch (p) {
                    ItemPattern.dots => strings.patternDots,
                    ItemPattern.stars => strings.patternStars,
                    ItemPattern.hearts => strings.patternHearts,
                    _ => strings.patternStripes,
                  },
                  onTap: () => _applyPattern(p),
                  guide: p == _patterns.first ? _guidePattern : null,
                  child: CustomPaint(
                    size: Size.square(size * 0.75),
                    painter: _PatternIcon(p),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _palette(small),
          const SizedBox(height: 6),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            ...modes,
            button(
              key: const Key('sticker_smaller'),
              side: size + 4,
              color: const Color(0xFF7CB8FF),
              word: strings.stickerSmaller,
              onTap: () => _resize(-1),
              child: Icon(
                Icons.remove_rounded,
                color: Colors.white,
                size: size * 0.7,
              ),
            ),
            button(
              key: const Key('sticker_bigger'),
              side: size + 4,
              color: const Color(0xFF5CCB6A),
              word: strings.stickerBigger,
              onTap: () => _resize(1),
              child: Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: size * 0.7,
              ),
            ),
            button(
              key: const Key('sticker_remove'),
              side: size + 4,
              color: const Color(0xFFFF6B8B),
              word: strings.stickerRemove,
              onTap: _removeSticker,
              child: Icon(
                Icons.delete_rounded,
                color: Colors.white,
                size: size * 0.6,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final kind in DressSticker.values)
              button(
                key: Key('sticker_${kind.name}'),
                side: size + 4,
                color: const Color(0xFFFFF0F8),
                word: switch (kind) {
                  DressSticker.bow => strings.stickerBow,
                  DressSticker.flower => strings.stickerFlower,
                  DressSticker.gem => strings.stickerGem,
                  DressSticker.lace => strings.stickerLace,
                  DressSticker.heart => strings.stickerHeart,
                },
                onTap: () => _newSticker(kind),
                guide: kind == DressSticker.values.first ? _guideSticker : null,
                child: SvgPicture.string(
                  stickerPictureSvg(kind),
                  width: size * 0.8,
                  height: size * 0.8,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _palette(bool small) {
    final d = small ? 32.0 : 36.0;
    Widget swatch(int paint) {
      final selected = _paint == paint;
      final glitter = paint >= glitterPaint;
      return Pressable(
        key: Key('color_$paint'),
        onTap: () {
          _audio.play(Sfx.tap);
          setState(() => _paint = paint);
        },
        builder: (_) => AnimatedScale(
          scale: selected ? 1.18 : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: glitter ? null : designColors[paint],
              gradient: glitter
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFE066),
                        Color(0xFFFF9BD0),
                        Color(0xFF9AD0FF),
                      ],
                    )
                  : null,
              border: Border.all(
                color: selected ? _ink : Colors.white,
                width: selected ? 3 : 2.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x337A4A8A),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: glitter
                ? Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: d * 0.55,
                  )
                : null,
          ),
        ),
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: small ? 6 : 8,
      runSpacing: 6,
      children: [for (var i = 0; i <= glitterPaint; i++) swatch(i)],
    );
  }

  // ------------------------------------------------------------ the show

  /// The happy animation after the green check.
  Widget _celebration() {
    return AnimatedBuilder(
      animation: _done,
      builder: (context, _) {
        final t = _done.value;
        final size = MediaQuery.sizeOf(context);
        final scale =
            0.6 + 0.55 * Curves.easeOutBack.transform(math.min(1, t * 1.6));
        final wiggle = _lite ? 0.0 : math.sin(t * math.pi * 6) * 0.06 * (1 - t);
        return Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(
              color: const Color(
                0xFFFFF0F8,
              ).withValues(alpha: math.min(1, t * 5)),
            ),
            Center(
              child: Transform.rotate(
                angle: wiggle,
                child: Transform.scale(
                  scale: scale,
                  child: SizedBox(
                    width: 240,
                    height: 330,
                    child: DesignThumbnail(design: _design),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: SparklePainter(
                  progress: t.clamp(0.0, 0.999),
                  center: Offset(size.width / 2, size.height * 0.45),
                  seed: 3,
                ),
              ),
            ),
            if (!_lite)
              IgnorePointer(
                child: CustomPaint(
                  painter: ConfettiPainter(
                    progress: t.clamp(0.0, 0.999),
                    origin: Offset(size.width / 2, size.height * 0.4),
                    seed: 7,
                  ),
                ),
              ),
            Align(
              alignment: const Alignment(0, 0.82),
              child: Opacity(
                opacity: math.min(1, t * 3),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: Color(0xFF3FBF55),
                  size: 84,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------------ canvas

/// Draws the dress picture and what is happening on it right now: the
/// stroke under her finger and the sticker she is moving.
class _DressPainter extends CustomPainter {
  _DressPainter(this.s) : super(repaint: s._tick);

  final _DesignScreenState s;

  static final Map<DressSticker, ui.Picture> _stickers = {};

  /// Loads the sticker pictures (once); [repaint] is poked when they are in.
  static void warmUp(ValueNotifier<int> repaint) {
    for (final kind in DressSticker.values) {
      if (_stickers.containsKey(kind)) continue;
      stickerPicture(kind).then((p) {
        _stickers[kind] = p;
        try {
          repaint.value++;
        } catch (_) {
          // The screen is gone.
        }
      });
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final image = s._image;
    if (image != null) {
      canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    final fit = FitTransform(kDressFrame, size);
    canvas.save();
    canvas.translate(fit.dx, fit.dy);
    canvas.scale(fit.scale);
    final shape = s._design.shape;
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.union,
        dressBodyPath(shape),
        dressSleevesPath(shape),
      ),
    );
    for (final p in s._pending) {
      _drawStroke(canvas, p.stroke);
    }
    final live = s._live;
    if (live != null) _drawStroke(canvas, StrokeOp(s._paint, s._brush, live));
    final floating = s._float;
    if (floating != null) {
      canvas.save();
      canvas.translate(floating.at.dx, floating.at.dy);
      canvas.scale(stickerScales[floating.scale]);
      final picture = _stickers[floating.kind];
      if (picture != null) canvas.drawPicture(picture);
      canvas.restore();
    }
    canvas.restore();
    if (floating != null) {
      final r =
          (floating.kind == DressSticker.lace ? 18.0 : 13.0) *
          stickerScales[floating.scale];
      canvas.drawCircle(
        floating.at,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFFFF6FA5),
      );
    }
    canvas.restore();
  }

  void _drawStroke(Canvas canvas, StrokeOp stroke) {
    final pts = stroke.points;
    if (pts.isEmpty) return;
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    if (pts.length == 1) {
      path.lineTo(pts[0].dx + 0.01, pts[0].dy);
    } else {
      for (var i = 1; i < pts.length - 1; i++) {
        final mid = (pts[i] + pts[i + 1]) / 2;
        path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
    }
    final w = brushWidths[stroke.size];
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w
        ..color = paintColor(stroke.paint),
    );
    if (stroke.paint >= glitterPaint) {
      var since = 99.0;
      var i = 0;
      for (var k = 0; k < pts.length; k++) {
        if (k > 0) since += (pts[k] - pts[k - 1]).distance;
        if (since < 4.5) continue;
        since = 0;
        canvas.drawPath(
          starPath(
            pts[k] + Offset(((i * 5) % 7 - 3) * w * 0.12, 0),
            w * 0.8 + 1.2,
          ),
          Paint()..color = i.isEven ? Colors.white : const Color(0xFFFFC93C),
        );
        i++;
      }
    }
  }

  @override
  bool shouldRepaint(_DressPainter old) => true;
}

// ----------------------------------------------------------------- widgets

/// A button with its short word under it. Tapping the word works too.
class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.word,
    required this.onTap,
    required this.child,
    this.width,
  });

  final String word;
  final VoidCallback onTap;
  final Widget child;

  /// How wide the word may be (null: as wide as the space given).
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            child,
            const SizedBox(height: 3),
            // The button already says the word to screen readers.
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                // A long word gets smaller instead of being cut.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    word,
                    maxLines: 1,
                    // Large text grows the words only so far, so the dress
                    // keeps its room on small phones.
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: 1.3),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 13,
                      height: 1.15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A glossy rounded button with a picture in it.
class _GlossyButton extends StatelessWidget {
  const _GlossyButton({
    super.key,
    required this.size,
    required this.color,
    required this.onTap,
    required this.child,
    this.selected = false,
    this.semanticLabel,
  });

  final double size;
  final Color color;
  final VoidCallback onTap;
  final Widget child;
  final bool selected;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Pressable(
        onTap: onTap,
        builder: (pressed) => AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.34),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [lighten(color, 0.35), color],
            ),
            border: Border.all(
              color: selected ? _ink : Colors.white,
              width: selected ? 3.5 : 2.5,
            ),
            boxShadow: [
              if (selected)
                BoxShadow(
                  color: color.withValues(alpha: 0.9),
                  blurRadius: 14,
                  spreadRadius: 2,
                ),
              BoxShadow(
                color: const Color(0x337A4A8A),
                blurRadius: pressed ? 2 : 6,
                offset: Offset(0, pressed ? 1 : 3),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _EraserIcon extends StatelessWidget {
  const _EraserIcon();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.6,
      child: Container(
        width: 28,
        height: 16,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: Colors.white, width: 2),
          gradient: const LinearGradient(
            stops: [0.45, 0.45],
            colors: [Color(0xFFFF9BD0), Colors.white],
          ),
        ),
      ),
    );
  }
}

/// A tiny dress with one area lit up.
class _AreaIcon extends CustomPainter {
  _AreaIcon(this.shape, this.area);
  final DesignShape shape;
  final DesignArea area;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometryFor(shape);
    final fit = FitTransform(kDressFrame, size);
    canvas.translate(fit.dx, fit.dy);
    canvas.scale(fit.scale);
    final grey = Paint()..color = Colors.white.withValues(alpha: 0.55);
    final lit = Paint()..color = const Color(0xFFFF4F8B);
    final skirt = parseDressPath(g.skirt);
    final bodice = parseDressPath(g.bodice);
    final sleeves = dressSleevesPath(shape);
    canvas.drawPath(skirt, grey);
    canvas.drawPath(bodice, grey);
    canvas.drawPath(sleeves, grey);
    canvas.drawRect(kBelt, grey);
    switch (area) {
      case DesignArea.bodice:
        canvas.save();
        canvas.clipRect(const Rect.fromLTRB(0, 0, 200, 211.5));
        canvas.drawPath(bodice, lit);
        canvas.restore();
      case DesignArea.skirt:
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, 220, 200, g.hemTop));
        canvas.drawPath(skirt, lit);
        canvas.restore();
      case DesignArea.sleeves:
        canvas.drawPath(sleeves, lit);
      case DesignArea.trim:
        canvas.drawRect(kBelt, lit);
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, g.hemTop, 200, 400));
        canvas.drawPath(skirt, lit);
        canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_AreaIcon old) => old.shape != shape || old.area != area;
}

/// A few dots, stars, hearts or stripes.
class _PatternIcon extends CustomPainter {
  _PatternIcon(this.pattern);
  final ItemPattern pattern;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final u = size.width;
    if (pattern == ItemPattern.stripes) {
      for (var i = 0; i < 3; i++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, u * (0.1 + i * 0.3), u, u * 0.16),
            Radius.circular(u * 0.08),
          ),
          paint,
        );
      }
      return;
    }
    for (final at in const [
      Offset(0.28, 0.28),
      Offset(0.72, 0.28),
      Offset(0.5, 0.7),
    ]) {
      final c = Offset(at.dx * u, at.dy * u);
      switch (pattern) {
        case ItemPattern.dots:
          canvas.drawCircle(c, u * 0.15, paint);
        case ItemPattern.stars:
          canvas.drawPath(starPath(c, u * 0.22), paint);
        default:
          canvas.drawPath(heartPath(c, u * 0.34), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PatternIcon old) => old.pattern != pattern;
}
