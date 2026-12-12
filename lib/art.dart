import 'dart:math';
import 'package:flutter/material.dart';

/// Original pixel art drawn in code, so the app ships no image assets.
const _hero = [
  '....hhhhhh......',
  '..hhhhhhhhhh....',
  '.hhhhhhhhhhhh...',
  '.hhhhhsshhhhh...',
  '.hhssssssssh....',
  '.hsswesswess....',
  '..sssssssss.....',
  '...ssmmmss......',
  '....sssss.......',
  '..jjjtttjjj.....',
  '.jjjjtttjjjj....',
  'bjjjjtttjjjss...',
  'bbjjjtttjj......',
  'bb.ppppppppp....',
  '...ppppppppppp..',
  '...kkk.....kkk..',
];

const _colors = {
  'h': Color(0xFF2A2036), 's': Color(0xFFF0B48A), 'w': Color(0xFFFFFFFF), 'e': Color(0xFF20182B),
  'm': Color(0xFFB0605A), 'j': Color(0xFF2E3A66), 't': Color(0xFF8E86C9), 'b': Color(0xFF9A5B33),
  'p': Color(0xFF3B3350), 'k': Color(0xFF17121F),
};

void _sprite(Canvas c, List<String> rows, Offset at, double px) {
  final paint = Paint()..isAntiAlias = false;
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      final color = _colors[rows[y][x]];
      if (color == null) continue;
      c.drawRect(Rect.fromLTWH(at.dx + x * px, at.dy + y * px, px + .5, px + .5), paint..color = color);
    }
  }
}

class Avatar extends StatelessWidget {
  const Avatar({super.key, this.size = 56});
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: CustomPaint(size: Size.square(size), painter: _AvatarPainter()),
      );
}

class _AvatarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF39327A));
    final px = size.width / 14;
    _sprite(canvas, _hero.sublist(0, 12), Offset(px * 1.2, px * 2), px);
  }

  @override
  bool shouldRepaint(_AvatarPainter old) => false;
}

class Campfire extends StatefulWidget {
  const Campfire({super.key});
  @override
  State<Campfire> createState() => _CampfireState();
}

class _CampfireState extends State<Campfire> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: 1.45,
          child: CustomPaint(painter: _ScenePainter(_anim)),
        ),
      );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 96, h = 66;
    final px = size.width / w;
    final p = Paint()..isAntiAlias = false;
    void box(num x, num y, num bw, num bh, int color) =>
        canvas.drawRect(Rect.fromLTWH(x * px, y * px, bw * px + .5, bh * px + .5), p..color = Color(color));

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12103A), Color(0xFF4A3A9A)],
        ).createShader(Offset.zero & size),
    );
    final stars = Random(7);
    for (var i = 0; i < 28; i++) {
      final x = stars.nextInt(w), y = stars.nextInt(26);
      if ((t.value * 4 + i) % 4 < 3) box(x, y, .7, .7, 0xFFE8E4FF);
    }
    void peak(int cx, int top, int color) {
      for (var y = top; y < 48; y++) {
        final half = (y - top) + 1;
        box(cx - half, y, half * 2, 1, color);
        if (y - top < 5) box(cx - half, y, half * 2, 1, 0xFFC9C2FF);
      }
    }

    peak(30, 22, 0xFF3A3080);
    peak(78, 24, 0xFF3A3080);
    peak(57, 14, 0xFF51449C);
    void tree(int cx, int base, int height) {
      for (var i = 0; i < height; i++) {
        final half = 1 + i ~/ 3 + (i % 3);
        box(cx - half, base - height + i, half * 2, 1, 0xFF101E33);
      }
    }

    for (final x in [3, 11, 19, 76, 85, 93]) {
      tree(x, 50, x.isOdd ? 26 : 20);
    }
    box(0, 48, w, h - 48, 0xFF152A2C);
    box(0, 55, w, h - 55, 0xFF0F1D24);
    // Glow, logs and flickering flame.
    final frame = (t.value * 8).floor();
    canvas.drawCircle(Offset(61 * px, 52 * px), (15 + frame % 2) * px, Paint()..color = const Color(0x2EFF9A2E));
    box(53, 55, 16, 2, 0xFF6B3A22);
    box(56, 57, 10, 2, 0xFF4A2717);
    final flame = Random(frame);
    for (var i = 0; i < 7; i++) {
      final height = 4 + flame.nextInt(5) + (3 - (i - 3).abs()) * 2;
      box(54 + i * 2, 55 - height, 2, height, 0xFFFF6A1F);
      box(54 + i * 2, 55 - height * .6, 2, height * .6, 0xFFFFA52E);
      if (i > 1 && i < 5) box(54 + i * 2, 55 - height * .3, 2, height * .3, 0xFFFFE27A);
    }
    box(58 + flame.nextInt(6), 36 + flame.nextInt(6), 1, 1, 0xFFFFB347);
    _sprite(canvas, _hero, Offset(22 * px, 29 * px), px * 1.8);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => false;
}
