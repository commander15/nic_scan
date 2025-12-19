import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/services/settings_service.dart';
import 'data/services/ocr_service.dart';
import 'data/repositories/scan_repository.dart';
import 'presentation/providers/app_provider.dart';
import 'presentation/providers/scan_provider.dart';
import 'presentation/screens/camera_screen.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  cameras = await availableCameras();
  final prefs = await SharedPreferences.getInstance();
  final settingsService = SettingsService(prefs);
  final scanRepository = ScanRepository();
  final ocrService = OCRService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider(settingsService)),
        ChangeNotifierProvider(
          create: (_) => ScanProvider(ocrService, scanRepository),
        ),
      ],
      child: const NICScanApp(),
    ),
  );
}

class NICScanApp extends StatelessWidget {
  const NICScanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NIC Scan',
      theme: ThemeData(
        brightness: Brightness.dark,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueAccent,
            foregroundColor: Colors.white,
          ),
        ),
        textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blueAccent,
          brightness: Brightness.dark,
          surface: Colors.grey[900],
        ),
        useMaterial3: true,
      ),
      home: const CameraScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
