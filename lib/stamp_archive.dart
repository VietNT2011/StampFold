import 'dart:math';
import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'stamp_storage.dart';

class StampBook {
  const StampBook(this.id, this.name);

  final String id;
  final String? name;
}

class ArchivedStamp {
  const ArchivedStamp(this.id, this.createdAt);

  final String id;
  final DateTime createdAt;
}

class StampArchive {
  StampArchive(this._books, this._stamps);

  final Box<String> _books;
  final LazyBox<Uint8List> _stamps;
  final _random = Random.secure();

  static Future<StampArchive>? _opening;

  static Future<StampArchive> open() => _opening ??= _open();

  static Future<StampArchive> _open() async {
    try {
      await initializeStampStorage();
      return StampArchive(
        await Hive.openBox<String>('stamp_books'),
        await Hive.openLazyBox<Uint8List>('archived_stamps'),
      );
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  List<StampBook> get books => [
    const StampBook('default', null),
    for (final id in _books.keys.whereType<String>())
      StampBook(id, _books.get(id)!),
  ];

  Future<StampBook> createBook(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name');
    final id = _newId(DateTime.now());
    await _books.put(id, trimmed);
    return StampBook(id, trimmed);
  }

  List<ArchivedStamp> stampsIn(StampBook book) => _readStamps('${book.id}/');

  Map<DateTime, List<ArchivedStamp>> stampsByDay() {
    final days = <DateTime, List<ArchivedStamp>>{};
    for (final stamp in _readStamps('')) {
      final date = stamp.createdAt;
      final day = DateTime(date.year, date.month, date.day);
      (days[day] ??= []).add(stamp);
    }
    return days;
  }

  List<ArchivedStamp> _readStamps(String prefix) {
    final stamps = <ArchivedStamp>[];
    for (final key in _stamps.keys.whereType<String>()) {
      if (!key.startsWith(prefix)) continue;
      final stampKey = key.indexOf('/');
      final separator = key.indexOf('-', stampKey + 1);
      if (stampKey < 0 || separator < 0) continue;
      final created = int.tryParse(key.substring(stampKey + 1, separator));
      if (created == null) continue;
      stamps.add(
        ArchivedStamp(key, DateTime.fromMicrosecondsSinceEpoch(created)),
      );
    }
    return stamps..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveStamp(
    StampBook book,
    Uint8List image, {
    DateTime? createdAt,
  }) => _stamps.put('${book.id}/${_newId(createdAt ?? DateTime.now())}', image);

  Future<Uint8List?> readStamp(ArchivedStamp stamp) => _stamps.get(stamp.id);

  Future<void> removeStamp(ArchivedStamp stamp) => _stamps.delete(stamp.id);

  String _newId(DateTime time) =>
      '${time.microsecondsSinceEpoch}-${_random.nextInt(1 << 31).toRadixString(36)}';
}
