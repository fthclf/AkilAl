/// Test script to verify OpenRouter API integration
/// 
/// This script tests the OpenRouter service directly to verify
/// that the API key is working and the service is properly configured.

import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../lib/data/services/openrouter_service.dart';
import '../lib/core/config.dart';

void main() async {
  print('🔍 Testing OpenRouter API Integration...\n');
  
  // Load environment variables
  try {
    await dotenv.load(fileName: ".env");
    print('✅ Environment variables loaded successfully');
  } catch (e) {
    print('❌ Failed to load environment variables: $e');
    exit(1);
  }
  
  // Check API key
  final apiKey = AppConfig.openRouterApiKey;
  if (apiKey.isEmpty) {
    print('❌ OpenRouter API key is empty');
    exit(1);
  }
  
  print('✅ OpenRouter API key found: ${apiKey.substring(0, 10)}...');
  
  // Create service instance
  final service = OpenRouterService();
  
  // Test service availability
  print('\n🔍 Testing service availability...');
  try {
    final isAvailable = await service.isAvailable();
    if (isAvailable) {
      print('✅ OpenRouter service is available');
    } else {
      print('❌ OpenRouter service is not available');
    }
  } catch (e) {
    print('❌ Error checking service availability: $e');
  }
  
  // Test current model
  print('\n🔍 Testing current model...');
  try {
    final currentModel = await service.getCurrentModel();
    print('✅ Current model: $currentModel');
  } catch (e) {
    print('❌ Error getting current model: $e');
  }
  
  // Test suggestion generation
  print('\n🔍 Testing suggestion generation...');
  try {
    final suggestions = await service.generateSuggestions('Hangi araba almalıyım?');
    if (suggestions.isNotEmpty) {
      print('✅ Generated ${suggestions.length} suggestions:');
      for (int i = 0; i < suggestions.length; i++) {
        print('   ${i + 1}. ${suggestions[i]}');
      }
    } else {
      print('❌ No suggestions generated');
    }
  } catch (e) {
    print('❌ Error generating suggestions: $e');
  }
  
  print('\n🏁 Test completed!');
  service.dispose();
}