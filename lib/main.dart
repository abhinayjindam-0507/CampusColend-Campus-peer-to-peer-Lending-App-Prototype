import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'constants/palette.dart';
import 'screens/splash_screen.dart';
import 'services/api_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.initialize();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const CampusColendApp());
}

class CampusColendApp extends StatelessWidget {
  const CampusColendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusColend',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppPalette.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppPalette.primaryIndigo,
          primary: AppPalette.primaryIndigo,
          secondary: AppPalette.trustEmerald,
          surface: AppPalette.surfaceWhite,
        ),
      ),
      home: const BrandSplashScreen(),
    );
  }
}
