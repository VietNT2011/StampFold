import 'package:material_ui/material_ui.dart';

void main() => runApp(const StampFoldApp());

class StampFoldApp extends StatelessWidget {
  const StampFoldApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.fromSeed(seedColor: const Color(0xFF47634D));

    return MaterialApp(
      title: 'StampFold',
      theme: ThemeData(
        colorScheme: colors,
        scaffoldBackgroundColor: const Color(0xFFFAF7EF),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFAF7EF),
          centerTitle: false,
        ),
      ),
      home: const _AlbumScreen(),
    );
  }
}

class _AlbumScreen extends StatelessWidget {
  const _AlbumScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('StampFold')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.photo_album_outlined,
                  size: 44,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Your album is empty.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
