import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'stamp_home.dart';
import 'stamp_palette.dart';

void main() => runApp(const StampFoldApp());

class StampFoldApp extends StatelessWidget {
  const StampFoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: stampGreen);

    return MaterialApp(
      title: 'StampFold',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('en'), Locale('vi')],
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
      home: const StampHomeScreen(),
    );
  }
}
