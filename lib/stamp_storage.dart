import 'package:hive_ce_flutter/hive_ce_flutter.dart';

Future<void>? _openingStorage;

Future<void> initializeStampStorage() => _openingStorage ??= _initialize();

Future<void> _initialize() async {
  try {
    await Hive.initFlutter('stampfold');
  } catch (_) {
    _openingStorage = null;
    rethrow;
  }
}

Future<Box<String>> openStampPreferences() async {
  await initializeStampStorage();
  return Hive.openBox<String>('stamp_preferences');
}
