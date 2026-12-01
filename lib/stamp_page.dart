import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'stamp_archive.dart';
import 'stamp_gallery.dart';
import 'stamp_label.dart';
import 'stamp_page_art.dart';
import 'stamp_palette.dart';
import 'stamp_png.dart';

class StampPageScreen extends StatefulWidget {
  const StampPageScreen({
    super.key,
    required this.archive,
    required this.stamps,
    required this.initialTitle,
  });

  final StampArchive archive;
  final List<ArchivedStamp> stamps;
  final String initialTitle;

  @override
  State<StampPageScreen> createState() => _StampPageScreenState();
}

class _StampPageScreenState extends State<StampPageScreen> {
  late final _title = TextEditingController(text: widget.initialTitle);
  late List<ArchivedStamp> _selection = widget.stamps.take(4).toList();
  var _paper = StampPagePaper.ivory;
  var _layout = StampPageLayout.grid;
  List<ui.Image> _images = const [];
  bool _loading = true;
  bool _loadFailed = false;
  bool _sharing = false;
  int _imageRequest = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadImages(_selection));
  }

  @override
  void dispose() {
    _title.dispose();
    _disposeImages(_images);
    super.dispose();
  }

  void _disposeImages(List<ui.Image> images) {
    for (final image in images) {
      image.dispose();
    }
  }

  Future<void> _loadImages(List<ArchivedStamp> stamps) async {
    final request = ++_imageRequest;
    setState(() {
      _selection = stamps;
      _loading = true;
      _loadFailed = false;
    });
    final decoded = <ui.Image>[];
    try {
      for (final stamp in stamps) {
        final bytes = await widget.archive.readStamp(stamp);
        if (!mounted || request != _imageRequest) break;
        if (bytes == null) throw StateError('Missing archived stamp');
        final codec = await ui.instantiateImageCodec(bytes);
        try {
          decoded.add((await codec.getNextFrame()).image);
        } finally {
          codec.dispose();
        }
        if (!mounted || request != _imageRequest) break;
      }
      if (!mounted || request != _imageRequest) {
        _disposeImages(decoded);
        return;
      }
      final previous = _images;
      setState(() {
        _images = decoded;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _disposeImages(previous),
      );
    } catch (_) {
      _disposeImages(decoded);
      if (mounted && request == _imageRequest) {
        setState(() {
          _loading = false;
          _loadFailed = true;
        });
      }
    }
  }

  Future<void> _chooseStamps() async {
    final selection = await Navigator.of(context).push<List<ArchivedStamp>>(
      MaterialPageRoute(
        builder: (_) => _StampPagePicker(
          archive: widget.archive,
          stamps: widget.stamps,
          initialSelection: _selection,
        ),
      ),
    );
    if (mounted && selection != null) await _loadImages(selection);
  }

  StampPagePainter get _artwork => StampPagePainter(
    images: _images,
    title: _title.text,
    paper: _paper,
    layout: _layout,
  );

  Future<void> _share(BuildContext buttonContext) async {
    final anchor = buttonContext.findRenderObject() as RenderBox;
    setState(() => _sharing = true);
    try {
      final bytes = await _artwork.render();
      if (!mounted || !buttonContext.mounted || !anchor.attached) return;
      final date = DateTime.now().toIso8601String().split('T').first;
      await sharePng(
        bytes,
        'stampfold-page-$date.png',
        anchor.localToGlobal(Offset.zero) & anchor.size,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(StampLabel.pageShareError.of(context))),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Widget _preview() => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: stampRule),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1F453219),
          blurRadius: 16,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: stampPageRatio,
        child: Semantics(
          image: true,
          label: StampLabel.pagePreview.of(context),
          child: CustomPaint(painter: _artwork),
        ),
      ),
    ),
  );

  Widget _section(StampLabel label, List<Widget> choices) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label.of(context), style: Theme.of(context).textTheme.labelLarge),
      const SizedBox(height: 4),
      Wrap(spacing: 7, runSpacing: 4, children: choices),
    ],
  );

  Widget _controls() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _title,
        enabled: !_sharing,
        maxLength: 48,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          counterText: '',
          labelText: StampLabel.pageCaption.of(context),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      ),
      const SizedBox(height: 16),
      _section(StampLabel.pagePaper, [
        for (final paper in StampPagePaper.values)
          ChoiceChip(
            avatar: CircleAvatar(backgroundColor: paper.color),
            label: Text(paper.label.of(context)),
            selected: paper == _paper,
            showCheckmark: false,
            onSelected: _sharing ? null : (_) => setState(() => _paper = paper),
          ),
      ]),
      const SizedBox(height: 12),
      _section(StampLabel.pageLayout, [
        for (final layout in StampPageLayout.values)
          ChoiceChip(
            label: Text(layout.label.of(context)),
            selected: layout == _layout,
            onSelected: _sharing
                ? null
                : (_) => setState(() => _layout = layout),
          ),
      ]),
      const SizedBox(height: 14),
      OutlinedButton.icon(
        onPressed: _sharing ? null : _chooseStamps,
        icon: const Icon(Icons.collections_outlined),
        label: Text(
          '${StampLabel.pickPageStamps.of(context)} · ${_selection.length}',
        ),
      ),
      if (_loadFailed)
        Text(
          StampLabel.pageLoadError.of(context),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      if (_loading) const LinearProgressIndicator(),
      const SizedBox(height: 8),
      Builder(
        builder: (context) => FilledButton.icon(
          onPressed: _loading || _loadFailed || _sharing || _images.isEmpty
              ? null
              : () => _share(context),
          icon: _sharing
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.ios_share_rounded),
          label: Text(StampLabel.sharePage.of(context)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        StampLabel.composePage.of(context),
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      ),
      backgroundColor: stampPaper,
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = math.min(960.0, constraints.maxWidth) - 32;
          final wide = available >= 620;
          final sideWidth = math.min(available, 400.0);
          final previewHeight = wide
              ? math.max(200.0, constraints.maxHeight - 32)
              : math.max(200.0, constraints.maxHeight * .57);
          final previewWidth = wide
              ? math.min(
                  available - 328,
                  math.min(400.0, previewHeight * stampPageRatio),
                )
              : math.min(
                  sideWidth,
                  math.min(360.0, previewHeight * stampPageRatio),
                );
          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: wide ? available : math.max(0, sideWidth),
                child: wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(width: previewWidth, child: _preview()),
                          const SizedBox(width: 24),
                          Expanded(child: _controls()),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: SizedBox(
                              width: math.max(0, previewWidth),
                              child: _preview(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          _controls(),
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

class _StampPagePicker extends StatefulWidget {
  const _StampPagePicker({
    required this.archive,
    required this.stamps,
    required this.initialSelection,
  });

  final StampArchive archive;
  final List<ArchivedStamp> stamps;
  final List<ArchivedStamp> initialSelection;

  @override
  State<_StampPagePicker> createState() => _StampPagePickerState();
}

class _StampPagePickerState extends State<_StampPagePicker> {
  late final _selected = {
    for (final stamp in widget.initialSelection) stamp.id: stamp,
  };

  @override
  Widget build(BuildContext context) {
    final order = _selected.keys.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          StampLabel.pickPageStamps.of(context),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: stampPaper,
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Text(StampLabel.pageStampLimit.of(context)),
                ),
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      StampGridSliver(
                        archive: widget.archive,
                        stamps: widget.stamps,
                        selectionOrder: {
                          for (var index = 0; index < order.length; index++)
                            order[index]: index + 1,
                        },
                        selectionFull: order.length >= stampPageLimit,
                        onOpen: (stamp) => setState(() {
                          if (_selected.remove(stamp.id) == null &&
                              order.length < stampPageLimit) {
                            _selected[stamp.id] = stamp;
                          }
                        }),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: order.isEmpty
                        ? null
                        : () =>
                              Navigator.pop(context, _selected.values.toList()),
                    child: Text(
                      '${StampLabel.confirmPageStamps.of(context)} · ${order.length}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
