import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'stamp_archive.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';

String stampBookTitle(BuildContext context, StampBook book) =>
    book.name ?? StampLabel.defaultBook.of(context);

class StampBooksScreen extends StatefulWidget {
  const StampBooksScreen({super.key});

  @override
  State<StampBooksScreen> createState() => _StampBooksScreenState();
}

class _StampBooksScreenState extends State<StampBooksScreen> {
  late Future<StampArchive> _opening = StampArchive.open();

  Future<void> _newBook(StampArchive archive) async {
    try {
      final book = await _promptForBook(context, archive);
      if (!mounted || book == null) return;
      await _openBook(archive, book);
    } catch (_) {
      if (mounted) _showArchiveError(context, StampLabel.archiveError);
    }
  }

  Future<void> _openBook(StampArchive archive, StampBook book) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StampBookScreen(archive: archive, book: book),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<StampArchive>(
    future: _opening,
    builder: (context, snapshot) {
      final archive = snapshot.data;
      return Scaffold(
        appBar: _bookBar(
          StampLabel.stampBooks.of(context),
          actions: [
            IconButton(
              tooltip: StampLabel.newBook.of(context),
              icon: const Icon(Icons.add_rounded),
              onPressed: archive == null ? null : () => _newBook(archive),
            ),
          ],
        ),
        body: archive == null
            ? _ArchiveStatus(
                failed: snapshot.hasError,
                retry: () => setState(() => _opening = StampArchive.open()),
              )
            : SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: archive.books.length,
                      itemBuilder: (context, index) {
                        final book = archive.books[index];
                        return _BookTile(
                          archive: archive,
                          book: book,
                          onTap: () => _openBook(archive, book),
                        );
                      },
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                    ),
                  ),
                ),
              ),
      );
    },
  );
}

class StampBookScreen extends StatefulWidget {
  const StampBookScreen({super.key, required this.archive, required this.book});

  final StampArchive archive;
  final StampBook book;

  @override
  State<StampBookScreen> createState() => _StampBookScreenState();
}

class _StampBookScreenState extends State<StampBookScreen> {
  Future<void> _openStamp(ArchivedStamp stamp) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ArchivedStampScreen(archive: widget.archive, stamp: stamp),
      ),
    );
    if (mounted && changed == true) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final stamps = widget.archive.stampsIn(widget.book);
    return Scaffold(
      appBar: _bookBar(stampBookTitle(context, widget.book)),
      body: SafeArea(
        top: false,
        child: stamps.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    StampLabel.emptyBook.of(context),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: stampInk, fontSize: 14),
                  ),
                ),
              )
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: CustomScrollView(
                    slivers: [
                      StampGridSliver(
                        archive: widget.archive,
                        stamps: stamps,
                        onOpen: _openStamp,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

class StampGridSliver extends StatelessWidget {
  const StampGridSliver({
    super.key,
    required this.archive,
    required this.stamps,
    required this.onOpen,
  });

  final StampArchive archive;
  final List<ArchivedStamp> stamps;
  final ValueChanged<ArchivedStamp> onOpen;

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
        return Material(
          key: ValueKey(stamp.id),
          color: const Color(0xFFF3EAD9),
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onOpen(stamp),
            child: Semantics(
              label: MaterialLocalizations.of(context)
                  .formatMediumDate(stamp.createdAt),
              image: true,
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: _StampImage(
                  archive: archive,
                  stamp: stamp,
                  thumbnail: true,
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class ArchivedStampScreen extends StatefulWidget {
  const ArchivedStampScreen({
    super.key,
    required this.archive,
    required this.stamp,
  });

  final StampArchive archive;
  final ArchivedStamp stamp;

  @override
  State<ArchivedStampScreen> createState() => _ArchivedStampScreenState();
}

class _ArchivedStampScreenState extends State<ArchivedStampScreen> {
  bool _deleting = false;
  bool _sharing = false;

  Future<void> _share(BuildContext buttonContext) async {
    setState(() => _sharing = true);
    try {
      final bytes = await widget.archive.readStamp(widget.stamp);
      if (!mounted || !buttonContext.mounted) return;
      if (bytes == null) throw StateError('Missing stamp image');
      final anchor = buttonContext.findRenderObject() as RenderBox;
      final date = widget.stamp.createdAt.toIso8601String().split('T').first;
      final name = 'stampfold-$date.png';
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(bytes, mimeType: 'image/png', name: name)],
          fileNameOverrides: [name],
          sharePositionOrigin: anchor.localToGlobal(Offset.zero) & anchor.size,
        ),
      );
    } catch (_) {
      if (mounted) _showArchiveError(context, StampLabel.shareStampError);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(StampLabel.deletePrompt.of(context)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(StampLabel.cancel.of(context)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(StampLabel.deleteStamp.of(context)),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() => _deleting = true);
    try {
      await widget.archive.removeStamp(widget.stamp);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      _showArchiveError(context, StampLabel.deleteError);
      setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: _bookBar(
      MaterialLocalizations.of(context)
          .formatMediumDate(widget.stamp.createdAt),
      actions: [
        Builder(
          builder: (context) => IconButton(
            tooltip: StampLabel.shareStamp.of(context),
            onPressed: _sharing || _deleting ? null : () => _share(context),
            icon: const Icon(Icons.ios_share_rounded),
          ),
        ),
        IconButton(
          tooltip: StampLabel.deleteStamp.of(context),
          onPressed: _deleting || _sharing ? null : _delete,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: InteractiveViewer(
              child: _StampImage(archive: widget.archive, stamp: widget.stamp),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<StampBook?> chooseStampBook(
  BuildContext context,
  StampArchive archive,
) => showModalBottomSheet<StampBook>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  constraints: const BoxConstraints(maxWidth: 540),
  builder: (context) => SafeArea(
    child: FractionallySizedBox(
      heightFactor: .68,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              StampLabel.saveToBook.of(context),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                children: [
                  for (final book in archive.books)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _BookTile(
                        archive: archive,
                        book: book,
                        onTap: () => Navigator.pop(context, book),
                      ),
                    ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () async {
                try {
                  final book = await _promptForBook(context, archive);
                  if (context.mounted && book != null) {
                    Navigator.pop(context, book);
                  }
                } catch (_) {
                  if (context.mounted) {
                    _showArchiveError(context, StampLabel.archiveError);
                  }
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: Text(StampLabel.newBook.of(context)),
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<StampBook?> _promptForBook(
  BuildContext context,
  StampArchive archive,
) async {
  var name = '';
  final submitted = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(StampLabel.newBook.of(context)),
        scrollable: true,
        content: TextField(
          autofocus: true,
          maxLength: 40,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: StampLabel.bookName.of(context),
          ),
          onChanged: (value) => setDialogState(() => name = value.trim()),
          onSubmitted: (value) {
            if (name.isNotEmpty) Navigator.pop(context, name);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(StampLabel.cancel.of(context)),
          ),
          FilledButton(
            onPressed: name.isEmpty ? null : () => Navigator.pop(context, name),
            child: Text(StampLabel.createBook.of(context)),
          ),
        ],
      ),
    ),
  );
  return submitted == null ? null : await archive.createBook(submitted);
}

AppBar _bookBar(String title, {List<Widget>? actions}) => AppBar(
  title: Text(title, overflow: TextOverflow.ellipsis),
  titleTextStyle: const TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    fontFamily: 'Be Vietnam Pro',
    color: stampInk,
  ),
  backgroundColor: stampPaper,
  scrolledUnderElevation: 0,
  actions: actions,
);

void _showArchiveError(BuildContext context, StampLabel message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message.of(context))));

class _ArchiveStatus extends StatelessWidget {
  const _ArchiveStatus({required this.failed, required this.retry});

  final bool failed;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
    child: failed
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                StampLabel.archiveError.of(context),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: retry,
                child: Text(StampLabel.tryAgain.of(context)),
              ),
            ],
          )
        : const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
  );
}

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.archive,
    required this.book,
    required this.onTap,
  });

  final StampArchive archive;
  final StampBook book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final recent = archive.stampsIn(book).firstOrNull;
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      tileColor: stampLeaf,
      leading: SizedBox.square(
        dimension: 42,
        child: recent == null
            ? const Icon(Icons.book_outlined, color: stampGreen, size: 24)
            : _StampImage(
                key: ValueKey(recent.id),
                archive: archive,
                stamp: recent,
                thumbnail: true,
              ),
      ),
      title: Text(
        stampBookTitle(context, book),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
    );
  }
}

class _StampImage extends StatefulWidget {
  const _StampImage({
    super.key,
    required this.archive,
    required this.stamp,
    this.thumbnail = false,
  });

  final StampArchive archive;
  final ArchivedStamp stamp;
  final bool thumbnail;

  @override
  State<_StampImage> createState() => _StampImageState();
}

class _StampImageState extends State<_StampImage> {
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
