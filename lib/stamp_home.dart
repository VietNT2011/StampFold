import 'package:material_ui/material_ui.dart';

import 'stamp_books.dart';
import 'stamp_calendar.dart';
import 'stamp_editor.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';
import 'stamp_preview.dart';

class StampHomeScreen extends StatelessWidget {
  const StampHomeScreen({
    super.key,
    required this.language,
    required this.onLanguageChanged,
  });

  final String language;
  final void Function(BuildContext, String) onLanguageChanged;

  Widget _languageMenu(BuildContext context) => PopupMenuButton<String>(
    tooltip: StampLabel.language.of(context),
    icon: const Icon(Icons.language_rounded, color: stampGreen),
    onSelected: (value) => onLanguageChanged(context, value),
    itemBuilder: (context) => [
      CheckedPopupMenuItem(
        value: '',
        checked: language.isEmpty,
        child: Text(StampLabel.deviceLanguage.of(context)),
      ),
      CheckedPopupMenuItem(
        value: 'en',
        checked: language == 'en',
        child: const Text('English'),
      ),
      CheckedPopupMenuItem(
        value: 'zh',
        checked: language == 'zh',
        child: const Text('简体中文'),
      ),
      CheckedPopupMenuItem(
        value: 'vi',
        checked: language == 'vi',
        child: const Text('Tiếng Việt'),
      ),
    ],
  );

  Widget _actions(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'StampFold',
              style: TextStyle(
                fontFamily: 'Fraunces',
                fontWeight: FontWeight.w600,
                fontSize: 34,
                color: stampInk,
                height: 1.1,
              ),
            ),
          ),
          _languageMenu(context),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        StampLabel.homeDescription.of(context),
        style: const TextStyle(color: stampInk, fontSize: 14, height: 1.6),
      ),
      const SizedBox(height: 28),
      FilledButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const StampEditorScreen()),
        ),
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: stampGreen,
          foregroundColor: stampPaper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(StampLabel.createStamp.of(context)),
      ),
      const SizedBox(height: 10),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _secondaryAction(
              context,
              StampLabel.stampBooks,
              const StampBooksScreen(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _secondaryAction(
              context,
              StampLabel.calendar,
              const StampCalendarScreen(),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _secondaryAction(
    BuildContext context,
    StampLabel label,
    Widget screen,
  ) => OutlinedButton(
    onPressed: () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => screen)),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(51),
      foregroundColor: stampInk,
      side: const BorderSide(color: stampRule),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    child: Text(label.of(context), textAlign: TextAlign.center),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      minimum: const EdgeInsets.all(20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 640;
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 760 : 410),
                  child: wide
                      ? Row(
                          children: [
                            const Expanded(child: _CoverCard()),
                            const SizedBox(width: 36),
                            Expanded(child: _actions(context)),
                          ],
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const _CoverCard(),
                            const SizedBox(height: 32),
                            _actions(context),
                          ],
                        ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _CoverCard extends StatelessWidget {
  const _CoverCard();

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxHeight: 270),
    decoration: BoxDecoration(
      color: stampLeaf,
      border: Border.all(color: const Color(0xFFD1DAC7)),
      borderRadius: BorderRadius.circular(26),
    ),
    child: const AspectRatio(
      aspectRatio: 1.46,
      child: CustomPaint(painter: _CoverPainter()),
    ),
  );
}

class _CoverPainter extends CustomPainter {
  const _CoverPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final edge = size.shortestSide * .51;
    final paper = Paint()..color = const Color(0xFFCED9C4);
    canvas.drawCircle(center, edge * .72, paper);
    canvas.save();
    canvas.translate(center.dx - edge * .64, center.dy - edge * .31);
    canvas.rotate(-.17);
    const stamp = StampPreviewPainter(
      image: null,
      focus: Offset(.5, .5),
      zoom: minimumZoom,
    );
    final stampSize = Size(edge, edge * .84);
    stamp.paint(canvas, stampSize);
    final inner = stampWindow(stampSize);
    canvas.drawRect(inner, Paint()..color = const Color(0xFFA9BEA1));
    canvas.drawCircle(
      Offset(inner.right - inner.width * .24, inner.top + inner.height * .29),
      edge * .09,
      Paint()..color = stampPeach,
    );
    canvas.drawPath(
      Path()
        ..moveTo(inner.left, inner.bottom - inner.height * .22)
        ..quadraticBezierTo(
          inner.center.dx,
          inner.top,
          inner.right,
          inner.bottom,
        )
        ..lineTo(inner.left, inner.bottom)
        ..close(),
      Paint()..color = const Color(0xFF52775B),
    );
    canvas.restore();

    final postmark = Offset(center.dx + edge * .38, center.dy + edge * .25);
    final ink = Paint()
      ..color = const Color(0xFF8F5441)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(postmark, edge * .24, ink);
    canvas.drawCircle(postmark, edge * .19, ink);
    for (var line = -1; line <= 1; line++) {
      final start = postmark + Offset(edge * .28, line * edge * .09);
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..relativeQuadraticBezierTo(edge * .15, -edge * .10, edge * .30, 0),
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CoverPainter oldDelegate) => false;
}
