import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'engine/bookworm_engine.dart';
import 'screens/game_screen.dart';
import 'services/dictionary_service.dart';
import 'services/storage_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarBrightness: Brightness.light,
      statusBarIconBrightness: Brightness.dark,
      statusBarColor: Colors.transparent,
    ),
  );
  runApp(const BookwormApp());
}

class BookwormApp extends StatefulWidget {
  const BookwormApp({super.key});

  @override
  State<BookwormApp> createState() => _BookwormAppState();
}

class _BookwormAppState extends State<BookwormApp> {
  final DictionaryService _dictionary = DictionaryService();
  final StorageService _storage = StorageService();
  late final BookwormEngine _engine;
  bool _ready = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _engine = BookwormEngine(dictionary: _dictionary, storage: _storage);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      await _dictionary.load();
      await _engine.initialize();
      if (mounted) {
        setState(() => _ready = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadError = e.toString());
      }
    }
  }

  @override
  void dispose() {
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bookmaxx',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _loadError != null
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Could not start game: $_loadError',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          : !_ready
              ? const _SplashView()
              : GameScreen(engine: _engine),
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: const Text(
                'B',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bookmaxx',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
