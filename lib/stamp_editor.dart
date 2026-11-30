import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'stamp_preview.dart';

const _ink = Color(0xFF223D31);
const _board = Color(0xFFDEE6D8);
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
  String? _error;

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
          setState(() => _error = 'Ảnh quá lớn. Hãy chọn ảnh tối đa 24 MB.');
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
        setState(
          () => _error = 'Không mở được ảnh. Hãy thử một tệp JPG hoặc PNG.',
        );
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
      color: _board,
      border: Border.all(color: const Color(0xFFC9D4C5)),
      borderRadius: BorderRadius.circular(22),
    ),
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
                ? 'Khung tem trống'
                : 'Tem xem trước từ ảnh đã chọn',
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
                                color: _ink,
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
  );

  Widget _introduction() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'Tạo tem ảnh',
        style: TextStyle(
          fontFamily: 'serif',
          fontSize: 36,
          height: 1.16,
          letterSpacing: -1.1,
          color: _ink,
        ),
      ),
      const SizedBox(height: 6),
      Text(
        _image == null
            ? 'Chọn ảnh JPG hoặc PNG từ máy.'
            : 'Kéo ảnh trong khung để căn lại.',
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _loading
            ? null
            : () => _openPhoto(
                () => _picker.pickImage(
                  source: ImageSource.gallery,
                  requestFullMetadata: false,
                ),
              ),
        icon: const Icon(Icons.add_photo_alternate_outlined, size: 19),
        label: Text(
          _loading
              ? 'Đang mở ảnh…'
              : _image == null
              ? 'Tạo tem'
              : 'Đổi ảnh',
        ),
      ),
      if (_error case final error?)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: const TextStyle(color: Color(0xFF963E2A)),
            ),
          ),
        ),
    ],
  );

  Widget _controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'Khung tem',
        style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
      ),
      const SizedBox(height: 7),
      SegmentedButton<StampFrame>(
        segments: const [
          ButtonSegment(
            value: StampFrame.portrait,
            label: Text('Dọc'),
            icon: Icon(Icons.crop_portrait, size: 17),
          ),
          ButtonSegment(
            value: StampFrame.square,
            label: Text('Vuông'),
            icon: Icon(Icons.crop_square, size: 17),
          ),
        ],
        showSelectedIcon: false,
        selected: {_frame},
        onSelectionChanged: (selection) =>
            setState(() => _frame = selection.single),
      ),
      if (_image != null)
        Row(
          children: [
            const Text('Zoom'),
            Expanded(
              child: Slider(
                min: minimumZoom,
                max: maximumZoom,
                value: _zoom,
                semanticFormatterCallback: (value) =>
                    '${value.toStringAsFixed(1)} lần',
                onChanged: (value) => setState(() => _zoom = value),
              ),
            ),
            IconButton(
              tooltip: 'Đặt lại vùng cắt',
              onPressed: () => setState(() {
                _focus = const Offset(.5, .5);
                _zoom = minimumZoom;
              }),
              icon: const Icon(Icons.replay, size: 20),
            ),
          ],
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Row(
        children: [
          Icon(Icons.local_post_office_outlined, color: _ink, size: 23),
          SizedBox(width: 8),
          Text(
            'StampFold',
            style: TextStyle(fontWeight: FontWeight.w700, color: _ink),
          ),
        ],
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Color(0xFFD9DED0)),
      ),
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 720;
          final panel = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _introduction(),
              SizedBox(height: wide ? 32 : 12),
              _controls(),
            ],
          );
          if (!wide &&
              constraints.maxHeight >= 460 &&
              MediaQuery.textScalerOf(context).scale(16) <= 20) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  panel,
                  const SizedBox(height: 16),
                  Expanded(child: _artboard()),
                ],
              ),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1080),
              child: SingleChildScrollView(
                padding: EdgeInsets.all(wide ? 28 : 16),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: (constraints.maxHeight - 56)
                                  .clamp(220.0, 510.0)
                                  .toDouble(),
                              child: _artboard(),
                            ),
                          ),
                          const SizedBox(width: 36),
                          SizedBox(width: 255, child: panel),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          panel,
                          const SizedBox(height: 16),
                          SizedBox(height: 280, child: _artboard()),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    ),
  );
}
