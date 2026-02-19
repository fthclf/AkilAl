/// Test script to find working free models
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('🔍 Testing Free OpenRouter Models...\n');
  
  // Read API key from .env file
  final envFile = File('.env');
  if (!envFile.existsSync()) {
    print('❌ .env file not found');
    exit(1);
  }
  
  final envContent = await envFile.readAsString();
  final lines = envContent.split('\n');
  String? apiKey;
  
  for (final line in lines) {
    if (line.startsWith('OPENROUTER_API_KEY=')) {
      apiKey = line.substring('OPENROUTER_API_KEY='.length).trim();
      break;
    }
  }
  
  if (apiKey == null || apiKey.isEmpty) {
    print('❌ OpenRouter API key not found');
    exit(1);
  }
  
  // List of free models to test
  final freeModels = [
    'stepfun/step-3.5-flash:free',
    'arcee-ai/trinity-large-preview:free',
    'liquid/lfm-2.5-1.2b-instruct:free',
    'allenai/molmo-2-8b:free',
    'nvidia/nemotron-nano-9b-v2:free',
    'openai/gpt-oss-20b:free',
    'z-ai/glm-4.5-air:free',
    'qwen/qwen3-coder:free',
    'google/gemma-3-4b-it:free',
    'google/gemma-3-12b-it:free',
    'google/gemma-3-27b-it:free',
    'mistralai/mistral-small-3.1-24b-instruct:free',
    'nousresearch/hermes-3-llama-3.1-405b:free',
  ];
  
  final workingModels = <String>[];
  final failedModels = <String>[];
  
  for (final model in freeModels) {
    print('🔍 Testing model: $model');
    
    final success = await testModel(apiKey, model);
    if (success) {
      workingModels.add(model);
      print('✅ $model - WORKING');
    } else {
      failedModels.add(model);
      print('❌ $model - FAILED');
    }
    
    // Wait between requests to avoid rate limiting
    await Future.delayed(Duration(seconds: 2));
  }
  
  print('\n📊 Test Results:');
  print('✅ Working models (${workingModels.length}):');
  for (final model in workingModels) {
    print('   - $model');
  }
  
  print('\n❌ Failed models (${failedModels.length}):');
  for (final model in failedModels) {
    print('   - $model');
  }
  
  if (workingModels.isNotEmpty) {
    print('\n🎯 Recommended configuration:');
    print('Primary model: ${workingModels.first}');
    if (workingModels.length > 1) {
      print('Fallback model: ${workingModels[1]}');
    }
  }
  
  print('\n🏁 Test completed!');
}

Future<bool> testModel(String apiKey, String model) async {
  try {
    final url = 'https://openrouter.ai/api/v1/chat/completions';
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $apiKey',
      'HTTP-Referer': 'https://github.com/your-repo/ai-decision-assistant',
      'X-Title': 'AI Decision Assistant',
    };
    
    final body = jsonEncode({
      'model': model,
      'messages': [
        {'role': 'user', 'content': 'Test'}
      ],
      'max_tokens': 5,
      'temperature': 0.7,
    });
    
    final response = await http.post(
      Uri.parse(url),
      headers: headers,
      body: body,
    ).timeout(Duration(seconds: 15));
    
    return response.statusCode == 200;
  } catch (e) {
    return false;
  }
}