/// Setup verification script for AI Decision Assistant
/// 
/// This script checks if all required dependencies and configurations
/// are properly set up for the application.

import 'dart:io';

void main() {
  print('🔍 AkılAl - Kurulum Doğrulaması\n');
  
  bool allChecksPass = true;
  
  // Check Flutter dependencies
  print('📦 Checking Flutter Dependencies...');
  allChecksPass &= checkPubspecDependencies();
  
  // Check environment files
  print('\n🔧 Checking Environment Configuration...');
  allChecksPass &= checkEnvironmentFiles();
  
  // Check Firebase configuration
  print('\n🔥 Checking Firebase Configuration...');
  allChecksPass &= checkFirebaseConfig();
  
  // Check project structure
  print('\n📁 Checking Project Structure...');
  allChecksPass &= checkProjectStructure();
  
  // Final result
  print('\n' + '='*50);
  if (allChecksPass) {
    print('✅ All checks passed! Your setup is ready.');
    print('Run "flutter run" to start the application.');
  } else {
    print('❌ Some checks failed. Please review the issues above.');
    print('Refer to README.md for detailed setup instructions.');
  }
  print('='*50);
}

bool checkPubspecDependencies() {
  final pubspecFile = File('pubspec.yaml');
  if (!pubspecFile.existsSync()) {
    print('❌ pubspec.yaml not found');
    return false;
  }
  
  final content = pubspecFile.readAsStringSync();
  final requiredDeps = [
    'flutter_riverpod',
    'firebase_core',
    'cloud_firestore',
    'firebase_auth',
    'fl_chart',
    'http',
    'equatable'
  ];
  
  bool allFound = true;
  for (final dep in requiredDeps) {
    if (content.contains(dep)) {
      print('  ✅ $dep');
    } else {
      print('  ❌ $dep - Missing');
      allFound = false;
    }
  }
  
  return allFound;
}

bool checkEnvironmentFiles() {
  final envFile = File('.env');
  final envExampleFile = File('.env.example');
  
  bool allGood = true;
  
  if (envExampleFile.existsSync()) {
    print('  ✅ .env.example exists');
  } else {
    print('  ❌ .env.example missing');
    allGood = false;
  }
  
  if (envFile.existsSync()) {
    print('  ✅ .env exists');
    
    final content = envFile.readAsStringSync();
    if (content.contains('your_openrouter_api_key_here')) {
      print('  ⚠️  .env contains placeholder values - update with real keys');
    } else {
      print('  ✅ .env appears to be configured');
    }
  } else {
    print('  ❌ .env missing - copy from .env.example and configure');
    allGood = false;
  }
  
  return allGood;
}

bool checkFirebaseConfig() {
  final androidConfig = File('android/app/google-services.json');
  final iosConfig = File('ios/Runner/GoogleService-Info.plist');
  final webConfig = File('web/firebase-config.js');
  
  bool allGood = true;
  
  if (androidConfig.existsSync()) {
    final content = androidConfig.readAsStringSync();
    if (content.contains('YOUR_PROJECT_ID')) {
      print('  ⚠️  Android config contains placeholders - update with real values');
    } else {
      print('  ✅ Android Firebase config exists');
    }
  } else {
    print('  ❌ Android Firebase config missing');
    allGood = false;
  }
  
  if (iosConfig.existsSync()) {
    final content = iosConfig.readAsStringSync();
    if (content.contains('YOUR_PROJECT_ID')) {
      print('  ⚠️  iOS config contains placeholders - update with real values');
    } else {
      print('  ✅ iOS Firebase config exists');
    }
  } else {
    print('  ❌ iOS Firebase config missing');
    allGood = false;
  }
  
  if (webConfig.existsSync()) {
    print('  ✅ Web Firebase config exists');
  } else {
    print('  ❌ Web Firebase config missing');
    allGood = false;
  }
  
  return allGood;
}

bool checkProjectStructure() {
  final requiredDirs = [
    'lib/core',
    'lib/data/models',
    'lib/data/repositories',
    'lib/data/services',
    'lib/domain/entities',
    'lib/domain/repositories',
    'lib/domain/services',
    'lib/domain/usecases',
    'lib/presentation/providers',
    'lib/presentation/screens',
    'lib/presentation/widgets',
  ];
  
  bool allGood = true;
  
  for (final dir in requiredDirs) {
    final directory = Directory(dir);
    if (directory.existsSync()) {
      print('  ✅ $dir');
    } else {
      print('  ❌ $dir - Missing');
      allGood = false;
    }
  }
  
  // Check core files
  final coreFiles = [
    'lib/core/config.dart',
    'lib/core/constants.dart',
  ];
  
  for (final file in coreFiles) {
    final fileObj = File(file);
    if (fileObj.existsSync()) {
      print('  ✅ $file');
    } else {
      print('  ❌ $file - Missing');
      allGood = false;
    }
  }
  
  return allGood;
}