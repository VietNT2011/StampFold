import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'stamp_archive.dart';
import 'stamp_books.dart';
import 'stamp_camera.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';
import 'stamp_press.dart';
import 'stamp_preview.dart';

const _photoSizeLimit = 24 * 1024 * 1024;
const _previewImageEdge = 1600;

class StampEditorScreen extends StatefulWidget {
  const StampEditorScreen({super.key});

  @override
  State<StampEditorScreen> createState() => _StampEditorScreenState();
}

class _StampEditorScreenState extends State<StampEditorScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _picker = ImagePicker();
  final _camera = StampCamera();
  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );
  StampFrame _frame = StampFrame.portrait;
  ui.Image? _image;
  DateTime? _createdAt;
  Offset _focus = const Offset(.5, .5);
  Offset _gestureAnchor = Offset.zero;
  double _zoom = minimumZoom;
  double _gestureZoom = minimumZoom;
  bool _inForeground = false;
  bool _picking = false;
  bool _loading = false;
  bool _saving = false;
  bool _cut = false;
  StampLabel? _error;

  bool get _busy => _loading || _saving || _press.isAnimating;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _inForeground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _camera.addListener(_cameraChanged);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_recoverPhoto());
    } else {
      unawaited(_updateCamera());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    unawaited(_updateCamera());
  }

  void _cameraChanged() => setState(() {});

  Future<void> _updateCamera() => _camera.setActive(
    mounted && _inForeground && !_picking && _image == null,
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera.removeListener(_cameraChanged);
    _camera.dispose();
    _press.dispose();
    _image?.dispose();
    super.dispose();
  }

  Future<void> _recoverPhoto() async {
    _picking = true;
    await _openPhoto(() async {
      final response = await _picker.retrieveLostData();
      if (response.exception case final error?) throw error;
      return response.files?.firstOrNull;
    });
    _picking = false;
    if (mounted) unawaited(_updateCamera());
  }

  Future<void> _pickPhoto() async {
    if (_busy) return;
    _picking = true;
    await _openPhoto(() async {
      await _updateCamera();
      if (!mounted) return null;
      return _picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
    });
    _picking = false;
    if (mounted) unawaited(_updateCamera());
  }

  Future<void> _openPhoto(
    Future<XFile?> Function() open, {
    StampLabel failure = StampLabel.photoError,
  }) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final file = await open();
      if (file == null || !mounted) return;
      final createdAt = DateTime.now();
      if (await file.length() > _photoSizeLimit) {
        if (mounted) setState(() => _error = StampLabel.photoTooLarge);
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
        _createdAt = createdAt;
        _resetCrop();
      });
      previous?.dispose();
      unawaited(_updateCamera());
    } catch (_) {
      if (mounted) setState(() => _error = failure);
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

  void _resetCrop() {
    _focus = const Offset(.5, .5);
    _zoom = minimumZoom;
    _resetCut();
  }

  void _resetCut() {
    if (!_cut) return;
    _cut = false;
    _press.reset();
  }

  Future<void> _cutStamp() async {
    if (_busy || _cut || _image == null) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _press.value = 1;
        _cut = true;
      });
      return;
    }
    unawaited(HapticFeedback.mediumImpact());
    final finished = _press.forward(from: 0).orCancel;
    setState(() {});
    try {
      await finished;
      if (mounted) setState(() => _cut = true);
    } on TickerCanceled {
      // Leaving the editor may dispose the press while it is moving.
    }
  }

  Future<void> _saveStamp() async {
    if (_busy || !_cut || _image == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final archive = await StampArchive.open();
      if (!mounted) return;
      final book = await chooseStampBook(context, archive);
      if (!mounted || book == null) return;
      final source = _image!.clone();
      try {
        final bytes = await renderStamp(
          image: source,
          frame: _frame,
          focus: _focus,
          zoom: _zoom,
        );
        await archive.saveStamp(book, bytes, createdAt: _createdAt);
      } finally {
        source.dispose();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(StampLabel.stampSaved.of(context)),
            action: SnackBarAction(
              label: StampLabel.openBook.of(context),
              onPressed: () {
                if (!mounted) return;
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        StampBookScreen(archive: archive, book: book),
                  ),
                );
              },
            ),
          ),
        );
    } catch (_) {
      if (mounted) setState(() => _error = StampLabel.saveError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _retake() {
    final previous = _image;
    setState(() {
      _image = null;
      _createdAt = null;
      _error = null;
      _resetCrop();
    });
    previous?.dispose();
    unawaited(_updateCamera());
  }

  Offset _inWindow(Offset point, Rect window) => Offset(
    (point.dx - window.left) / window.width,
    (point.dy - window.top) / window.height,
  );

  Widget _stamp(Size size) {
    final image = _image;
    final window = stampWindow(size);
    final camera = _camera.controller;
    final stamp = CustomPaint(
      size: size,
      painter: StampPreviewPainter(
        image: image,
        focus: _focus,
        zoom: _zoom,
        frame: _frame,
      ),
      child: image == null
          ? SizedBox.fromSize(
              size: size,
              child: Stack(
                children: [
                  Positioned.fromRect(
                    rect: window,
                    child: camera == null
                        ? _cameraPlaceholder()
                        : Semantics(
                            image: true,
                            label: StampLabel.livePreview.of(context),
                            child: StampCameraPreview(controller: camera),
                          ),
                  ),
                ],
              ),
            )
          : null,
    );

    if (image == null) return stamp;
    final photoSize = Size(image.width.toDouble(), image.height.toDouble());
    return Semantics(
      image: true,
      label: StampLabel.stampPreview.of(context),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: _busy
            ? null
            : (details) {
                _gestureZoom = _zoom;
                final crop = visiblePhoto(
                  photoSize,
                  window.size,
                  _focus,
                  _zoom,
                );
                final pointer = _inWindow(details.localFocalPoint, window);
                _gestureAnchor =
                    crop.topLeft +
                    Offset(pointer.dx * crop.width, pointer.dy * crop.height);
              },
        onScaleUpdate: _busy
            ? null
            : (details) {
                final zoom = (_gestureZoom * details.scale)
                    .clamp(minimumZoom, maximumZoom)
                    .toDouble();
                final crop = visiblePhoto(photoSize, window.size, _focus, zoom);
                final pointer = _inWindow(details.localFocalPoint, window);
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
                  _resetCut();
                });
              },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: RepaintBoundary(child: stamp),
        ),
      ),
    );
  }

  Widget _cameraPlaceholder() {
    final issue = _camera.issue;
    return ColoredBox(
      color: const Color(0xFFF8EFE1),
      child: Center(
        child: issue == null
            ? SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: stampGreen,
                  semanticsLabel: StampLabel.openingCamera.of(context),
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        issue.of(context),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: stampInk),
                      ),
                      TextButton(
                        onPressed: _camera.retry,
                        child: Text(StampLabel.tryAgain.of(context)),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _artboard() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFFCBD6C3)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [stampLeaf, Color(0xFFF0F3E8), Color(0xFFF6E4CC)],
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: _image != null
          ? StampPress(
              animation: _press,
              aspectRatio: _frame.aspectRatio,
              buildStamp: _stamp,
            )
          : CustomPaint(
              painter: const _PostcardPainter(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final ratio = _frame.aspectRatio;
                  final height = math.min(
                    440.0,
                    math.min(
                      constraints.maxHeight - 40,
                      (constraints.maxWidth - 42) / ratio,
                    ),
                  );
                  if (height <= 0) return const SizedBox.shrink();
                  return Center(child: _stamp(Size(height * ratio, height)));
                },
              ),
            ),
    ),
  );

  Widget _frameButton(StampFrame frame) {
    final selected = _frame == frame;
    final thumbnailHeight = math.min(33.0, 36 / frame.aspectRatio);
    return Semantics(
      selected: selected,
      child: TextButton(
        onPressed: _busy
            ? null
            : () => setState(() {
                if (_frame == frame) return;
                _frame = frame;
                _resetCut();
              }),
        style: TextButton.styleFrom(
          foregroundColor: stampInk,
          backgroundColor: selected ? stampLeaf : stampPaper,
          side: BorderSide(color: selected ? stampGreen : stampRule),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 34,
              child: Center(
                child: CustomPaint(
                  size: Size(
                    thumbnailHeight * frame.aspectRatio,
                    thumbnailHeight,
                  ),
                  painter: StampPreviewPainter(
                    image: null,
                    focus: const Offset(.5, .5),
                    zoom: minimumZoom,
                    frame: frame,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              frame.label.of(context),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _frameChoices() {
    final scaledLabel = MediaQuery.textScalerOf(context).scale(10);
    return SizedBox(
      height: math.max(74.0, 52 + scaledLabel * 2.5),
      child: ListView.separated(
        key: const PageStorageKey('stamp-frames'),
        scrollDirection: Axis.horizontal,
        itemCount: StampFrame.values.length,
        itemBuilder: (context, index) => SizedBox(
          width: math.max(74.0, scaledLabel * 6.2),
          child: _frameButton(StampFrame.values[index]),
        ),
        separatorBuilder: (_, _) => const SizedBox(width: 8),
      ),
    );
  }

  Widget _shutter() {
    final action = _busy || _camera.controller == null
        ? null
        : () => _openPhoto(_camera.capture, failure: StampLabel.captureError);
    return IconButton(
      onPressed: action,
      tooltip: StampLabel.takePhoto.of(context),
      style: IconButton.styleFrom(
        fixedSize: const Size.square(70),
        foregroundColor: stampGreen,
        disabledForegroundColor: const Color(0xFFA6AFC0),
        backgroundColor: const Color(0xFFE9EEE1),
        disabledBackgroundColor: const Color(0xFFECE8E0),
        side: BorderSide(
          color: action == null ? const Color(0xFFC6C4BE) : stampGreen,
        ),
      ),
      icon: _loading
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Builder(
              builder: (context) => DecoratedBox(
                decoration: BoxDecoration(
                  color: IconTheme.of(context).color,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 48),
              ),
            ),
    );
  }

  Widget _pressAction() => FilledButton(
    onPressed: _busy ? null : (_cut ? _saveStamp : _cutStamp),
    style: FilledButton.styleFrom(
      minimumSize: const Size(96, 52),
      backgroundColor: stampGreen,
      foregroundColor: stampPaper,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_saving || _press.isAnimating)
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        Flexible(
          child: Text(
            (_cut ? StampLabel.saveStamp : StampLabel.cutStamp).of(context),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    ),
  );

  Widget _sideAction(StampLabel label, Widget icon, VoidCallback action) =>
      Center(
        child: TextButton(
          onPressed: _busy ? null : action,
          style: TextButton.styleFrom(
            foregroundColor: stampInk,
            minimumSize: const Size(48, 56),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            textStyle: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(label.of(context), textAlign: TextAlign.center),
            ],
          ),
        ),
      );

  Widget _controls() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _frameChoices(),
        if (_image != null)
          Row(
            children: [
              Text(
                StampLabel.zoom.of(context),
                style: const TextStyle(fontSize: 12),
              ),
              Expanded(
                child: Slider(
                  min: minimumZoom,
                  max: maximumZoom,
                  value: _zoom,
                  semanticFormatterCallback: (value) =>
                      '${value.toStringAsFixed(1)}×',
                  onChanged: _busy
                      ? null
                      : (value) => setState(() {
                          _zoom = value;
                          _resetCut();
                        }),
                ),
              ),
              IconButton(
                tooltip: StampLabel.resetCrop.of(context),
                onPressed: _busy ? null : () => setState(_resetCrop),
                icon: const Icon(Icons.restart_alt_rounded, size: 21),
              ),
            ],
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: _sideAction(
                StampLabel.gallery,
                const CustomPaint(
                  size: Size.square(24),
                  painter: _GalleryIconPainter(),
                ),
                _pickPhoto,
              ),
            ),
            if (_image == null)
              _shutter()
            else
              Flexible(flex: 2, child: _pressAction()),
            Expanded(
              child: _image == null
                  ? const SizedBox.shrink()
                  : _sideAction(
                      StampLabel.retake,
                      const Icon(
                        Icons.refresh_rounded,
                        size: 24,
                        color: stampGreen,
                      ),
                      _retake,
                    ),
            ),
          ],
        ),
        if (_error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message.of(context),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: Color(0xFF963F32)),
              ),
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 46,
      backgroundColor: stampPaper,
      leading: const BackButton(),
      scrolledUnderElevation: 0,
    ),
    body: SafeArea(
      minimum: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 930),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 650 && constraints.maxHeight >= 230) {
                return Row(
                  children: [
                    Expanded(child: _artboard()),
                    const SizedBox(width: 16),
                    SizedBox(
                      width: 260,
                      child: SingleChildScrollView(child: _controls()),
                    ),
                  ],
                );
              }
              if (constraints.maxHeight < 460 ||
                  MediaQuery.textScalerOf(context).scale(16) > 22) {
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 292, child: _artboard()),
                      _controls(),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  Expanded(child: _artboard()),
                  _controls(),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _PostcardPainter extends CustomPainter {
  const _PostcardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sun = Offset(size.width - 32, 35);
    canvas.drawCircle(sun, 19, Paint()..color = const Color(0x70FFFFFF));
    canvas.drawCircle(sun, 11, Paint()..color = stampPeach);
    final y = size.height - 32;
    final hills = Path()
      ..moveTo(0, y + 6)
      ..quadraticBezierTo(size.width * .23, y - 43, size.width * .52, y + 4)
      ..quadraticBezierTo(size.width * .76, y + 32, size.width, y - 13)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(hills, Paint()..color = const Color(0x70ABBD9B));
  }

  @override
  bool shouldRepaint(covariant _PostcardPainter oldDelegate) => false;
}

class _GalleryIconPainter extends CustomPainter {
  const _GalleryIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outlines = Paint()
      ..color = stampGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.55
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(5, 5, 17, 16),
        const Radius.circular(4),
      ),
      outlines,
    );
    canvas.drawPath(
      Path()
        ..moveTo(2, 16)
        ..lineTo(2, 6)
        ..quadraticBezierTo(2, 2, 6, 2)
        ..lineTo(17, 2),
      outlines,
    );
    canvas.drawCircle(const Offset(16.75, 9.5), 2, Paint()..color = stampPeach);
    canvas.drawPath(
      Path()
        ..moveTo(7.5, 17)
        ..lineTo(12, 12.5)
        ..lineTo(16.5, 17)
        ..lineTo(18, 15.5)
        ..lineTo(20, 17.5),
      outlines,
    );
  }

  @override
  bool shouldRepaint(covariant _GalleryIconPainter oldDelegate) => false;
}
