import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'stamp_home.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';
import 'stamp_storage.dart';

void main() => runApp(const StampFoldApp());

class StampFoldApp extends StatefulWidget {
  const StampFoldApp({super.key});

  @override
  State<StampFoldApp> createState() => _StampFoldAppState();
}

class _StampFoldAppState extends State<StampFoldApp> {
  static const _languageKey = 'language';
  static const _locales = [
    Locale('en'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale('vi'),
  ];
  Locale? _locale;
  int _selection = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreLanguage());
  }

  Future<void> _restoreLanguage() async {
    try {
      final preferences = await openStampPreferences();
      final language = preferences.get(_languageKey);
      if (!mounted || _selection != 0) return;
      for (final locale in _locales) {
        if (locale.languageCode == language) {
          setState(() => _locale = locale);
          break;
        }
      }
    } catch (_) {
      // The device language remains available when local storage cannot open.
    }
  }

  Future<void> _selectLanguage(BuildContext context, String language) async {
    final selection = ++_selection;
    setState(() {
      _locale = language.isEmpty
          ? null
          : _locales.firstWhere((locale) => locale.languageCode == language);
    });
    try {
      final preferences = await openStampPreferences();
      await preferences.put(_languageKey, language);
    } catch (_) {
      if (!context.mounted || selection != _selection) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(StampLabel.languageSaveError.of(context))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: stampGreen);

    return MaterialApp(
      title: 'StampFold',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: _locales,
      locale: _locale,
      theme: ThemeData(
        colorScheme: colors,
        fontFamily: 'Be Vietnam Pro',
        scaffoldBackgroundColor: stampPaper,
      ),
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarBrightness: Brightness.light,
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: child!,
      ),
      home: StampHomeScreen(
        language: _locale?.languageCode ?? '',
        onLanguageChanged: _selectLanguage,
      ),
    );
  }
}
