/// Unit tests for OpenRouter AI service integration
/// 
/// Tests API request construction, parsing, error handling, and fallback mechanisms.
library;

import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import 'package:akilal/data/services/openrouter_service.dart';
import 'package:akilal/data/models/openrouter_models.dart';
import 'package:akilal/core/network/network_error_handler.dart';
import 'package:akilal/core/network/offline_cache_manager.dart';
import 'package:akilal/domain/entities/decision.dart';
import 'package:akilal/domain/entities/option.dart';
import 'package:akilal/domain/entities/factor.dart';

import 'openrouter_service_test.mocks.dart';

@GenerateMocks([http.Client, NetworkErrorHandler, OfflineCacheManager])
void main() {
  group('OpenRouterService Unit Tests', () {
    late MockClient mockHttpClient;
    late MockNetworkErrorHandler mockNetworkHandler;
    late MockOfflineCacheManager mockCacheManager;
    late OpenRouterService service;

    const testApiKey = 'test-api-key';
    const testBaseUrl = 'https://openrouter.ai/api/v1/chat/completions';
    const primaryModel = 'meta-llama/llama-3.3-70b-instruct';
    const fallbackModel = 'meta-llama/llama-3.1-8b-instruct';

    setUp(() {
      mockHttpClient = MockClient();
      mockNetworkHandler = MockNetworkErrorHandler();
      mockCacheManager = MockOfflineCacheManager();

      service = OpenRouterService(
        httpClient: mockHttpClient,
        networkHandler: mockNetworkHandler,
        cacheManager: mockCacheManager,
        apiKey: testApiKey,
        baseUrl: testBaseUrl,
        primaryModel: primaryModel,
        fallbackModel: fallbackModel,
        timeout: const Duration(seconds: 30),
      );
    });

    tearDown(() {
      service.dispose();
    });

    group('API Request Construction and Parsing', () {
      test('should construct proper request headers for API calls', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        final successResponse = _createSuccessResponse('PRO: Test suggestion');
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(
          any,
          headers: anyNamed('headers'),
          body: anyNamed('body'),
        )).thenAnswer((_) async => http.Response(successResponse, 200));

        // Act
        await service.generateSuggestions(decisionTitle);

        // Assert
        final captured = verify(mockHttpClient.post(
          captureAny,
          headers: captureAnyNamed('headers'),
          body: captureAnyNamed('body'),
        )).captured;

        final uri = captured[0] as Uri;
        final headers = captured[1] as Map<String, String>;
        final body = captured[2] as String;

        expect(uri.toString(), equals(testBaseUrl));
        expect(headers['Content-Type'], equals('application/json'));
        expect(headers['Authorization'], equals('Bearer $testApiKey'));
        expect(headers['HTTP-Referer'], isNotNull);
        expect(headers['X-Title'], equals('AI Decision Assistant'));

        final requestData = jsonDecode(body) as Map<String, dynamic>;
        expect(requestData['model'], equals(primaryModel));
        expect(requestData['messages'], isA<List>());
        expect(requestData['temperature'], isA<double>());
        expect(requestData['max_tokens'], isA<int>());
      });

      test('should parse successful API response correctly', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        final successResponse = _createSuccessResponse(
          'PRO: Lower cost\nCON: Higher risk\nPRO: Better quality'
        );
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response(successResponse, 200));

        // Act
        final suggestions = await service.generateSuggestions(decisionTitle);

        // Assert
        expect(suggestions, hasLength(3));
        expect(suggestions[0], equals('Lower cost'));
        expect(suggestions[1], equals('Higher risk'));
        expect(suggestions[2], equals('Better quality'));
      });

      test('should handle empty API response gracefully', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        final emptyResponse = _createSuccessResponse('');
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'AI service returned empty response from both models',
          type: NetworkErrorType.serverError,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should validate input parameters', () async {
        // Act & Assert
        expect(
          () => service.generateSuggestions(''),
          throwsA(isA<ArgumentError>()),
        );
        expect(
          () => service.generateSuggestions('   '),
          throwsA(isA<ArgumentError>()),
        );
      });
    });

    group('Error Handling for Network Failures', () {
      test('should handle HTTP 429 rate limit errors', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'Rate limit exceeded. Please try again later.',
          type: NetworkErrorType.rateLimited,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should handle HTTP 500 server errors', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'Server is temporarily unavailable. Please try again later.',
          type: NetworkErrorType.serverError,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should handle network timeout errors', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'Request timed out',
          type: NetworkErrorType.timeout,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should handle socket connection errors', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'No internet connection',
          type: NetworkErrorType.noConnection,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should handle malformed JSON responses', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response('invalid json', 200));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>()),
        );
      });

      test('should handle missing API key configuration', () async {
        // Arrange
        final serviceWithoutKey = OpenRouterService(
          httpClient: mockHttpClient,
          networkHandler: mockNetworkHandler,
          cacheManager: mockCacheManager,
          apiKey: '',
          baseUrl: testBaseUrl,
        );
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'OpenRouter API key not configured',
          type: NetworkErrorType.requestFailed,
        ));

        // Act & Assert
        expect(
          () => serviceWithoutKey.generateSuggestions('Test Decision'),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );

        serviceWithoutKey.dispose();
      });
    });

    group('Fallback Behavior with Mock Failures', () {
      test('should fallback to secondary model when primary fails', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        final fallbackResponse = _createSuccessResponse('PRO: Fallback suggestion');
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });

        // Mock primary model failure, fallback success
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((invocation) async {
          final body = invocation.namedArguments[#body] as String;
          final requestData = jsonDecode(body) as Map<String, dynamic>;
          
          if (requestData['model'] == primaryModel) {
            return http.Response('Server error', 500);
          } else if (requestData['model'] == fallbackModel) {
            return http.Response(fallbackResponse, 200);
          }
          
          return http.Response('Unexpected model', 400);
        });

        // Act
        final suggestions = await service.generateSuggestions(decisionTitle);

        // Assert
        expect(suggestions, hasLength(1));
        expect(suggestions[0], equals('Fallback suggestion'));
        
        // Verify both models were called
        verify(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .called(2);
      });

      test('should fail when both primary and fallback models fail', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'Both AI models failed. Primary: Server error, Fallback: Server error',
          type: NetworkErrorType.serverError,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });

      test('should use cached response when network fails', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        const cachedResponse = 'PRO: Cached suggestion\nCON: Cached concern';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => cachedResponse);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'Network error',
          type: NetworkErrorType.noConnection,
        ));

        // Act
        final suggestions = await service.generateSuggestions(decisionTitle);

        // Assert
        expect(suggestions, hasLength(2));
        expect(suggestions[0], equals('Cached suggestion'));
        expect(suggestions[1], equals('Cached concern'));
      });

      test('should handle empty response from both models', () async {
        // Arrange
        const decisionTitle = 'Test Decision';
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockCacheManager.getCachedAIResponse(any))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(NetworkException(
          'AI service returned empty response from both models',
          type: NetworkErrorType.serverError,
        ));

        // Act & Assert
        expect(
          () => service.generateSuggestions(decisionTitle),
          throwsA(isA<Exception>().having(
            (e) => e.toString(),
            'error message',
            contains('Failed to generate suggestions'),
          )),
        );
      });
    });

    group('Decision Explanation Tests', () {
      test('should generate explanation for valid decision', () async {
        // Arrange
        final decision = _createTestDecision();
        final explanationResponse = _createSuccessResponse('This is a test explanation');
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response(explanationResponse, 200));

        // Act
        final explanation = await service.explainDecision(decision);

        // Assert
        expect(explanation, equals('This is a test explanation'));
      });

      test('should handle decision with no options', () async {
        // Arrange
        final emptyDecision = Decision(
          id: 'test-id',
          title: 'Test Decision',
          userId: 'user-id',
          options: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        // Act
        final explanation = await service.explainDecision(emptyDecision);

        // Assert
        expect(explanation, contains('no options to analyze'));
      });
    });

    group('Issue Detection Tests', () {
      test('should detect issues in decision factors', () async {
        // Arrange
        final decision = _createTestDecision();
        final issuesResponse = _createSuccessResponse(
          '1. Duplicate factor: Cost appears multiple times\n2. Contradictory factors found'
        );
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response(issuesResponse, 200));

        // Act
        final issues = await service.detectIssues(decision);

        // Assert
        expect(issues, hasLength(2));
        expect(issues[0], contains('Duplicate factor'));
        expect(issues[1], contains('Contradictory factors'));
      });

      test('should return empty list when no issues detected', () async {
        // Arrange
        final decision = _createTestDecision();
        final noIssuesResponse = _createSuccessResponse('No issues detected.');
        
        when(mockCacheManager.getCachedAIResponse(any, maxAge: anyNamed('maxAge')))
            .thenAnswer((_) async => null);
        when(mockNetworkHandler.executeWithRetry<String>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<String> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response(noIssuesResponse, 200));

        // Act
        final issues = await service.detectIssues(decision);

        // Assert
        expect(issues, isEmpty);
      });

      test('should return empty list for decision with no factors', () async {
        // Arrange
        final emptyDecision = Decision(
          id: 'test-id',
          title: 'Test Decision',
          userId: 'user-id',
          options: [
            Option(
              id: 'option-1',
              title: 'Option 1',
              factors: [],
            ),
          ],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );

        // Act
        final issues = await service.detectIssues(emptyDecision);

        // Assert
        expect(issues, isEmpty);
      });
    });

    group('Service Availability Tests', () {
      test('should return true when service is available', () async {
        // Arrange
        final testResponse = _createSuccessResponse('Test');
        
        when(mockNetworkHandler.isConnected()).thenAnswer((_) async => true);
        when(mockNetworkHandler.executeWithRetry<OpenRouterResponse>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenAnswer((invocation) async {
          final request = invocation.namedArguments[#request] as Future<OpenRouterResponse> Function();
          return await request();
        });
        when(mockHttpClient.post(any, headers: anyNamed('headers'), body: anyNamed('body')))
            .thenAnswer((_) async => http.Response(testResponse, 200));

        // Act
        final isAvailable = await service.isAvailable();

        // Assert
        expect(isAvailable, isTrue);
      });

      test('should return false when offline', () async {
        // Arrange
        when(mockNetworkHandler.isConnected()).thenAnswer((_) async => false);

        // Act
        final isAvailable = await service.isAvailable();

        // Assert
        expect(isAvailable, isFalse);
      });

      test('should return false when service fails', () async {
        // Arrange
        when(mockNetworkHandler.isConnected()).thenAnswer((_) async => true);
        when(mockNetworkHandler.executeWithRetry<OpenRouterResponse>(
          request: anyNamed('request'),
          maxRetries: anyNamed('maxRetries'),
        )).thenThrow(Exception('Service unavailable'));

        // Act
        final isAvailable = await service.isAvailable();

        // Assert
        expect(isAvailable, isFalse);
      });
    });
  });
}

/// Creates a mock successful API response
String _createSuccessResponse(String content) {
  final response = {
    'id': 'test-id',
    'object': 'chat.completion',
    'created': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    'model': 'meta-llama/llama-3.3-70b-instruct',
    'choices': [
      {
        'index': 0,
        'message': {
          'role': 'assistant',
          'content': content,
        },
        'finish_reason': 'stop',
      }
    ],
    'usage': {
      'prompt_tokens': 10,
      'completion_tokens': 20,
      'total_tokens': 30,
    },
  };
  
  return jsonEncode(response);
}

/// Creates a test decision for testing
Decision _createTestDecision() {
  return Decision(
    id: 'test-decision-id',
    title: 'Test Decision',
    userId: 'test-user-id',
    options: [
      Option(
        id: 'option-1',
        title: 'Option 1',
        factors: [
          Factor(
            id: 'factor-1',
            description: 'Lower cost',
            weight: 4,
            impact: 1,
          ),
          Factor(
            id: 'factor-2',
            description: 'Higher risk',
            weight: 3,
            impact: -1,
          ),
        ],
      ),
      Option(
        id: 'option-2',
        title: 'Option 2',
        factors: [
          Factor(
            id: 'factor-3',
            description: 'Better quality',
            weight: 5,
            impact: 1,
          ),
        ],
      ),
    ],
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}