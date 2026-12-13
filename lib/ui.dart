import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:visibility_detector/visibility_detector.dart';

Future<void> openUrl(String url) async {
  if (url.trim().isEmpty) return;
  await launchUrl(Uri.parse(url.trim()), webOnlyWindowName: '_blank');
}

void snack(BuildContext context, String msg) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(msg)));
}

String ytThumb(String url) {
  final u = Uri.tryParse(url);
  if (u == null) return '';
  var id = u.queryParameters['v'] ?? '';
  if (id.isEmpty && u.host.contains('youtu.be') && u.pathSegments.isNotEmpty) id = u.pathSegments.first;
  if (id.isEmpty && u.pathSegments.length >= 2 && (u.pathSegments.first == 'shorts' || u.pathSegments.first == 'embed')) {
    id = u.pathSegments[1];
  }
  return id.isEmpty ? '' : 'https://i.ytimg.com/vi/' + id + '/hqdefault.jpg';
}

int seedOf(String s) => s.codeUnits.fold(0, (a, b) => (a * 31 + b) & 0x7fffffff);

// ---------------------------------------------------------------- Images

final Map<String, Uint8List> _memo = {};

Widget appImage(String src, {BoxFit fit = BoxFit.cover, Widget? fallback}) {
  final fb = fallback ?? const SizedBox.shrink();
  if (src.isEmpty) return fb;
  if (src.startsWith('data:')) {
    final bytes = _memo.putIfAbsent(src, () {
      try {
        return base64Decode(src.substring(src.indexOf(',') + 1));
      } catch (_) {
        return Uint8List(0);
      }
    });
    if (bytes.isEmpty) return fb;
    return Image.memory(bytes, fit: fit, gaplessPlayback: true, errorBuilder: (c, e, s) => fb);
  }
  return Image.network(
    src,
    fit: fit,
    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
    errorBuilder: (c, e, s) => fb,
  );
}

const coverGradients = <List<Color>>[
  [Color(0xFF6366F1), Color(0xFF06B6D4)],
  [Color(0xFFEC4899), Color(0xFF8B5CF6)],
  [Color(0xFFF59E0B), Color(0xFFEF4444)],
  [Color(0xFF10B981), Color(0xFF3B82F6)],
  [Color(0xFF8B5CF6), Color(0xFF14B8A6)],
  [Color(0xFF0EA5E9), Color(0xFF6366F1)],
  [Color(0xFFF43F5E), Color(0xFFF59E0B)],
];

Widget gradientCover(int seed, IconData icon) {
  final g = coverGradients[seed % coverGradients.length];
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: g, begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Stack(children: [
      Positioned(right: -24, bottom: -30, child: Icon(icon, size: 150, color: Colors.white.withValues(alpha: 0.16))),
      Positioned(left: -30, top: -30, child: Container(width: 110, height: 110, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.10)))),
      Center(child: Icon(icon, size: 46, color: Colors.white)),
    ]),
  );
}

// ---------------------------------------------------------------- Animations

/// Fades and slides its child in the first time it scrolls into view.
class Reveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  const Reveal({super.key, required this.child, this.delayMs = 0});
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> {
  final Key _k = UniqueKey();
  bool shown = false;
  bool queued = false;

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: _k,
      onVisibilityChanged: (info) {
        if (!queued && info.visibleFraction > 0.04) {
          queued = true;
          Future.delayed(Duration(milliseconds: widget.delayMs), () {
            if (mounted) setState(() => shown = true);
          });
        }
      },
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: shown ? Offset.zero : const Offset(0, 0.12),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class Hover extends StatefulWidget {
  final Widget Function(bool hover) builder;
  final VoidCallback? onTap;
  final double scale;
  const Hover({super.key, required this.builder, this.onTap, this.scale = 1.025});
  @override
  State<Hover> createState() => _HoverState();
}

class _HoverState extends State<Hover> {
  bool h = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => h = true),
      onExit: (_) => setState(() => h = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: h ? widget.scale : 1,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          child: widget.builder(h),
        ),
      ),
    );
  }
}

class CountUp extends StatefulWidget {
  final int value;
  final TextStyle? style;
  final String suffix;
  const CountUp({super.key, required this.value, this.style, this.suffix = ''});
  @override
  State<CountUp> createState() => _CountUpState();
}

class _CountUpState extends State<CountUp> {
  final Key _k = UniqueKey();
  bool go = false;
  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: _k,
      onVisibilityChanged: (i) {
        if (!go && i.visibleFraction > 0.2 && mounted) setState(() => go = true);
      },
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: go ? widget.value.toDouble() : 0),
        duration: const Duration(milliseconds: 1600),
        curve: Curves.easeOutCubic,
        builder: (c, v, _) => Text(v.round().toString() + widget.suffix, style: widget.style),
      ),
    );
  }
}

class RotatingText extends StatefulWidget {
  final List<String> words;
  final TextStyle? style;
  const RotatingText({super.key, required this.words, this.style});
  @override
  State<RotatingText> createState() => _RotatingTextState();
}

class _RotatingTextState extends State<RotatingText> {
  int i = 0;
  Timer? t;
  @override
  void initState() {
    super.initState();
    t = Timer.periodic(const Duration(milliseconds: 2400), (_) {
      if (mounted && widget.words.isNotEmpty) setState(() => i = (i + 1) % widget.words.length);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.words.isEmpty) return const SizedBox.shrink();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: Text(widget.words[i % widget.words.length], key: ValueKey<int>(i), style: widget.style),
    );
  }
}

/// Slowly drifting colour blobs behind the hero.
class HeroBackdrop extends StatefulWidget {
  final Widget child;
  const HeroBackdrop({super.key, required this.child});
  @override
  State<HeroBackdrop> createState() => _HeroBackdropState();
}

class _HeroBackdropState extends State<HeroBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Stack(children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: c,
            builder: (ctx, _) => CustomPaint(painter: _Blobs(c.value * 2 * math.pi, [cs.primary, cs.tertiary, cs.secondary, const Color(0xFFEC4899)])),
          ),
        ),
      ),
      widget.child,
    ]);
  }
}

class _Blobs extends CustomPainter {
  final double t;
  final List<Color> colors;
  _Blobs(this.t, this.colors);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < colors.length; i++) {
      final a = t + i * 1.7;
      final center = Offset(
        size.width * (0.5 + 0.38 * math.cos(a * (i.isEven ? 1 : -1))),
        size.height * (0.5 + 0.32 * math.sin(a * 1.3)),
      );
      final r = size.shortestSide * 0.62;
      final p = Paint()
        ..shader = RadialGradient(colors: [colors[i].withValues(alpha: 0.22), colors[i].withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, p);
    }
    // Small particles drifting upwards.
    final dot = Paint();
    final cycle = t / (2 * math.pi);
    for (var i = 0; i < 34; i++) {
      final speed = 0.5 + (i % 5) * 0.18;
      final x = size.width * (((i * 37) % 100) / 100) + 14 * math.sin(t * 2 + i);
      final y = size.height - ((cycle * speed * size.height * 2 + i * 61) % (size.height + 20));
      dot.color = colors[i % colors.length].withValues(alpha: 0.18 + (i % 4) * 0.06);
      canvas.drawCircle(Offset(x, y), 1.6 + (i % 4) * 0.8, dot);
    }
  }

  @override
  bool shouldRepaint(_Blobs o) => o.t != t;
}

class AvatarRing extends StatefulWidget {
  final String photo, initials;
  final double size;
  const AvatarRing({super.key, required this.photo, required this.initials, this.size = 240});
  @override
  State<AvatarRing> createState() => _AvatarRingState();
}

class _AvatarRingState extends State<AvatarRing> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final s = widget.size;
    return AnimatedBuilder(
      animation: c,
      builder: (ctx, child) => Transform.translate(
        offset: Offset(0, 8 * math.sin(c.value * 2 * math.pi)),
        child: child,
      ),
      child: SizedBox(
        width: s,
        height: s,
        child: Stack(alignment: Alignment.center, children: [
          RotationTransition(
            turns: c,
            child: Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: [cs.primary, cs.tertiary, const Color(0xFFEC4899), cs.primary]),
              ),
            ),
          ),
          Container(width: s - 10, height: s - 10, decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surface)),
          ClipOval(
            child: SizedBox(
              width: s - 22,
              height: s - 22,
              child: appImage(
                widget.photo,
                fallback: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [cs.primaryContainer, cs.tertiaryContainer], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  ),
                  alignment: Alignment.center,
                  child: Text(widget.initials, style: TextStyle(fontSize: s * 0.3, fontWeight: FontWeight.w800, color: cs.onPrimaryContainer)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Tilts its child slightly in 3D towards the mouse pointer.
class Tilt extends StatefulWidget {
  final Widget child;
  final double max;
  const Tilt({super.key, required this.child, this.max = 0.07});
  @override
  State<Tilt> createState() => _TiltState();
}

class _TiltState extends State<Tilt> {
  Offset p = Offset.zero;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) return;
        final sz = box.size;
        setState(() => p = Offset((e.localPosition.dx / sz.width) * 2 - 1, (e.localPosition.dy / sz.height) * 2 - 1));
      },
      onExit: (_) => setState(() => p = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween<Offset>(begin: Offset.zero, end: p),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        builder: (c, v, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(-v.dy * widget.max)
            ..rotateY(v.dx * widget.max),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// An endless horizontally scrolling ribbon; pauses while the mouse is over it.
class Marquee extends StatefulWidget {
  final List<Widget> children;
  final double height;
  final double speed;
  const Marquee({super.key, required this.children, this.height = 52, this.speed = 40});
  @override
  State<Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<Marquee> with SingleTickerProviderStateMixin {
  final GlobalKey _k = GlobalKey();
  late final Ticker _t;
  double x = 0;
  double w = 0;
  bool paused = false;
  Duration last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _t = createTicker((d) {
      final dt = (d - last).inMicroseconds / 1e6;
      last = d;
      final box = _k.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) w = box.size.width;
      if (paused || w <= 0) return;
      setState(() => x = (x + widget.speed * dt) % w);
    })
      ..start();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget row({Key? key}) => Row(key: key, mainAxisSize: MainAxisSize.min, children: widget.children);
    return MouseRegion(
      onEnter: (_) => paused = true,
      onExit: (_) => paused = false,
      child: ClipRect(
        child: SizedBox(
          height: widget.height,
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            maxWidth: double.infinity,
            child: Transform.translate(
              offset: Offset(-x, 0),
              child: Row(mainAxisSize: MainAxisSize.min, children: [row(key: _k), row(), row()]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A gradient bar that grows from zero width when it scrolls into view.
class GrowBar extends StatefulWidget {
  final double width;
  const GrowBar({super.key, this.width = 72});
  @override
  State<GrowBar> createState() => _GrowBarState();
}

class _GrowBarState extends State<GrowBar> {
  final Key _k = UniqueKey();
  bool go = false;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return VisibilityDetector(
      key: _k,
      onVisibilityChanged: (i) {
        if (!go && i.visibleFraction > 0.5 && mounted) setState(() => go = true);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        width: go ? widget.width : 0,
        height: 4,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          gradient: LinearGradient(colors: [cs.primary, cs.tertiary, const Color(0xFFEC4899)]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- Grid and cards

Widget grid(List<Widget> children, {double minWidth = 300, double gap = 20}) {
  return LayoutBuilder(builder: (c, box) {
    final w = box.maxWidth;
    final cols = math.max(1, ((w + gap) / (minWidth + gap)).floor());
    final iw = ((w - gap * (cols - 1)) / cols).floorToDouble();
    return Wrap(spacing: gap, runSpacing: gap, children: [
      for (var i = 0; i < children.length; i++)
        SizedBox(width: iw, child: Reveal(delayMs: (i % cols) * 110, child: children[i])),
    ]);
  });
}

Widget _mini(IconData icon, String tip, VoidCallback onTap) {
  return Padding(
    padding: const EdgeInsets.only(left: 6),
    child: Material(
      color: Colors.black.withValues(alpha: 0.6),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tip,
        iconSize: 18,
        visualDensity: VisualDensity.compact,
        color: Colors.white,
        icon: Icon(icon),
        onPressed: onTap,
      ),
    ),
  );
}

class GridCard extends StatelessWidget {
  final String title, subtitle, body, tag, img, footer;
  final IconData icon;
  final int seed;
  final bool play;
  final double aspect;
  final VoidCallback? onTap, onEdit, onDelete, onFiles;
  final int files;
  const GridCard({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle = '',
    this.body = '',
    this.tag = '',
    this.img = '',
    this.footer = '',
    this.seed = 0,
    this.play = false,
    this.aspect = 16 / 9,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onFiles,
    this.files = 0,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tilt(
        child: Hover(
      onTap: onTap,
      builder: (h) => AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: h ? cs.primary.withValues(alpha: 0.55) : cs.outlineVariant.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: (h ? cs.primary : cs.shadow).withValues(alpha: h ? 0.22 : 0.06),
              blurRadius: h ? 30 : 12,
              offset: Offset(0, h ? 14 : 6),
            ),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: aspect,
            child: Stack(fit: StackFit.expand, children: [
              AnimatedScale(
                scale: h ? 1.08 : 1,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOut,
                child: appImage(img, fallback: gradientCover(seed, icon)),
              ),
              if (play)
                Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    width: h ? 66 : 56,
                    height: h ? 66 : 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: h ? const Color(0xFFFF0033) : Colors.black.withValues(alpha: 0.6),
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                  ),
                ),
              if (files > 0 && onFiles != null)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: GestureDetector(
                    onTap: onFiles,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(99)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.folder, size: 15, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(files.toString() + (files == 1 ? ' file' : ' files'), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ),
              if (onEdit != null || onDelete != null || onFiles != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(children: [
                    if (onFiles != null) _mini(Icons.folder_copy_outlined, files > 0 ? 'Documents' : 'Add documents', onFiles!),
                    if (onEdit != null) _mini(Icons.edit, 'Edit', onEdit!),
                    if (onDelete != null) _mini(Icons.delete_outline, 'Remove', onDelete!),
                  ]),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (tag.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(99)),
                  child: Text(tag, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cs.onPrimaryContainer)),
                ),
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, height: 1.3)),
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.primary, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              if (body.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(body, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant, height: 1.4)),
                ),
              if (footer.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(footer, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600, fontSize: 13)),
                ),
            ]),
          ),
        ]),
      ),
    ));
  }
}
