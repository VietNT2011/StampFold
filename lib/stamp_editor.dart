import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'stamp_label.dart';
import 'stamp_preview.dart';

const _ink = Color(0xFF223D31);
const _rust = Color(0xFF943F2B);
const _paper = Color(0xFFFFFCF4);
const _rule = Color(0xFFE6DBCC);
const _photoSizeLimit = 24 * 1024 * 1024;
const _previewImageEdge = 1600;

class StampEditorScreen extends StatefulWidget {
  const StampEditorScreen({super.key});

  @override
  State<StampEditorScreen> createState() => _StampEditorScreenState();
}

class _StampEditorScreenState extends State<StampEditorScreen> {
  final _picker = ImagePicker();
  StampFrame _frame = StampFrame.portrait;
  ui.Image? _image;
  Offset _focus = const Offset(.5, .5);
  Offset _gestureAnchor = Offset.zero;
  double _zoom = minimumZoom;
  double _gestureZoom = minimumZoom;
  bool _loading = false;
  StampLabel? _error;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _openPhoto(() async {
        final response = await _picker.retrieveLostData();
        if (response.exception case final error?) throw error;
        return response.files?.firstOrNull;
      });
    }
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _openPhoto(Future<XFile?> Function() open) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final file = await open();
      if (file == null || !mounted) return;
      if (await file.length() > _photoSizeLimit) {
        if (mounted) {
          setState(() => _error = StampLabel.photoTooLarge);
        }
        return;
      }
      final photo = await _decodePhoto(file);
      if (!mounted) {
        photo.dispose();
        return;
      }
      final previous = _image;
      setState(() {
        _image = photo;
        _focus = const Offset(.5, .5);
        _zoom = minimumZoom;
      });
      previous?.dispose();
    } catch (_) {
      if (mounted) {
        setState(() => _error = StampLabel.photoError);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<ui.Image> _decodePhoto(XFile file) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await file.readAsBytes(),
    );
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        if (math.max(width, height) <= _previewImageEdge) {
          return const ui.TargetImageSize();
        }
        return width >= height
            ? const ui.TargetImageSize(width: _previewImageEdge)
            : const ui.TargetImageSize(height: _previewImageEdge);
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  Offset _inWindow(Offset point, Rect window) => Offset(
    (point.dx - window.left) / window.width,
    (point.dy - window.top) / window.height,
  );

  Widget _artboard() => DecoratedBox(
    decoration: BoxDecoration(
      gradient: const RadialGradient(
        center: Alignment(-.22, -.35),
        radius: 1.15,
        colors: [Color(0xFF42604C), Color(0xFF1D342A)],
      ),
      border: Border.all(color: const Color(0xFF1A3026)),
      borderRadius: BorderRadius.circular(26),
    ),
    child: CustomPaint(
      painter: const _PaperGridPainter(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ratio = _frame.aspectRatio;
          final height = math.min(
            400.0,
            math.min(
              constraints.maxHeight - 48,
              (constraints.maxWidth - 48) / ratio,
            ),
          );
          if (height <= 0) return const SizedBox.shrink();
          final size = Size(height * ratio, height);
          final window = stampWindow(size);
          final image = _image;
          final photoSize = image == null
              ? null
              : Size(image.width.toDouble(), image.height.toDouble());

          return Center(
            child: Semantics(
              image: true,
              label: image == null
                  ? StampLabel.emptyFrame.of(context)
                  : StampLabel.stampPreview.of(context),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: photoSize == null
                    ? null
                    : (details) {
                        _gestureZoom = _zoom;
                        final crop = visiblePhoto(
                          photoSize,
                          window.size,
                          _focus,
                          _zoom,
                        );
                        final pointer = _inWindow(
                          details.localFocalPoint,
                          window,
                        );
                        _gestureAnchor =
                            crop.topLeft +
                            Offset(
                              pointer.dx * crop.width,
                              pointer.dy * crop.height,
                            );
                      },
                onScaleUpdate: photoSize == null
                    ? null
                    : (details) {
                        final zoom = (_gestureZoom * details.scale)
                            .clamp(minimumZoom, maximumZoom)
                            .toDouble();
                        final crop = visiblePhoto(
                          photoSize,
                          window.size,
                          _focus,
                          zoom,
                        );
                        final pointer = _inWindow(
                          details.localFocalPoint,
                          window,
                        );
                        final focus =
                            _gestureAnchor +
                            Offset(
                              (.5 - pointer.dx) * crop.width,
                              (.5 - pointer.dy) * crop.height,
                            );
                        setState(() {
                          _zoom = zoom;
                          _focus = visiblePhoto(
                            photoSize,
                            window.size,
                            focus,
                            zoom,
                          ).center;
                        });
                      },
                child: MouseRegion(
                  cursor: image == null
                      ? MouseCursor.defer
                      : SystemMouseCursors.grab,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: StampPreviewPainter(
                        image: image,
                        focus: _focus,
                        zoom: _zoom,
                      ),
                      child: image == null
                          ? SizedBox.fromSize(
                              size: size,
                              child: Center(
                                child: Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: _rust,
                                  size: math.min(44, height / 4),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );

  Widget _heading(bool wide) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        StampLabel.editorTitle.of(context),
        style: TextStyle(
          fontFamily: 'Fraunces',
          fontSize: wide ? 52 : 39,
          fontWeight: FontWeight.w600,
          height: 1.04,
          letterSpacing: -1.5,
          color: _ink,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        (_image == null ? StampLabel.chooseFormat : StampLabel.adjustPhoto).of(
          context,
        ),
        style: const TextStyle(fontSize: 13, color: Color(0xFF59675C)),
      ),
    ],
  );

  Widget _frameButton(StampFrame frame, String label, IconData icon) {
    final selected = _frame == frame;
    return Semantics(
      selected: selected,
      child: OutlinedButton.icon(
        onPressed: () => setState(() => _frame = frame),
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: selected ? _rust : _ink,
          backgroundColor: selected ? const Color(0xFFF2DFD2) : _paper,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          side: BorderSide(color: selected ? _rust : _rule),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
      ),
    );
  }

  Widget _tools({bool sidebar = false}) => DecoratedBox(
    decoration: BoxDecoration(
      color: _paper,
      border: sidebar
          ? Border.all(color: _rule)
          : const Border(top: BorderSide(color: _rule)),
      borderRadius: sidebar ? BorderRadius.circular(22) : null,
    ),
    child: Padding(
      padding: sidebar
          ? const EdgeInsets.all(22)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            StampLabel.frame.of(context),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _frameButton(
                  StampFrame.portrait,
                  StampLabel.portrait.of(context),
                  Icons.crop_portrait,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _frameButton(
                  StampFrame.square,
                  StampLabel.square.of(context),
                  Icons.crop_square,
                ),
              ),
            ],
          ),
          if (_image != null)
            Row(
              children: [
                Text(
                  StampLabel.zoom.of(context),
                  style: const TextStyle(fontSize: 13, color: _ink),
                ),
                Expanded(
                  child: Slider(
                    min: minimumZoom,
                    max: maximumZoom,
                    value: _zoom,
                    activeColor: _ink,
                    semanticFormatterCallback: (value) =>
                        '${value.toStringAsFixed(1)}×',
                    onChanged: (value) => setState(() => _zoom = value),
                  ),
                ),
                IconButton(
                  tooltip: StampLabel.resetCrop.of(context),
                  onPressed: () => setState(() {
                    _focus = const Offset(.5, .5);
                    _zoom = minimumZoom;
                  }),
                  icon: const Icon(Icons.replay, size: 21),
                ),
              ],
            ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _loading
                ? null
                : () => _openPhoto(
                    () => _picker.pickImage(
                      source: ImageSource.gallery,
                      requestFullMetadata: false,
                    ),
                  ),
            icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
            label: Text(
              (_loading
                      ? StampLabel.openingPhoto
                      : _image == null
                      ? StampLabel.choosePhoto
                      : StampLabel.changePhoto)
                  .of(context),
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              backgroundColor: _rust,
              foregroundColor: _paper,
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_error case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  message.of(context),
                  style: const TextStyle(fontSize: 13, color: _rust),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 53,
      titleSpacing: 18,
      title: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            decoration: BoxDecoration(
              color: const Color(0xFFF2DFD2),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.local_post_office_outlined,
              color: _rust,
              size: 19,
            ),
          ),
          const SizedBox(width: 9),
          const Text(
            'StampFold',
            style: TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 23,
              fontWeight: FontWeight.w600,
              color: _ink,
            ),
          ),
        ],
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: _rule),
      ),
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 760) {
            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1112),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading(true),
                      const SizedBox(height: 22),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: (constraints.maxHeight - 158)
                                  .clamp(295.0, 590.0)
                                  .toDouble(),
                              child: _artboard(),
                            ),
                          ),
                          const SizedBox(width: 22),
                          SizedBox(width: 288, child: _tools(sidebar: true)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final heading = Padding(
            padding: const EdgeInsets.fromLTRB(18, 15, 18, 13),
            child: _heading(false),
          );
          final board = Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 13),
            child: _artboard(),
          );
          final scrollable =
              constraints.maxHeight < 492 ||
              MediaQuery.textScalerOf(context).scale(16) > 20;
          if (scrollable) {
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  heading,
                  SizedBox(height: 270, child: board),
                  _tools(),
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              heading,
              Expanded(child: board),
              _tools(),
            ],
          );
        },
      ),
    ),
  );
}

class _PaperGridPainter extends CustomPainter {
  const _PaperGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0x48E4DACC);
    const spacing = 21.0;
    for (var y = spacing; y < size.height - 12; y += spacing) {
      for (var x = spacing; x < size.width - 12; x += spacing) {
        canvas.drawCircle(Offset(x, y), .65, ink);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGridPainter oldDelegate) => false;
}
