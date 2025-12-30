import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/picture_capture_page.dart';
import 'pages/user_data_view_page.dart';
import 'constants/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    // Check if Firebase is already initialized
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print('✅ Firebase initialized successfully');
    } else {
      print('ℹ️ Firebase already initialized');
    }
  } catch (e) {
    print('❌ Firebase initialization error: $e');
    // Continue even if Firebase fails
  }
  
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    ThemeController.instance.preset.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeController.instance.preset.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.fromPreset(ThemeController.instance.preset.value);
    return MaterialApp(
      title: 'Heartfelt',
      theme: theme,
      debugShowCheckedModeBanner: false,
      routes: {
        '/home': (_) => const HomePage(),
        '/picture-capture': (_) => const PictureCapturePage(),
        '/user-data-view': (_) => const UserDataViewPage(),
        '/theme-select': (_) => const ThemeSelectPage(),
      },
      home: const LoginPage(),
    );
  }
}

class ThemeSelectPage extends StatelessWidget {
  const ThemeSelectPage({super.key});

  @override
  Widget build(BuildContext context) {
    final presets = AppThemePreset.values;
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Theme')),
      body: ListView.builder(
        itemCount: presets.length,
        itemBuilder: (ctx, i) {
          final p = presets[i];
          final selected = ThemeController.instance.preset.value == p;
          return ListTile(
            title: Text(_label(p)),
            trailing: selected ? const Icon(Icons.check, color: Colors.green) : null,
            onTap: () {
              ThemeController.instance.setPreset(p);
              Navigator.pop(context);
            },
          );
        },
      ),
    );
  }

  String _label(AppThemePreset p) {
    switch (p) {
      case AppThemePreset.purple:
        return 'Purple (Sign Up)';
      case AppThemePreset.green:
        return 'Green';
      case AppThemePreset.blue:
        return 'Blue';
      case AppThemePreset.orange:
        return 'Orange';
    }
  }
}

// Removed default counter home page and replaced with LoginPage as the app home.
