import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'services/audio_service.dart';
import 'services/progress_store.dart';
import 'theme/gem_style.dart';
import 'ui/screens/glass_home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  ProgressStore.instance.load();
  AudioService.instance.startMusic();
  runApp(const DiamondDreamApp());
}

class DiamondDreamApp extends StatelessWidget {
  const DiamondDreamApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'serif',
      colorScheme: const ColorScheme.dark(
        primary: AppColors.gold,
        secondary: Color(0xFF8B5CF6),
        surface: AppColors.panel,
      ),
    );
    return MaterialApp(
      title: '钻石迷情',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: const Color(0xFF07041A),
        textTheme: base.textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      home: const GlassHomeScreen(),
    );
  }
}
