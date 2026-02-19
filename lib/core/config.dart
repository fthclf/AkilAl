/// Core configuration for the AI Decision Assistant application
/// 
/// This file contains environment variables and configuration constants
/// used throughout the application.
library;

import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  // OpenRouter API Configuration
  static String get openRouterApiKey => dotenv.env['OPENROUTER_API_KEY'] ?? '';
  
  static const String openRouterBaseUrl = 'https://openrouter.ai/api/v1/chat/completions';
  
  // AI Model Configuration (Free versions - tested and working)
  static const String primaryAiModel = 'stepfun/step-3.5-flash:free';
  static const String fallbackAiModel = 'google/gemma-3-27b-it:free';
  
  // Additional fallback models for better reliability
  static const List<String> additionalFallbackModels = [
    'arcee-ai/trinity-large-preview:free',
    'google/gemma-3-12b-it:free',
    'nvidia/nemotron-nano-9b-v2:free',
    'z-ai/glm-4.5-air:free',
    'google/gemma-3-4b-it:free',
    'liquid/lfm-2.5-1.2b-instruct:free',
  ];
  
  // Firebase Configuration
  static String get firebaseApiKey => dotenv.env['FIREBASE_API_KEY'] ?? '';
  static String get firebaseAppId => dotenv.env['FIREBASE_APP_ID'] ?? '';
  static String get firebaseProjectId => dotenv.env['FIREBASE_PROJECT_ID'] ?? '';
  static String get firebaseMessagingSenderId => dotenv.env['FIREBASE_MESSAGING_SENDER_ID'] ?? '';
  
  // Application Configuration
  static const String appName = 'AkılAl';
  static const String appVersion = '1.0.0';
  
  // Validation Constants
  static const int minFactorWeight = 1;
  static const int maxFactorWeight = 5;
  static const int positiveImpact = 1;
  static const int negativeImpact = -1;
  
  // AI Configuration
  static const int aiRequestTimeout = 30; // seconds
  static const int maxRetryAttempts = 3;
  static const double aiTemperature = 0.7;
  static const int maxTokens = 1000;
  
  // Validation Methods
  static bool isValidWeight(int weight) {
    return weight >= minFactorWeight && weight <= maxFactorWeight;
  }
  
  static bool isValidImpact(int impact) {
    return impact == positiveImpact || impact == negativeImpact;
  }
  
  static bool isValidTitle(String title) {
    return title.trim().isNotEmpty;
  }
  
  static bool isValidDescription(String description) {
    return description.trim().isNotEmpty;
  }
}