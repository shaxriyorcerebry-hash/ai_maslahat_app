import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'src/ai_state.dart';
import 'src/l10n.dart';
import 'src/screens/ai_screen.dart';
import 'src/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF071530),
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const AiMaslahatApp());
}

/// The app has exactly one screen: the AI advisor, open from launch.
class AiMaslahatApp extends StatefulWidget {
  const AiMaslahatApp({super.key});

  @override
  State<AiMaslahatApp> createState() => _AiMaslahatAppState();
}

class _AiMaslahatAppState extends State<AiMaslahatApp> {
  final AiState _state = AiState();

  @override
  void initState() {
    super.initState();
    // Bring the voice session up in the background so the orb is live by the
    // time the user reaches for it. Failure is silent — typing still works.
    _state.initLive();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: const Tr(Lang.uz).appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: AppColors.aiGradient.last,
      ),
      home: AnimatedBuilder(
        animation: _state,
        builder: (context, _) => AiScreen(state: _state),
      ),
    );
  }
}
