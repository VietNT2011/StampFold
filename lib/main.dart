import 'package:material_ui/material_ui.dart';

import 'stamp_editor.dart';

void main() => runApp(const StampFoldApp());

class StampFoldApp extends StatelessWidget {
  const StampFoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xFF47634D));

    return MaterialApp(
      title: 'StampFold',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('vi')],
      theme: ThemeData(
        colorScheme: colors,
        fontFamily: 'Be Vietnam Pro',
        scaffoldBackgroundColor: const Color(0xFFFAF7EF),
        appBarTheme: const AppBarThemeData(
          backgroundColor: Color(0xFFFAF7EF),
          centerTitle: false,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const StampEditorScreen(),
    );
  }
}
