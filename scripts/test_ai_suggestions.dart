/// Test AI suggestions functionality
import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() async {
  print('🔍 Testing AI Suggestions Functionality...\n');
  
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
  
  print('✅ API key found: ${apiKey.substring(0, 10)}...');
  
  // Test the exact prompt format used in the app
  final prompt = '''Şu karar için: "Hangi araba almalıyım?", dikkate alınması gereken 5 artı (PRO) ve 5 eksi (CON) faktör öner.

Yanıtını basit bir liste formatında ver. Her madde yeni satırda olsun ve "PRO:" veya "CON:" ile başlasın, ardından açıklama gelsin.

Örnek format:
PRO: Daha düşük aylık maliyetler
CON: Yüksek başlangıç yatırımı
PRO: Uzun vadede daha iyi değer
CON: Sınırlı esneklik

Pratik, uygulanabilir ve bu kararı gerçekten etkileyecek faktörlere odaklan. Yanıtını Türkçe ver.''';
  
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
      {'role': 'user', 'content': prompt}
    ],
    'max_tokens': 1000,
    'temperature': 0.7,
  });
  
  print('\n🔍 Testing AI suggestions generation...');
  
  try {
    final response = await http.post(
      Uri.parse(url),
      headers: headers,
      body: body,
    ).timeout(Duration(seconds: 30));
    
    print('📊 Response status: ${response.statusCode}');
    
    if (response.statusCode == 200) {
      final responseData = jsonDecode(response.body);
      final content = responseData['choices'][0]['message']['content'];
      
      print('✅ AI suggestions generated successfully!');
      print('\n📝 Generated suggestions:');
      print(content);
      
      // Parse suggestions like the app does
      final suggestions = <String>[];
      final lines = content.split('\n');
      
      for (final line in lines) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;
        
        if (trimmed.startsWith('PRO:') || trimmed.startsWith('CON:')) {
          final suggestion = trimmed.substring(4).trim();
          if (suggestion.isNotEmpty) {
            suggestions.add(suggestion);
          }
        }
      }
      
      print('\n🎯 Parsed suggestions (${suggestions.length}):');
      for (int i = 0; i < suggestions.length; i++) {
        print('   ${i + 1}. ${suggestions[i]}');
      }
      
    } else {
      print('❌ API call failed');
      print('📝 Response: ${response.body}');
    }
  } catch (e) {
    print('❌ Error: $e');
  }
  
  print('\n🏁 Test completed!');
}