import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pages/home.dart';
import 'services/settings.dart';

void main() {
  runApp(const GlimmerApp());
}

/// 微光
///
/// 捕捉那些还没来得及成为想法的东西
class GlimmerApp extends StatefulWidget {
  const GlimmerApp({super.key});

  @override
  State<GlimmerApp> createState() => _GlimmerAppState();
}

class _GlimmerAppState extends State<GlimmerApp> {
  late GlimmerSettings _settings;
  bool _settingsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await GlimmerSettings.load();
    setState(() {
      _settings = settings;
      _settingsLoaded = true;
    });
  }

  ThemeData _buildThemeData(
    ThemeBrightness brightness,
    GlimmerColorScheme colorScheme,
  ) {
    final themeColor = ThemeColor(brightness, colorScheme);
    final isDark = brightness == ThemeBrightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: themeColor.primary,
        brightness: isDark ? Brightness.dark : Brightness.light,
      ),
      fontFamily: 'sans-serif',
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? Colors.transparent : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: themeColor.background,
          systemNavigationBarIconBrightness: isDark
              ? Brightness.light
              : Brightness.dark,
        ),
      ),
      scaffoldBackgroundColor: themeColor.background,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_settingsLoaded) {
      return MaterialApp(
        title: '微光',
        debugShowCheckedModeBanner: false,
        theme: _buildThemeData(
          ThemeBrightness.dark,
          GlimmerColorScheme.midnight,
        ),
        home: const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      title: '微光',
      debugShowCheckedModeBanner: false,
      theme: _buildThemeData(ThemeBrightness.light, _settings.colorScheme),
      darkTheme: _buildThemeData(ThemeBrightness.dark, _settings.colorScheme),
      themeMode: _settings.brightness == ThemeBrightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      home: const GlimmerHome(),
    );
  }
}
