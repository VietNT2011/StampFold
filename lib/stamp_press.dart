import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class StampPress extends StatelessWidget {
  const StampPress({
    super.key,
    required this.animation,
    required this.aspectRatio,
    required this.buildStamp,
  });

  final Animation<double> animation;
  final double aspectRatio;
  final Widget Function(Size) buildStamp;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final machineScale = math.min(
          520 / 360,
          math.min(constraints.maxWidth / 360, constraints.maxHeight / 320),
        );
        final surface = Size(360 * machineScale, 320 * machineScale);
        final height = math.min(
          surface.height * .49,
          surface.width * .68 / aspectRatio,
        );
        if (height <= 0) return const SizedBox.shrink();
        final size = Size(height * aspectRatio, height);
        return Center(
          child: SizedBox.fromSize(
            size: surface,
            child: AnimatedBuilder(
              animation: animation,
              child: buildStamp(size),
              builder: (context, stamp) {
                final progress = animation.value;
                final pressure = progress < .34
                    ? Curves.easeIn.transform(progress / .34)
                    : 1 -
                          Curves.easeOut.transform(
                            ((progress - .34) / .30).clamp(0, 1),
                          );
                final feed = Curves.easeOutCubic.transform(
                  ((progress - .52) / .48).clamp(0, 1),
                );
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    const CustomPaint(painter: _PressBasePainter()),
                    Positioned(
                      left: (surface.width - size.width) / 2,
                      top:
                          surface.height * (.47 + .145 * feed) -
                          size.height / 2,
                      child: SizedBox.fromSize(size: size, child: stamp),
                    ),
                    IgnorePointer(
                      child: CustomPaint(painter: _PressHeadPainter(pressure)),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    ),
  );
}

class _PressBasePainter extends CustomPainter {
  const _PressBasePainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 320);
    canvas.drawOval(
      const Rect.fromLTRB(20, 257, 340, 305),
      Paint()
        ..color = const Color(0x77202D24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13),
    );

    // Cast housing behind the die and desk-facing tray.
    _metal(canvas, const Rect.fromLTRB(38, 37, 324, 251), 24, const [
      Color(0xFF839484),
      Color(0xFF314337),
    ]);
    _metal(canvas, const Rect.fromLTRB(33, 38, 310, 237), 24, const [
      Color(0xFFE4EBD9),
      Color(0xFF6F856F),
      Color(0xFF435D4D),
    ]);
    _metal(canvas, const Rect.fromLTRB(47, 57, 298, 245), 16, const [
      Color(0xFF22352D),
      Color(0xFF566C5F),
      Color(0xFF1C3027),
    ]);
    _metal(canvas, const Rect.fromLTRB(63, 70, 282, 235), 10, const [
      Color(0xFF3E5044),
      Color(0xFF202C26),
    ]);

    final floor = Path()
      ..moveTo(60, 194)
      ..lineTo(295, 194)
      ..lineTo(329, 261)
      ..quadraticBezierTo(332, 272, 320, 275)
      ..lineTo(44, 275)
      ..quadraticBezierTo(30, 273, 34, 263)
      ..close();
    canvas.drawPath(
      floor,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF466053), Color(0xFFA3B4A1), Color(0xFF647D6E)],
        ).createShader(const Rect.fromLTRB(33, 194, 331, 275)),
    );
    final rail = Paint()
      ..color = const Color(0xB9E3EBDC)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1;
    for (final x in [70.0, 82.0, 272.0, 284.0]) {
      final end = 180 + (x - 180) * 1.22;
      canvas.drawLine(Offset(x, 213), Offset(end, 258), rail);
    }
    _metal(canvas, const Rect.fromLTRB(32, 264, 331, 289), 9, const [
      Color(0xFF577463),
      Color(0xFF2C4538),
    ]);
    _metal(canvas, const Rect.fromLTRB(64, 271, 143, 281), 4, const [
      Color(0xFF2C4639),
      Color(0xFF627A65),
    ]);
    for (var index = 0; index < 7; index++) {
      final x = 75.0 + 9 * index;
      canvas.drawLine(Offset(x, 273), Offset(x, 278), rail);
    }
    canvas.drawCircle(
      const Offset(305, 276),
      3.6,
      Paint()..color = const Color(0xFFEFBD82),
    );
    _screw(canvas, const Offset(51, 274));
    _screw(canvas, const Offset(315, 274));
  }

  @override
  bool shouldRepaint(covariant _PressBasePainter oldDelegate) => false;
}

class _PressHeadPainter extends CustomPainter {
  const _PressHeadPainter(this.pressure);

  final double pressure;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 320);
    final drop = 27 * pressure;
    _metal(canvas, Rect.fromLTRB(142, 60, 208, 77 + drop), 4, const [
      Color(0xFF889B91),
      Color(0xFFE6EADB),
      Color(0xFF546D5C),
    ]);
    _metal(canvas, Rect.fromLTRB(65, 71 + drop, 287, 87 + drop), 4, const [
      Color(0xFFCDD7C5),
      Color(0xFF718679),
      Color(0xFF2B4438),
    ]);
    _metal(canvas, const Rect.fromLTRB(34, 29, 313, 70), 12, const [
      Color(0xFFF1F0D9),
      Color(0xFFBDCDB7),
      Color(0xFF758B77),
    ]);
    canvas.drawLine(
      const Offset(49, 41),
      const Offset(297, 41),
      Paint()
        ..color = const Color(0x9DFFFFEE)
        ..strokeWidth = 1,
    );
    _screw(canvas, const Offset(51, 54));
    _screw(canvas, const Offset(284, 54));

    const pivot = Offset(301, 42);
    final grip = Offset(341 - 11 * pressure, 18 + 49 * pressure);
    for (final (width, color, offset) in [
      (11.0, const Color(0xFF2C3B33), const Offset(0, 2)),
      (6.0, const Color(0xFFBCCAB9), Offset.zero),
      (2.0, const Color(0xFFE8EEDF), const Offset(0, -2)),
    ]) {
      canvas.drawLine(
        pivot + offset,
        grip + offset,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }
    _screw(canvas, pivot);
    _metal(
      canvas,
      Rect.fromCenter(center: grip, width: 19, height: 15),
      6,
      const [Color(0xFFF5C79A), Color(0xFFB96956), Color(0xFF824137)],
    );
  }

  @override
  bool shouldRepaint(covariant _PressHeadPainter oldDelegate) =>
      oldDelegate.pressure != pressure;
}

void _metal(Canvas canvas, Rect bounds, double radius, List<Color> colors) {
  final shape = RRect.fromRectAndRadius(bounds, Radius.circular(radius));
  canvas.drawRRect(
    shape,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
      ).createShader(bounds),
  );
  canvas.drawRRect(
    shape,
    Paint()
      ..color = const Color(0x75223025)
      ..style = PaintingStyle.stroke,
  );
}

void _screw(Canvas canvas, Offset center) {
  canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFF344537));
  canvas.drawCircle(
    center.translate(0, -.5),
    2.8,
    Paint()..color = const Color(0xFFDBE3D2),
  );
  canvas.drawLine(
    center.translate(-1.8, -.9),
    center.translate(1.8, .6),
    Paint()..color = const Color(0xFF536657),
  );
}
