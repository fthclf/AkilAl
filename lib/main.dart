import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/logging/app_logger.dart';
import 'presentation/providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize logging
  AppLogger.info('Application starting', category: LogCategory.ui);
  
  // Load environment variables
  try {
    await dotenv.load(fileName: ".env");
    AppLogger.info('Environment variables loaded successfully', category: LogCategory.ui);
  } catch (e, stackTrace) {
    AppLogger.error(
      'Failed to load environment variables',
      category: LogCategory.error,
      exception: e,
      stackTrace: stackTrace,
    );
  }
  
  // Initialize Firebase
  try {
    await Firebase.initializeApp();
    AppLogger.info('Firebase initialized successfully', category: LogCategory.ui);
  } catch (e, stackTrace) {
    AppLogger.error(
      'Failed to initialize Firebase',
      category: LogCategory.error,
      exception: e,
      stackTrace: stackTrace,
    );
  }
  
  runApp(
    const ProviderScope(
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    
    AppLogger.info('Building MyApp widget', category: LogCategory.ui);
    
    return MaterialApp.router(
      title: 'AkılAl - AI Karar Asistanı',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}

