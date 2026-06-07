// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'utils/app_localizations.dart';

const supabaseUrl     = 'https://eftvusmdlahhnvscaupi.supabase.co';
const supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVmdHZ1c21kbGFoaG52c2NhdXBpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzg3MzIzNjYsImV4cCI6MjA5NDMwODM2Nn0.n2kPZk_7XiJ9LnG_tz7m5YUNEhH_R-XRQFRu7oyWX_c';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const SpotCafeApp());
}

class SpotCafeApp extends StatelessWidget {
  const SpotCafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, ThemeMode currentMode, __) {
        return ValueListenableBuilder<Locale>(
          valueListenable: localeNotifier,
          builder: (_, Locale locale, __) {
            return MaterialApp(
              title: 'SpotCafe',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: currentMode,
              locale: locale,
              home: const HomeScreen(),
            );
          },
        );
      },
    );
  }
}
