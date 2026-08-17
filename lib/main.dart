import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final bool isFirstTime = prefs.getBool('isFirstTime') ?? true;

  runApp(MorningWeatherApp(isFirstTime: isFirstTime));
}

class MorningWeatherApp extends StatefulWidget {
  final bool isFirstTime;
  const MorningWeatherApp({super.key, required this.isFirstTime});

  static _MorningWeatherAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MorningWeatherAppState>();

  @override
  State<MorningWeatherApp> createState() => _MorningWeatherAppState();
}

class _MorningWeatherAppState extends State<MorningWeatherApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme() {
    setState(() {
      _themeMode =
      _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weather Forecast',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: widget.isFirstTime ? const SplashScreen() : const HomeScreen(),
    );
  }
}
