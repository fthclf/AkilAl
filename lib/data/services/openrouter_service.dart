/// OpenRouter AI service implementation
/// 
/// This service provides AI-powered decision assistance through the OpenRouter API.
/// It implements the AIService interface with proper error handling and fallback mechanisms.
library;

import 'package:http/http.dart' as http;

import '../../core/config.dart';
import '../../core/network/network_error_handler.dart';
import '../../core/network/offline_cache_manager.dart';
import '../../domain/entities/decision.dart';
import '../../domain/services/ai_service.dart';
import '../models/openrouter_models.dart';

/// Implementation of AIService using the OpenRouter API
/// 
/// This service integrates with OpenRouter's chat completions API to provide
/// AI-powered suggestions, explanations, and issue detection for decisions.
/// Includes fallback mechanism between primary and secondary AI models.
class OpenRouterService implements AIService {
  final http.Client _httpClient;
  final NetworkErrorHandler _networkHandler;
  final OfflineCacheManager _cacheManager;
  final String _apiKey;
  final String _baseUrl;
  final String _primaryModel;
  final String _fallbackModel;
  final Duration _timeout;

  /// Creates an OpenRouter service instance
  /// 
  /// [httpClient] - HTTP client for making requests (injectable for testing)
  /// [networkHandler] - Network error handler for retry logic
  /// [cacheManager] - Offline cache manager for caching responses
  /// [apiKey] - OpenRouter API key from environment variables
  /// [baseUrl] - OpenRouter API base URL
  /// [primaryModel] - Primary AI model to use (Llama 3.3 70B)
  /// [fallbackModel] - Fallback AI model (Llama 3.1 8B)
  /// [timeout] - Request timeout duration
  OpenRouterService({
    http.Client? httpClient,
    NetworkErrorHandler? networkHandler,
    OfflineCacheManager? cacheManager,
    String? apiKey,
    String? baseUrl,
    String? primaryModel,
    String? fallbackModel,
    Duration? timeout,
  })  : _httpClient = httpClient ?? http.Client(),
        _networkHandler = networkHandler ?? NetworkErrorHandler(),
        _cacheManager = cacheManager ?? OfflineCacheManager(),
        _apiKey = apiKey ?? AppConfig.openRouterApiKey,
        _baseUrl = baseUrl ?? AppConfig.openRouterBaseUrl,
        _primaryModel = primaryModel ?? AppConfig.primaryAiModel,
        _fallbackModel = fallbackModel ?? AppConfig.fallbackAiModel,
        _timeout = timeout ?? Duration(seconds: AppConfig.aiRequestTimeout);

  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async {
    if (decisionTitle.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }

    // Try to get cached response first
    final cacheKey = 'suggestions_${decisionTitle.hashCode}';
    final cachedResponse = await _cacheManager.getCachedAIResponse(
      cacheKey,
      maxAge: const Duration(hours: 24),
    );
    
    if (cachedResponse != null) {
      return _parseSuggestions(cachedResponse);
    }

    final prompt = _buildSuggestionsPrompt(decisionTitle);
    
    try {
      // Direct API call without network handler for better debugging
      final response = await _makeRequest(prompt);
      
      // Cache the response for offline access
      await _cacheManager.cacheAIResponse(cacheKey, response);
      
      return _parseSuggestions(response);
    } catch (e) {
      // If we have a cached response, use it even if expired
      final expiredCache = await _cacheManager.getCachedAIResponse(cacheKey);
      if (expiredCache != null) {
        return _parseSuggestions(expiredCache);
      }
      
      throw Exception('AI önerileri oluşturulamadı: ${e.toString()}');
    }
  }

  @override
  Future<String> explainDecision(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Geçersiz karar: $validationError');
    }

    if (decision.options.isEmpty) {
      return 'Bu kararın analiz edilecek seçeneği yok. Açıklama almak için faktörlü seçenekler ekleyin.';
    }

    // Try to get cached response first
    final cacheKey = 'explanation_${decision.id}_${decision.updatedAt.millisecondsSinceEpoch}';
    final cachedResponse = await _cacheManager.getCachedAIResponse(
      cacheKey,
      maxAge: const Duration(hours: 6),
    );
    
    if (cachedResponse != null) {
      return cachedResponse.trim();
    }

    final prompt = _buildExplanationPrompt(decision);
    
    try {
      final response = await _networkHandler.executeWithRetry(
        request: () => _makeRequest(prompt),
        maxRetries: AppConfig.maxRetryAttempts,
      );
      
      // Cache the response for offline access
      await _cacheManager.cacheAIResponse(cacheKey, response);
      
      return response.trim();
    } on NetworkException catch (e) {
      // If we have a cached response, use it even if expired
      final expiredCache = await _cacheManager.getCachedAIResponse(cacheKey);
      if (expiredCache != null) {
        return expiredCache.trim();
      }
      
      throw Exception('Açıklama oluşturulamadı: ${e.userFriendlyMessage}');
    }
  }

  @override
  Future<List<String>> detectIssues(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }

    if (decision.options.isEmpty || 
        decision.options.every((option) => option.factors.isEmpty)) {
      return []; // No issues if no factors to analyze
    }

    // Try to get cached response first
    final cacheKey = 'issues_${decision.id}_${decision.updatedAt.millisecondsSinceEpoch}';
    final cachedResponse = await _cacheManager.getCachedAIResponse(
      cacheKey,
      maxAge: const Duration(hours: 6),
    );
    
    if (cachedResponse != null) {
      return _parseIssues(cachedResponse);
    }

    final prompt = _buildIssueDetectionPrompt(decision);
    
    try {
      final response = await _networkHandler.executeWithRetry(
        request: () => _makeRequest(prompt),
        maxRetries: AppConfig.maxRetryAttempts,
      );
      
      // Cache the response for offline access
      await _cacheManager.cacheAIResponse(cacheKey, response);
      
      return _parseIssues(response);
    } on NetworkException catch (e) {
      // If we have a cached response, use it even if expired
      final expiredCache = await _cacheManager.getCachedAIResponse(cacheKey);
      if (expiredCache != null) {
        return _parseIssues(expiredCache);
      }
      
      throw Exception('Failed to detect issues: ${e.userFriendlyMessage}');
    }
  }

  @override
  Future<bool> isAvailable() async {
    try {
      // Check network connectivity first
      final isConnected = await _networkHandler.isConnected();
      if (!isConnected) {
        return false;
      }

      // Try all available models to see if any is working
      final modelsToTry = [
        _primaryModel,
        _fallbackModel,
        ...AppConfig.additionalFallbackModels,
      ];

      for (final model in modelsToTry) {
        try {
          final testRequest = OpenRouterRequest(
            model: model,
            messages: [ChatMessage.user('Test')],
            maxTokens: 1,
          );

          final response = await _sendRequest(testRequest);
          if (response.hasContent) {
            return true; // At least one model is working
          }
        } catch (e) {
          // Continue to next model
          continue;
        }
      }
      
      return false; // No models are working
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String> getCurrentModel() async {
    try {
      // Check network connectivity first
      final isConnected = await _networkHandler.isConnected();
      if (!isConnected) {
        return 'Offline';
      }

      // Try models in order and return the first working one
      final modelsToTry = [
        (_primaryModel, 'StepFun Step 3.5 Flash'),
        (_fallbackModel, 'Google Gemma 3 27B'),
        ...AppConfig.additionalFallbackModels.map((model) {
          if (model.contains('arcee-ai/trinity-large')) return (model, 'Arcee Trinity Large');
          if (model.contains('google/gemma-3-12b')) return (model, 'Google Gemma 3 12B');
          if (model.contains('nvidia/nemotron')) return (model, 'NVIDIA Nemotron Nano');
          if (model.contains('z-ai/glm')) return (model, 'Z-AI GLM 4.5 Air');
          if (model.contains('google/gemma-3-4b')) return (model, 'Google Gemma 3 4B');
          if (model.contains('liquid/lfm')) return (model, 'Liquid LFM 2.5');
          return (model, model.split('/').last.split(':').first);
        }),
      ];

      for (final (model, displayName) in modelsToTry) {
        try {
          await _testModel(model);
          return displayName;
        } catch (e) {
          continue;
        }
      }
      
      return 'Unavailable';
    } catch (e) {
      return 'Error';
    }
  }

  /// Makes an AI request with enhanced fallback mechanism
  Future<String> _makeRequest(String prompt) async {
    // List of all models to try in order
    final modelsToTry = [
      _primaryModel,
      _fallbackModel,
      ...AppConfig.additionalFallbackModels,
    ];
    
    Exception? lastException;
    
    for (int i = 0; i < modelsToTry.length; i++) {
      final model = modelsToTry[i];
      
      try {
        final request = OpenRouterRequest(
          model: model,
          messages: [ChatMessage.user(prompt)],
          temperature: AppConfig.aiTemperature,
          maxTokens: AppConfig.maxTokens,
        );

        final response = await _sendRequest(request);
        if (response.hasContent) {
          // Log successful model for debugging
          print('✅ AI request successful with model: $model');
          return response.content;
        }
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());
        print('❌ Model $model failed: $e');
        
        // If this is not the last model, continue to next
        if (i < modelsToTry.length - 1) {
          continue;
        }
      }
    }

    throw Exception('Tüm AI modelleri başarısız oldu. Son hata: $lastException');
  }

  /// Sends a request to the OpenRouter API
  Future<OpenRouterResponse> _sendRequest(OpenRouterRequest request) async {
    if (_apiKey.isEmpty) {
      throw NetworkException(
        'OpenRouter API key not configured',
        type: NetworkErrorType.requestFailed,
      );
    }

    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $_apiKey',
      'HTTP-Referer': 'https://github.com/your-repo/ai-decision-assistant',
      'X-Title': 'AI Decision Assistant',
    };

    final response = await _httpClient
        .post(
          Uri.parse(_baseUrl),
          headers: headers,
          body: request.toJsonString(),
        )
        .timeout(_timeout);

    if (response.statusCode == 200) {
      return OpenRouterResponse.fromJsonString(response.body);
    } else if (response.statusCode == 429) {
      throw NetworkException(
        'Rate limit exceeded. Please try again later.',
        type: NetworkErrorType.rateLimited,
      );
    } else if (response.statusCode >= 500) {
      throw NetworkException(
        'Server error (${response.statusCode}). Please try again later.',
        type: NetworkErrorType.serverError,
      );
    } else {
      final error = OpenRouterError.fromJsonString(response.body);
      throw NetworkException(
        'OpenRouter API error (${response.statusCode}): ${error.message}',
        type: NetworkErrorType.requestFailed,
      );
    }
  }

  /// Tests if a specific model is available
  Future<void> _testModel(String model) async {
    final testRequest = OpenRouterRequest(
      model: model,
      messages: [ChatMessage.user('Test')],
      maxTokens: 1,
    );

    await _sendRequest(testRequest);
  }

  /// Builds the prompt for generating suggestions
  String _buildSuggestionsPrompt(String decisionTitle) {
    return '''Şu karar için: "$decisionTitle", dikkate alınması gereken 5 artı (PRO) ve 5 eksi (CON) faktör öner.

Yanıtını basit bir liste formatında ver. Her madde yeni satırda olsun ve "PRO:" veya "CON:" ile başlasın, ardından açıklama gelsin.

Örnek format:
PRO: Daha düşük aylık maliyetler
CON: Yüksek başlangıç yatırımı
PRO: Uzun vadede daha iyi değer
CON: Sınırlı esneklik

Pratik, uygulanabilir ve bu kararı gerçekten etkileyecek faktörlere odaklan. Yanıtını Türkçe ver.''';
  }

  /// Builds the prompt for explaining decisions
  String _buildExplanationPrompt(Decision decision) {
    final buffer = StringBuffer();
    buffer.writeln('ÖNEMLI: Tüm yanıtını TÜRKÇE olarak ver. İngilizce kelime kullanma.');
    buffer.writeln();
    buffer.writeln('Bu karar matrisini analiz et ve sonuçları açıkla:');
    buffer.writeln();
    buffer.writeln('Karar: "${decision.title}"');
    buffer.writeln();

    for (final option in decision.options) {
      buffer.writeln('Seçenek: "${option.title}" (Puan: ${option.calculatedScore})');
      if (option.factors.isNotEmpty) {
        for (final factor in option.factors) {
          final impact = factor.impact > 0 ? 'ARTI' : 'EKSİ';
          buffer.writeln('  - $impact: ${factor.description} (Ağırlık: ${factor.weight})');
        }
      } else {
        buffer.writeln('  - Faktör tanımlanmamış');
      }
      buffer.writeln();
    }

    buffer.writeln('Şunları açık ve objektif bir şekilde TÜRKÇE açıkla:');
    buffer.writeln('1. En yüksek puanlı seçeneğin neden daha iyi performans gösterdiği');
    buffer.writeln('2. Puan farklarını yaratan temel faktörler');
    buffer.writeln('3. Karar verici için önemli dikkat edilmesi gereken noktalar');
    buffer.writeln();
    buffer.writeln('Açıklamayı mantıklı, yapılandırılmış ve anlaşılır şekilde TÜRKÇE yap.');
    buffer.writeln('TEKRAR: Yanıtının tamamı TÜRKÇE olmalıdır.');

    return buffer.toString();
  }

  /// Builds the prompt for detecting issues
  String _buildIssueDetectionPrompt(Decision decision) {
    final buffer = StringBuffer();
    buffer.writeln('Aşağıdaki karar faktörlerini incele ve sorunları tespit et:');
    buffer.writeln();
    buffer.writeln('Karar: "${decision.title}"');
    buffer.writeln();

    for (final option in decision.options) {
      buffer.writeln('Seçenek: "${option.title}"');
      for (final factor in option.factors) {
        final impact = factor.impact > 0 ? 'ARTI' : 'EKSİ';
        buffer.writeln('  - $impact: ${factor.description} (Ağırlık: ${factor.weight})');
      }
      buffer.writeln();
    }

    buffer.writeln('Şunları ara ve raporla:');
    buffer.writeln('1. Farklı seçeneklerde tekrarlanan faktörler');
    buffer.writeln('2. Aynı seçenek içinde çelişkili faktörler');
    buffer.writeln('3. Belirsiz veya açık olmayan faktör açıklamaları');
    buffer.writeln('4. Birleştirilebilecek veya bölünebilecek faktörler');
    buffer.writeln();
    buffer.writeln('Bulunan her sorun için şunları sağla:');
    buffer.writeln('- Problemin açık bir tanımı');
    buffer.writeln('- Nasıl çözüleceğine dair spesifik öneri');
    buffer.writeln();
    buffer.writeln('Eğer sorun bulunamazsa, "Sorun tespit edilmedi." şeklinde yanıtla. Yanıtını Türkçe ver.');

    return buffer.toString();
  }

  /// Parses suggestions from AI response
  List<String> _parseSuggestions(String response) {
    final suggestions = <String>[];
    final lines = response.split('\n');

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      // Look for PRO: or CON: prefixed lines
      if (trimmed.startsWith('PRO:') || trimmed.startsWith('CON:')) {
        final suggestion = trimmed.substring(4).trim();
        if (suggestion.isNotEmpty) {
          suggestions.add(suggestion);
        }
      }
      // Also accept lines that start with - or * (common list formats)
      else if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        final suggestion = trimmed.substring(2).trim();
        if (suggestion.isNotEmpty) {
          suggestions.add(suggestion);
        }
      }
    }

    return suggestions;
  }

  /// Parses issues from AI response
  List<String> _parseIssues(String response) {
    if (response.toLowerCase().contains('no issues detected') ||
        response.toLowerCase().contains('sorun tespit edilmedi')) {
      return [];
    }

    final issues = <String>[];
    final lines = response.split('\n');
    final buffer = StringBuffer();

    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        if (buffer.isNotEmpty) {
          issues.add(buffer.toString().trim());
          buffer.clear();
        }
        continue;
      }

      // Start of a new issue (numbered or bulleted)
      if (RegExp(r'^\d+\.').hasMatch(trimmed) || 
          trimmed.startsWith('- ') || 
          trimmed.startsWith('* ')) {
        if (buffer.isNotEmpty) {
          issues.add(buffer.toString().trim());
          buffer.clear();
        }
        buffer.writeln(trimmed);
      } else {
        buffer.writeln(trimmed);
      }
    }

    // Add the last issue if any
    if (buffer.isNotEmpty) {
      issues.add(buffer.toString().trim());
    }

    return issues;
  }

  /// Disposes of resources
  void dispose() {
    _httpClient.close();
  }
}