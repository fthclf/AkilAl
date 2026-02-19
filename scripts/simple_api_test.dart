/// Simple test to verify OpenRouter API key is working
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('🔍 Testing OpenRouter API Key...\n');
  
  // Read API key from .env file manually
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
    print('❌ OpenRouter API key not found in .env file');
    exit(1);
  }
  
  print('✅ API key found: ${apiKey.substring(0, 10)}...');
  
  // Test API call
  final url = 'https://openrouter.ai/api/v1/chat/completions';
  final headers = {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $apiKey',
    'HTTP-Referer': 'https://github.com/your-repo/ai-decision-assistant',
    'X-Title': 'AI Decision Assistant',
  };
  
  final body = jsonEncode({
    'model': 'stepfun/step-3.5-flash:free',
    'messages': [
      {'role': 'user', 'content': 'Hangi araba almalıyım konusunda 3 faktör öner'}
    ],
    'max_tokens': 100,
    'temperature': 0.7,
  });
  
  print('\n🔍 Making test API call...');
  
  try {
    final response = await http.post(
      Uri.parse(url),
      headers: headers,
      body: body,
    ).timeout(Duration(seconds: 30));
    
    print('📊 Response status: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      print('✅ API call successful!');
      print('📝 Response: ${responseData}');
    } else {
      print('❌ API call failed');
      print('📝 Response body: ${response.body}');
    }
  } catch (e) {
    print('❌ Error making API call: $e');
  }
  
  print('\n🏁 Test completed!');
}