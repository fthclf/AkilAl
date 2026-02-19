// Feature: ai-decision-assistant, Property 15: API Request Formatting
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:akilal/data/services/openrouter_service.dart';
import 'package:akilal/data/models/openrouter_models.dart';
import 'package:akilal/core/config.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/core/network/network_error_handler.dart';
import 'package:akilal/core/network/offline_cache_manager.dart';
import 'dart:convert';
import 'dart:math';

/// Mock HTTP client that captures requests for validation
class MockHttpClient extends http.BaseClient {
  final List<http.Request> capturedRequests = [];
  final http.Response Function(http.Request)? responseBuilder;
  
  MockHttpClient({this.responseBuilder});

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final httpRequest = request as http.Request;
    capturedRequests.add(httpRequest);
    
    final response = responseBuilder?.call(httpRequest) ?? _defaultResponse();
    
    return http.StreamedResponse(
      Stream.fromIterable([response.bodyBytes]),
      response.statusCode,
      headers: response.headers,
    );
  }

  http.Response _defaultResponse() {
    final responseBody = {
      'id': 'test-response-id',
      'object': 'chat.completion',
      'created': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'model': 'meta-llama/llama-3.3-70b-instruct',
      'choices': [
        {
          'index': 0,
          'message': {
            'role': 'assistant',
            'content': 'Test response content'
          },
          'finish_reason': 'stop'
        }
      ],
      'usage': {
        'prompt_tokens': 10,
        'completion_tokens': 5,
        'total_tokens': 15
      }
    };
    
    return http.Response(
      jsonEncode(responseBody),
      200,
      headers: {'content-type': 'application/json'},
    );
  }

  void clear() {
    capturedRequests.clear();
  }
}

/// Mock network error handler that doesn't perform actual network operations
class MockNetworkErrorHandler extends NetworkErrorHandler {
  @override
  Future<T> executeWithRetry<T>({
    required Future<T> Function() request,
    int maxRetries = 3,
    int baseDelayMs = 500,
    double backoffMultiplier = 2.0,
    int maxDelayMs = 30000,
    bool Function(Exception)? retryCondition,
  }) async {
    return await request();
  }

  @override
  Future<bool> isConnected() async {
    return true;
  }
}

/// Mock offline cache manager that doesn't perform actual caching
class MockOfflineCacheManager extends OfflineCacheManager {
  @override
  Future<String?> getCachedAIResponse(String key, {Duration? maxAge}) async {
    return null; // Always return null to force fresh requests
  }

  @override
  Future<void> cacheAIResponse(String key, String response) async {
    // Do nothing for testing
  }
}

void main() {
  group('Property 15: API Request Formatting', () {
    late MockHttpClient mockClient;
    late OpenRouterService service;
    final random = Random();

    setUp(() {
      mockClient = MockHttpClient();
      service = OpenRouterService(
        httpClient: mockClient,
        networkHandler: MockNetworkErrorHandler(),
        cacheManager: MockOfflineCacheManager(),
        apiKey: 'test-api-key-12345',
        baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
        primaryModel: 'meta-llama/llama-3.3-70b-instruct',
        fallbackModel: 'meta-llama/llama-3.1-8b-instruct',
      );
    });

    /// Generates a valid decision title for testing
    String generateValidDecisionTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
        'Choose programming language',
        'Select university major',
        'Pick restaurant for dinner',
        'Choose workout routine',
        'Select smartphone model',
        'Decide on retirement plan',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates a random decision title with various characteristics
    String generateRandomDecisionTitle() {
      final prefixes = ['Choose', 'Select', 'Pick', 'Decide on', 'Find'];
      final subjects = ['career', 'vacation', 'investment', 'house', 'car', 'phone', 'laptop', 'job', 'school', 'restaurant'];
      final suffixes = ['option', 'choice', 'alternative', 'solution', 'path', 'strategy'];
      
      final prefix = prefixes[random.nextInt(prefixes.length)];
      final subject = subjects[random.nextInt(subjects.length)];
      final suffix = suffixes[random.nextInt(suffixes.length)];
      
      return '$prefix $subject $suffix';
    }

    test('Property: All AI requests use correct OpenRouter endpoint', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        final decisionTitle = i % 2 == 0 
            ? generateValidDecisionTitle() 
            : generateRandomDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        // Property: Request should be sent to correct endpoint
        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made');
        
        final request = mockClient.capturedRequests.first;
        expect(request.url.toString(), equals('https://openrouter.ai/api/v1/chat/completions'),
            reason: 'Request should use correct OpenRouter endpoint (Requirement 9.1)');
        expect(request.method, equals('POST'),
            reason: 'Request should use POST method (Requirement 9.1)');
      }
    });

    test('Property: All AI requests include required authentication headers', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        final decisionTitle = generateRandomDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made');
        
        final request = mockClient.capturedRequests.first;
        
        // Property: Authorization header must be present with Bearer token (Requirement 9.2)
        expect(request.headers.containsKey('authorization'), isTrue,
            reason: 'Request must include Authorization header (Requirement 9.2)');
        expect(request.headers['authorization'], startsWith('Bearer '),
            reason: 'Authorization header must use Bearer token format (Requirement 9.2)');
        expect(request.headers['authorization'], contains('test-api-key-12345'),
            reason: 'Authorization header must contain the API key (Requirement 9.2)');
        
        // Property: HTTP-Referer header must be present (Requirement 9.3)
        expect(request.headers.containsKey('http-referer'), isTrue,
            reason: 'Request must include HTTP-Referer header (Requirement 9.3)');
        expect(request.headers['http-referer'], isNotEmpty,
            reason: 'HTTP-Referer header must not be empty (Requirement 9.3)');
        
        // Property: X-Title header must be present (Requirement 9.3)
        expect(request.headers.containsKey('x-title'), isTrue,
            reason: 'Request must include X-Title header (Requirement 9.3)');
        expect(request.headers['x-title'], equals('AI Decision Assistant'),
            reason: 'X-Title header must contain application name (Requirement 9.3)');
        
        // Property: Content-Type header must be application/json
        expect(request.headers.containsKey('content-type'), isTrue,
            reason: 'Request must include Content-Type header');
        expect(request.headers['content-type'], equals('application/json'),
            reason: 'Content-Type must be application/json for API requests');
      }
    });

    test('Property: All AI requests have properly formatted JSON body', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        final decisionTitle = generateRandomDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made');
        
        final request = mockClient.capturedRequests.first;
        
        // Property: Request body must be valid JSON
        expect(() => jsonDecode(request.body), returnsNormally,
            reason: 'Request body must be valid JSON');
        
        final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        
        // Property: Request must include required OpenRouter fields
        expect(requestBody.containsKey('model'), isTrue,
            reason: 'Request body must include model field');
        expect(requestBody.containsKey('messages'), isTrue,
            reason: 'Request body must include messages field');
        expect(requestBody.containsKey('temperature'), isTrue,
            reason: 'Request body must include temperature field');
        expect(requestBody.containsKey('max_tokens'), isTrue,
            reason: 'Request body must include max_tokens field');
        
        // Property: Model field must be valid
        final model = requestBody['model'] as String;
        expect(model, anyOf([
          equals('meta-llama/llama-3.3-70b-instruct'),
          equals('meta-llama/llama-3.1-8b-instruct'),
        ]), reason: 'Model must be one of the configured AI models');
        
        // Property: Messages field must be properly formatted
        final messages = requestBody['messages'] as List<dynamic>;
        expect(messages.length, greaterThan(0),
            reason: 'Messages array must not be empty');
        
        for (final message in messages) {
          final messageMap = message as Map<String, dynamic>;
          expect(messageMap.containsKey('role'), isTrue,
              reason: 'Each message must have a role field');
          expect(messageMap.containsKey('content'), isTrue,
              reason: 'Each message must have a content field');
          expect(messageMap['role'], isA<String>(),
              reason: 'Message role must be a string');
          expect(messageMap['content'], isA<String>(),
              reason: 'Message content must be a string');
          expect((messageMap['content'] as String).isNotEmpty, isTrue,
              reason: 'Message content must not be empty');
        }
        
        // Property: Temperature must be a valid number
        final temperature = requestBody['temperature'];
        expect(temperature, isA<num>(),
            reason: 'Temperature must be a number');
        expect(temperature, greaterThanOrEqualTo(0.0),
            reason: 'Temperature must be non-negative');
        expect(temperature, lessThanOrEqualTo(2.0),
            reason: 'Temperature must be reasonable (≤ 2.0)');
        
        // Property: Max tokens must be a positive integer
        final maxTokens = requestBody['max_tokens'];
        expect(maxTokens, isA<int>(),
            reason: 'Max tokens must be an integer');
        expect(maxTokens, greaterThan(0),
            reason: 'Max tokens must be positive');
      }
    });

    test('Property: Request formatting is consistent across different AI operations', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        final decisionTitle = generateRandomDecisionTitle();
        final operations = ['suggestions', 'explanation', 'issues'];
        final operation = operations[random.nextInt(operations.length)];

        try {
          switch (operation) {
            case 'suggestions':
              await service.generateSuggestions(decisionTitle);
              break;
            case 'explanation':
              // Create a minimal decision for explanation
              final decision = createMinimalDecision(decisionTitle);
              await service.explainDecision(decision);
              break;
            case 'issues':
              // Create a minimal decision for issue detection
              final decision = createMinimalDecision(decisionTitle);
              await service.detectIssues(decision);
              break;
          }
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made for $operation');
        
        final request = mockClient.capturedRequests.first;
        
        // Property: All operations should use the same endpoint
        expect(request.url.toString(), equals('https://openrouter.ai/api/v1/chat/completions'),
            reason: 'All AI operations should use the same endpoint');
        
        // Property: All operations should have the same required headers
        final requiredHeaders = ['authorization', 'http-referer', 'x-title', 'content-type'];
        for (final header in requiredHeaders) {
          expect(request.headers.containsKey(header), isTrue,
              reason: 'All operations should include $header header');
        }
        
        // Property: All operations should have valid JSON body structure
        final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
        final requiredFields = ['model', 'messages', 'temperature', 'max_tokens'];
        for (final field in requiredFields) {
          expect(requestBody.containsKey(field), isTrue,
              reason: 'All operations should include $field in request body');
        }
      }
    });

    test('Property: Request headers are case-insensitive and properly formatted', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        final decisionTitle = generateRandomDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made');
        
        final request = mockClient.capturedRequests.first;
        
        // Property: Headers should be accessible in case-insensitive manner
        final headers = request.headers;
        
        // Check Authorization header (case variations)
        final authHeaderFound = headers.keys.any((key) => 
            key.toLowerCase() == 'authorization');
        expect(authHeaderFound, isTrue,
            reason: 'Authorization header should be present (case-insensitive)');
        
        // Check HTTP-Referer header (case variations)
        final refererHeaderFound = headers.keys.any((key) => 
            key.toLowerCase() == 'http-referer');
        expect(refererHeaderFound, isTrue,
            reason: 'HTTP-Referer header should be present (case-insensitive)');
        
        // Check X-Title header (case variations)
        final titleHeaderFound = headers.keys.any((key) => 
            key.toLowerCase() == 'x-title');
        expect(titleHeaderFound, isTrue,
            reason: 'X-Title header should be present (case-insensitive)');
        
        // Property: Header values should not contain invalid characters
        for (final entry in headers.entries) {
          expect(entry.value, isNotEmpty,
              reason: 'Header ${entry.key} should not be empty');
          expect(entry.value, isNot(contains('\n')),
              reason: 'Header ${entry.key} should not contain newlines');
          expect(entry.value, isNot(contains('\r')),
              reason: 'Header ${entry.key} should not contain carriage returns');
        }
      }
    });

    test('Property: Request body encoding is consistent and valid', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        mockClient.clear();
        
        // Test with various decision titles including special characters
        final specialTitles = [
          'Choose café location',
          'Select résumé format',
          'Pick naïve approach',
          'Decide on Zürich trip',
          'Choose 中文 option',
          'Select emoji 🚀 strategy',
          'Pick "quoted" choice',
          'Decide on \\backslash path',
          'Choose /forward/slash route',
          'Select <html> tags',
        ];
        
        final decisionTitle = i < specialTitles.length 
            ? specialTitles[i] 
            : generateRandomDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
        } catch (e) {
          // Ignore errors, we're only testing request formatting
        }

        expect(mockClient.capturedRequests.length, greaterThan(0),
            reason: 'At least one request should be made');
        
        final request = mockClient.capturedRequests.first;
        
        // Property: Request body should be valid UTF-8 encoded JSON
        expect(() => utf8.decode(request.bodyBytes), returnsNormally,
            reason: 'Request body should be valid UTF-8');
        
        final bodyString = utf8.decode(request.bodyBytes);
        expect(() => jsonDecode(bodyString), returnsNormally,
            reason: 'Request body should be valid JSON after UTF-8 decoding');
        
        final requestBody = jsonDecode(bodyString) as Map<String, dynamic>;
        final messages = requestBody['messages'] as List<dynamic>;
        
        // Property: Special characters in decision title should be properly encoded
        final userMessage = messages.firstWhere(
          (msg) => (msg as Map<String, dynamic>)['role'] == 'user'
        ) as Map<String, dynamic>;
        
        final content = userMessage['content'] as String;
        expect(content, contains(decisionTitle),
            reason: 'User message should contain the original decision title');
        
        // Property: JSON should be properly escaped
        expect(() => jsonEncode(requestBody), returnsNormally,
            reason: 'Request body should be re-encodable as JSON');
      }
    });
  });
}

/// Helper function to create a minimal decision for testing
Decision createMinimalDecision(String title) {
  final now = DateTime.now();
  
  final factor = Factor(
    id: 'test-factor-1',
    description: 'Test factor description',
    weight: 3,
    impact: 1,
  );
  
  final option = Option(
    id: 'test-option-1',
    title: 'Test Option 1',
    factors: [factor],
  );
  
  return Decision(
    id: 'test-decision-id',
    title: title,
    userId: 'test-user-id',
    options: [option],
    createdAt: now,
    updatedAt: now,
  );
}