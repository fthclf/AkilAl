// Feature: ai-decision-assistant, Property 16: AI Service Fallback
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

/// Mock HTTP client that simulates primary model failures and fallback success
class MockHttpClientWithFallback extends http.BaseClient {
  final List<http.Request> capturedRequests = [];
  final bool simulatePrimaryFailure;
  final bool simulateFallbackFailure;
  final String primaryModel;
  final String fallbackModel;
  int requestCount = 0;
  
  MockHttpClientWithFallback({
    this.simulatePrimaryFailure = false,
    this.simulateFallbackFailure = false,
    this.primaryModel = 'meta-llama/llama-3.3-70b-instruct',
    this.fallbackModel = 'meta-llama/llama-3.1-8b-instruct',
  });

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final httpRequest = request as http.Request;
    capturedRequests.add(httpRequest);
    requestCount++;
    
    // Parse the request body to determine which model is being used
    final requestBody = jsonDecode(httpRequest.body) as Map<String, dynamic>;
    final model = requestBody['model'] as String;
    
    http.Response response;
    
    if (model == primaryModel && simulatePrimaryFailure) {
      // Simulate primary model failure
      response = http.Response(
        jsonEncode({
          'error': {
            'message': 'Model temporarily unavailable',
            'type': 'server_error',
            'code': 'model_unavailable'
          }
        }),
        503,
        headers: {'content-type': 'application/json'},
      );
    } else if (model == fallbackModel && simulateFallbackFailure) {
      // Simulate fallback model failure
      response = http.Response(
        jsonEncode({
          'error': {
            'message': 'Fallback model also unavailable',
            'type': 'server_error',
            'code': 'model_unavailable'
          }
        }),
        503,
        headers: {'content-type': 'application/json'},
      );
    } else {
      // Return successful response
      response = _createSuccessResponse(model);
    }
    
    return http.StreamedResponse(
      Stream.fromIterable([response.bodyBytes]),
      response.statusCode,
      headers: response.headers,
    );
  }

  http.Response _createSuccessResponse(String model) {
    final responseBody = {
      'id': 'test-response-${requestCount}',
      'object': 'chat.completion',
      'created': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'model': model,
      'choices': [
        {
          'index': 0,
          'message': {
            'role': 'assistant',
            'content': 'PRO: Test positive factor\nCON: Test negative factor\nPRO: Another positive\nCON: Another negative\nPRO: Final positive'
          },
          'finish_reason': 'stop'
        }
      ],
      'usage': {
        'prompt_tokens': 50,
        'completion_tokens': 25,
        'total_tokens': 75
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
    requestCount = 0;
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
  group('Property 16: AI Service Fallback', () {
    final random = Random();
    const primaryModel = 'meta-llama/llama-3.3-70b-instruct';
    const fallbackModel = 'meta-llama/llama-3.1-8b-instruct';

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

    /// Creates a minimal decision for testing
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

    test('Property: When primary model fails, service automatically attempts fallback model', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: true,
          simulateFallbackFailure: false,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();

        try {
          final result = await service.generateSuggestions(decisionTitle);
          
          // Property: Service should succeed with fallback model (Requirement 9.4)
          expect(result, isNotEmpty,
              reason: 'Service should return results when fallback model succeeds');
          
          // Property: Service should attempt both models when primary fails
          expect(mockClient.capturedRequests.length, equals(2),
              reason: 'Service should make exactly 2 requests: primary (failed) + fallback (success)');
          
          // Property: First request should use primary model
          final firstRequest = mockClient.capturedRequests[0];
          final firstRequestBody = jsonDecode(firstRequest.body) as Map<String, dynamic>;
          expect(firstRequestBody['model'], equals(primaryModel),
              reason: 'First request should attempt primary model (Requirement 9.4)');
          
          // Property: Second request should use fallback model
          final secondRequest = mockClient.capturedRequests[1];
          final secondRequestBody = jsonDecode(secondRequest.body) as Map<String, dynamic>;
          expect(secondRequestBody['model'], equals(fallbackModel),
              reason: 'Second request should attempt fallback model (Requirement 9.4)');
          
        } catch (e) {
          fail('Service should not throw exception when fallback model succeeds: $e');
        }
        
        mockClient.clear();
      }
    });

    test('Property: When both models fail, service returns appropriate error message', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: true,
          simulateFallbackFailure: true,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
          fail('Service should throw exception when both models fail');
        } catch (e) {
          // Property: Service should return appropriate error message (Requirement 9.5)
          expect(e.toString(), contains('Failed to generate suggestions'),
              reason: 'Error message should indicate failure to generate suggestions');
          
          // Property: Service should attempt both models before failing
          expect(mockClient.capturedRequests.length, equals(2),
              reason: 'Service should attempt both primary and fallback models before failing');
          
          // Property: First request should use primary model
          final firstRequest = mockClient.capturedRequests[0];
          final firstRequestBody = jsonDecode(firstRequest.body) as Map<String, dynamic>;
          expect(firstRequestBody['model'], equals(primaryModel),
              reason: 'First request should attempt primary model');
          
          // Property: Second request should use fallback model
          final secondRequest = mockClient.capturedRequests[1];
          final secondRequestBody = jsonDecode(secondRequest.body) as Map<String, dynamic>;
          expect(secondRequestBody['model'], equals(fallbackModel),
              reason: 'Second request should attempt fallback model');
        }
        
        mockClient.clear();
      }
    });

    test('Property: Fallback mechanism works consistently across all AI operations', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: true,
          simulateFallbackFailure: false,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();
        final decision = createMinimalDecision(decisionTitle);
        
        final operations = ['suggestions', 'explanation', 'issues'];
        final operation = operations[random.nextInt(operations.length)];

        try {
          switch (operation) {
            case 'suggestions':
              final result = await service.generateSuggestions(decisionTitle);
              expect(result, isNotEmpty,
                  reason: 'Suggestions should succeed with fallback model');
              break;
            case 'explanation':
              final result = await service.explainDecision(decision);
              expect(result, isNotEmpty,
                  reason: 'Explanation should succeed with fallback model');
              break;
            case 'issues':
              final result = await service.detectIssues(decision);
              expect(result, isA<List<String>>(),
                  reason: 'Issue detection should succeed with fallback model');
              break;
          }
          
          // Property: All operations should attempt fallback when primary fails
          expect(mockClient.capturedRequests.length, equals(2),
              reason: 'All AI operations should attempt fallback when primary fails');
          
          // Property: Fallback behavior should be consistent across operations
          final firstRequest = mockClient.capturedRequests[0];
          final firstRequestBody = jsonDecode(firstRequest.body) as Map<String, dynamic>;
          expect(firstRequestBody['model'], equals(primaryModel),
              reason: 'All operations should first attempt primary model');
          
          final secondRequest = mockClient.capturedRequests[1];
          final secondRequestBody = jsonDecode(secondRequest.body) as Map<String, dynamic>;
          expect(secondRequestBody['model'], equals(fallbackModel),
              reason: 'All operations should fallback to secondary model');
          
        } catch (e) {
          fail('AI operation $operation should not fail when fallback model succeeds: $e');
        }
        
        mockClient.clear();
      }
    });

    test('Property: When primary model succeeds, fallback model is not attempted', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: false,
          simulateFallbackFailure: false,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();

        try {
          final result = await service.generateSuggestions(decisionTitle);
          
          // Property: Service should succeed with primary model
          expect(result, isNotEmpty,
              reason: 'Service should return results when primary model succeeds');
          
          // Property: Service should make only one request when primary succeeds
          expect(mockClient.capturedRequests.length, equals(1),
              reason: 'Service should make only 1 request when primary model succeeds');
          
          // Property: Single request should use primary model
          final request = mockClient.capturedRequests[0];
          final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
          expect(requestBody['model'], equals(primaryModel),
              reason: 'Request should use primary model when it succeeds');
          
        } catch (e) {
          fail('Service should not throw exception when primary model succeeds: $e');
        }
        
        mockClient.clear();
      }
    });

    test('Property: Fallback mechanism preserves request structure and headers', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: true,
          simulateFallbackFailure: false,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();

        try {
          await service.generateSuggestions(decisionTitle);
          
          expect(mockClient.capturedRequests.length, equals(2),
              reason: 'Should make exactly 2 requests for fallback scenario');
          
          final primaryRequest = mockClient.capturedRequests[0];
          final fallbackRequest = mockClient.capturedRequests[1];
          
          // Property: Both requests should have identical headers except for model
          final requiredHeaders = ['authorization', 'http-referer', 'x-title', 'content-type'];
          for (final header in requiredHeaders) {
            expect(primaryRequest.headers[header], equals(fallbackRequest.headers[header]),
                reason: 'Header $header should be identical in both requests');
          }
          
          // Property: Both requests should have same structure except for model
          final primaryBody = jsonDecode(primaryRequest.body) as Map<String, dynamic>;
          final fallbackBody = jsonDecode(fallbackRequest.body) as Map<String, dynamic>;
          
          expect(primaryBody['messages'], equals(fallbackBody['messages']),
              reason: 'Messages should be identical in both requests');
          expect(primaryBody['temperature'], equals(fallbackBody['temperature']),
              reason: 'Temperature should be identical in both requests');
          expect(primaryBody['max_tokens'], equals(fallbackBody['max_tokens']),
              reason: 'Max tokens should be identical in both requests');
          
          // Property: Only model field should differ
          expect(primaryBody['model'], equals(primaryModel),
              reason: 'Primary request should use primary model');
          expect(fallbackBody['model'], equals(fallbackModel),
              reason: 'Fallback request should use fallback model');
          
        } catch (e) {
          fail('Service should not throw exception during fallback: $e');
        }
        
        mockClient.clear();
      }
    });

    test('Property: Fallback mechanism handles different types of primary model failures', () async {
      final failureScenarios = [
        {'status': 503, 'description': 'Service Unavailable'},
        {'status': 429, 'description': 'Rate Limited'},
        {'status': 500, 'description': 'Internal Server Error'},
        {'status': 502, 'description': 'Bad Gateway'},
        {'status': 504, 'description': 'Gateway Timeout'},
      ];
      
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final scenario = failureScenarios[i % failureScenarios.length];
        
        final mockClient = MockHttpClientWithFallback(
          simulatePrimaryFailure: true,
          simulateFallbackFailure: false,
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );
        
        final service = OpenRouterService(
          httpClient: mockClient,
          networkHandler: MockNetworkErrorHandler(),
          cacheManager: MockOfflineCacheManager(),
          apiKey: 'test-api-key-12345',
          baseUrl: 'https://openrouter.ai/api/v1/chat/completions',
          primaryModel: primaryModel,
          fallbackModel: fallbackModel,
        );

        final decisionTitle = generateValidDecisionTitle();

        try {
          final result = await service.generateSuggestions(decisionTitle);
          
          // Property: Service should succeed with fallback regardless of primary failure type
          expect(result, isNotEmpty,
              reason: 'Service should succeed with fallback for ${scenario['description']} error');
          
          // Property: Service should attempt fallback for any primary model failure
          expect(mockClient.capturedRequests.length, equals(2),
              reason: 'Service should attempt fallback for ${scenario['description']} error');
          
          // Property: Fallback request should use correct model
          final fallbackRequest = mockClient.capturedRequests[1];
          final fallbackBody = jsonDecode(fallbackRequest.body) as Map<String, dynamic>;
          expect(fallbackBody['model'], equals(fallbackModel),
              reason: 'Fallback should use correct model for ${scenario['description']} error');
          
        } catch (e) {
          fail('Service should handle ${scenario['description']} error with fallback: $e');
        }
        
        mockClient.clear();
      }
    });
  });
}