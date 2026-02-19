/// Test script to verify AI integration in the app
/// 
/// This script tests the complete AI integration flow including
/// providers, use cases, and the OpenRouter service.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../lib/data/providers/data_providers.dart';
import '../lib/domain/providers/domain_providers.dart';
import '../lib/presentation/providers/ai_providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🔍 Testing AI Integration...\n');
  
  // Load environment variables
  try {
    await dotenv.load(fileName: ".env");
    print('✅ Environment variables loaded');
  } catch (e) {
    print('❌ Failed to load environment variables: $e');
    return;
  }
  
  // Create provider container
  final container = ProviderContainer();
  
  try {
    // Test AI service availability
    print('\n🔍 Testing AI service availability...');
    final aiServiceAvailability = await container.read(aiServiceAvailabilityProvider.future);
    print('📊 AI service available: $aiServiceAvailability');
    
    // Test current model
    print('\n🔍 Testing current model...');
    final currentModel = await container.read(currentAiModelProvider.future);
    print('📊 Current model: $currentModel');
    
    // Test AI use cases
    print('\n🔍 Testing AI use cases...');
    final aiUseCases = container.read(aiUseCasesProvider);
    
    // Test suggestion generation
    print('\n🔍 Testing suggestion generation...');
    try {
      final suggestions = await aiUseCases.generateSuggestions.execute('Hangi araba almalıyım?');
      print('✅ Generated ${suggestions.length} suggestions:');
      for (int i = 0; i < suggestions.length; i++) {
        print('   ${i + 1}. ${suggestions[i]}');
      }
    } catch (e) {
      print('❌ Error generating suggestions: $e');
    }
    
    // Test AI providers
    print('\n🔍 Testing AI providers...');
    final aiSuggestionsNotifier = container.read(aiSuggestionsProvider.notifier);
    
    // Generate suggestions through provider
    await aiSuggestionsNotifier.generateSuggestions('Hangi telefon almalıyım?');
    
    final suggestionsState = container.read(aiSuggestionsProvider);
    if (suggestionsState.error != null) {
      print('❌ Provider error: ${suggestionsState.error}');
    } else {
      print('✅ Provider generated ${suggestionsState.suggestions.length} suggestions:');
      for (int i = 0; i < suggestionsState.suggestions.length; i++) {
        print('   ${i + 1}. ${suggestionsState.suggestions[i]}');
      }
    }
    
  } catch (e, stackTrace) {
    print('❌ Error during testing: $e');
    print('Stack trace: $stackTrace');
  } finally {
    container.dispose();
  }
  
  print('\n🏁 Test completed!');
}