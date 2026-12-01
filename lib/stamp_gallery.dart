import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'stamp_archive.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';

class StampGridSliver extends StatelessWidget {
  const StampGridSliver({
    super.key,
    required this.archive,
    required this.stamps,
    required this.onOpen,
    this.selectionOrder,
    this.selectionFull = false,
  });

  final StampArchive archive;
  final List<ArchivedStamp> stamps;
  final ValueChanged<ArchivedStamp> onOpen;
  final Map<String, int>? selectionOrder;
  final bool selectionFull;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
    sliver: SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 205,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: stamps.length,
      itemBuilder: (context, index) {
        final stamp = stamps[index];
        final order = selectionOrder?[stamp.id];
        return Material(
          key: ValueKey(stamp.id),
          color: order == null ? const Color(0xFFF3EAD9) : stampLeaf,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: selectionFull && order == null ? null : () => onOpen(stamp),
            child: Semantics(
              selected: selectionOrder == null ? null : order != null,
              label: MaterialLocalizations.of(context)
                  .formatMediumDate(stamp.createdAt),
              image: true,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(13),
                    child: StampImage(
                      archive: archive,
                      stamp: stamp,
                      thumbnail: true,
                    ),
                  ),
                  if (order != null)
                    PositionedDirectional(
                      end: 7,
                      top: 7,
                      child: ExcludeSemantics(
                        child: CircleAvatar(
                          radius: 13,
                          backgroundColor: stampGreen,
                          foregroundColor: stampPaper,
                          child: Text(
                            '$order',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

class StampImage extends StatefulWidget {
  const StampImage({
    super.key,
    required this.archive,
    required this.stamp,
    this.thumbnail = false,
  });

  final StampArchive archive;
  final ArchivedStamp stamp;
  final bool thumbnail;

  @override
  State<StampImage> createState() => _StampImageState();
}

class _StampImageState extends State<StampImage> {
  late final _image = widget.archive.readStamp(widget.stamp);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _image,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes != null) {
        return Image.memory(
          bytes,
          cacheWidth: widget.thumbnail ? 320 : null,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => _error(context),
        );
      }
      return snapshot.connectionState == ConnectionState.done
          ? _error(context)
          : const SizedBox.shrink();
    },
  );

  Widget _error(BuildContext context) => widget.thumbnail
      ? const Icon(Icons.broken_image_outlined, color: stampGreen)
      : Text(
          StampLabel.storedStampError.of(context),
          textAlign: TextAlign.center,
        );
}
