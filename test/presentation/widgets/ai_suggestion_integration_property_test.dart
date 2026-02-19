// Feature: ai-decision-assistant, Property 10: AI Suggestion Integration
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/services.dart';
import 'package:akilal/presentation/widgets/widgets.dart';
import 'dart:math';

/// Mock AI service for testing suggestion integration
class MockAIService implements AIService {
  final List<String> _mockSuggestions;
  final String _mockExplanation;
  final List<String> _mockIssues;
  bool _isAvailable;
  String _currentModel;

  MockAIService({
    List<String>? mockSuggestions,
    String? mockExplanation,
    List<String>? mockIssues,
    bool isAvailable = true,
    String currentModel = 'Test Model',
  })  : _mockSuggestions = mockSuggestions ?? [],
        _mockExplanation = mockExplanation ?? 'Test explanation',
        _mockIssues = mockIssues ?? [],
        _isAvailable = isAvailable,
        _currentModel = currentModel;

  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async {
    if (decisionTitle.trim().isEmpty) {
      throw ArgumentError('Decision title cannot be empty');
    }
    await Future.delayed(const Duration(milliseconds: 10)); // Simulate network delay
    return List.from(_mockSuggestions);
  }

  @override
  Future<String> explainDecision(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }
    await Future.delayed(const Duration(milliseconds: 10)); // Simulate network delay
    return _mockExplanation;
  }

  @override
  Future<List<String>> detectIssues(Decision decision) async {
    final validationError = decision.validate();
    if (validationError != null) {
      throw ArgumentError('Invalid decision: $validationError');
    }
    await Future.delayed(const Duration(milliseconds: 10)); // Simulate network delay
    return List.from(_mockIssues);
  }

  @override
  Future<bool> isAvailable() async {
    return _isAvailable;
  }

  @override
  Future<String> getCurrentModel() async {
    return _currentModel;
  }
}

void main() {
  group('Property 10: AI Suggestion Integration', () {
    final random = Random();

    /// Generates a valid decision title
    String generateValidDecisionTitle() {
      final titles = [
        'Choose a career path',
        'Select vacation destination',
        'Pick investment strategy',
        'Decide on housing option',
        'Choose university program',
      ];
      return titles[random.nextInt(titles.length)];
    }

    /// Generates mock AI suggestions
    List<String> generateMockSuggestions() {
      final suggestions = [
        'Lower monthly costs',
        'Higher upfront investment',
        'Better long-term value',
        'Limited flexibility',
        'Improved quality of life',
        'Increased maintenance requirements',
        'Better location access',
        'Higher insurance costs',
      ];
      
      final count = 3 + random.nextInt(8); // 3-10 suggestions
      final selected = <String>[];
      
      for (int i = 0; i < count; i++) {
        selected.add(suggestions[random.nextInt(suggestions.length)]);
      }
      
      return selected;
    }

    /// Creates a factor from a suggestion
    Factor createFactorFromSuggestion(String suggestion, int index) {
      return Factor(
        id: 'factor_suggestion_$index',
        description: suggestion,
        weight: 1 + random.nextInt(5), // 1-5
        impact: random.nextBool() ? 1 : -1, // +1 or -1
      );
    }

    testWidgets('Property: AI suggestions can be converted to factors', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        final mockAIService = MockAIService(mockSuggestions: suggestions);
        
        // Test suggestion conversion
        final convertedFactors = <Factor>[];
        
        for (int j = 0; j < suggestions.length; j++) {
          final suggestion = suggestions[j];
          final factor = createFactorFromSuggestion(suggestion, j);
          convertedFactors.add(factor);
          
          // Property: Suggestion should be converted to valid factor
          expect(factor.description, equals(suggestion));
          expect(factor.weight, inInclusiveRange(1, 5));
          expect(factor.impact, isIn([1, -1]));
          expect(factor.id, isNotEmpty);
          
          // Property: Factor should pass validation
          expect(factor.validate(), isNull);
          expect(factor.isValid, isTrue);
        }
        
        // Property: All suggestions should be convertible
        expect(convertedFactors.length, equals(suggestions.length));
        
        // Property: Each converted factor should be unique
        final factorIds = convertedFactors.map((f) => f.id).toSet();
        expect(factorIds.length, equals(convertedFactors.length));
      }
    });

    testWidgets('Property: AI suggestion widget displays suggestions correctly', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                content: suggestions.join('\n'),
                isLoading: false,
              ),
            ),
          ),
        );

        // Property: Suggestions card should display AI suggestions title
        expect(find.text('AI Suggestions'), findsOneWidget);
        
        // Property: Suggestions card should display subtitle
        expect(find.text('Factors to consider for your decision'), findsOneWidget);
        
        // Property: Suggestions content should be displayed
        expect(find.text(suggestions.join('\n')), findsOneWidget);
        
        // Property: Suggestions icon should be present
        expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
      }
    });

    testWidgets('Property: AI suggestion loading states work correctly', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        // Test loading state
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                isLoading: true,
              ),
            ),
          ),
        );

        // Property: Loading state should show progress indicator
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        
        // Property: Loading state should show appropriate message
        expect(find.text('AI is generating suggestions...'), findsOneWidget);
        
        // Property: Loading state should not show content
        expect(find.text('AI Suggestions'), findsOneWidget); // Title still visible
      }
    });

    testWidgets('Property: AI suggestion error states are handled gracefully', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final errorMessage = 'Failed to generate suggestions: Network error';
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                error: errorMessage,
                onRetry: () {}, // Provide retry callback
              ),
            ),
          ),
        );

        // Property: Error state should show error message
        expect(find.text(errorMessage), findsOneWidget);
        
        // Property: Error state should show error icon
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        
        // Property: Error state should show retry button
        expect(find.text('Try Again'), findsOneWidget);
        expect(find.byIcon(Icons.refresh), findsOneWidget);
        
        // Property: Error state should show failure title
        expect(find.text('AI Processing Failed'), findsOneWidget);
      }
    });

    testWidgets('Property: Empty AI suggestions are handled correctly', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                content: null, // No content
                isLoading: false,
              ),
            ),
          ),
        );

        // Property: Empty state should show appropriate message
        expect(find.text('No suggestions available yet.\nTap refresh to get AI suggestions.'), findsOneWidget);
        
        // Property: Empty state should show lightbulb icon
        expect(find.byIcon(Icons.lightbulb_outline), findsAtLeastNWidgets(1));
        
        // Property: Title should still be visible
        expect(find.text('AI Suggestions'), findsOneWidget);
      }
    });

    testWidgets('Property: AI suggestion refresh functionality works', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        bool refreshCalled = false;
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                content: 'Initial suggestions',
                onRefresh: () {
                  refreshCalled = true;
                },
              ),
            ),
          ),
        );

        // Property: Refresh button should be present
        expect(find.byIcon(Icons.refresh), findsOneWidget);
        
        // Tap refresh button
        await tester.tap(find.byIcon(Icons.refresh));
        await tester.pump();
        
        // Property: Refresh callback should be called
        expect(refreshCalled, isTrue);
      }
    });

    testWidgets('Property: AI suggestions integrate with factor validation', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        
        // Convert suggestions to factors and validate
        for (int j = 0; j < suggestions.length; j++) {
          final suggestion = suggestions[j];
          
          // Test valid factor creation from suggestion
          final validFactor = Factor(
            id: 'factor_$j',
            description: suggestion,
            weight: 3, // Valid weight
            impact: 1, // Valid impact
          );
          
          // Property: Valid factor from suggestion should pass validation
          expect(validFactor.validate(), isNull);
          expect(validFactor.isValid, isTrue);
          expect(validFactor.description, equals(suggestion));
          
          // Test invalid factor creation (empty description)
          final invalidFactor = Factor(
            id: 'factor_invalid_$j',
            description: '', // Invalid: empty description
            weight: 3,
            impact: 1,
          );
          
          // Property: Invalid factor should fail validation
          expect(invalidFactor.validate(), isNotNull);
          expect(invalidFactor.isValid, isFalse);
        }
      }
    });

    testWidgets('Property: AI suggestions persist correctly when added to options', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        final factors = <Factor>[];
        
        // Convert suggestions to factors
        for (int j = 0; j < suggestions.length; j++) {
          final factor = createFactorFromSuggestion(suggestions[j], j);
          factors.add(factor);
        }
        
        // Create option with factors from suggestions
        final option = Option(
          id: 'option_$i',
          title: 'Test Option',
          factors: factors,
        );
        
        // Property: Option should contain all factors from suggestions
        expect(option.factors.length, equals(suggestions.length));
        
        for (int j = 0; j < suggestions.length; j++) {
          final factor = option.factors[j];
          final originalSuggestion = suggestions[j];
          
          // Property: Factor description should match original suggestion
          expect(factor.description, equals(originalSuggestion));
          
          // Property: Factor should be valid
          expect(factor.validate(), isNull);
          expect(factor.isValid, isTrue);
        }
        
        // Property: Option should calculate score correctly
        final expectedScore = factors.fold(0, (sum, factor) => sum + (factor.weight * factor.impact));
        expect(option.calculatedScore, equals(expectedScore));
        
        // Property: Option should be valid
        expect(option.validate(), isNull);
        expect(option.isValid, isTrue);
      }
    });

    testWidgets('Property: AI suggestion integration handles text input and output only', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final decisionTitle = generateValidDecisionTitle();
        final suggestions = generateMockSuggestions();
        final mockAIService = MockAIService(mockSuggestions: suggestions);
        
        // Property: AI service should accept text input (decision title)
        expect(decisionTitle, isA<String>());
        expect(decisionTitle.trim(), isNotEmpty);
        
        // Property: AI service should return text output (suggestions list)
        final result = await mockAIService.generateSuggestions(decisionTitle);
        expect(result, isA<List<String>>());
        
        for (final suggestion in result) {
          // Property: Each suggestion should be text
          expect(suggestion, isA<String>());
          expect(suggestion.trim(), isNotEmpty);
        }
        
        // Property: Suggestions should be convertible to factors (text-based)
        for (int j = 0; j < result.length; j++) {
          final suggestion = result[j];
          final factor = Factor(
            id: 'factor_$j',
            description: suggestion, // Text input
            weight: 3,
            impact: 1,
          );
          
          // Property: Factor creation should succeed with text input
          expect(factor.description, equals(suggestion));
          expect(factor.validate(), isNull);
        }
      }
    });

    testWidgets('Property: AI suggestion widget supports collapsible mode', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                content: suggestions.join('\n'),
                isCollapsible: true,
                initiallyExpanded: false,
              ),
            ),
          ),
        );

        // Property: Collapsible card should use ExpansionTile
        expect(find.byType(ExpansionTile), findsOneWidget);
        
        // Property: Title should be visible even when collapsed
        expect(find.text('AI Suggestions'), findsOneWidget);
        
        // Property: Subtitle should be visible
        expect(find.text('Factors to consider for your decision'), findsOneWidget);
        
        // Property: Icon should be present
        expect(find.byIcon(Icons.lightbulb_outline), findsOneWidget);
      }
    });

    testWidgets('Property: AI suggestion actions are properly integrated', (WidgetTester tester) async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final suggestions = generateMockSuggestions();
        bool actionCalled = false;
        
        final actionButton = ElevatedButton(
          onPressed: () {
            actionCalled = true;
          },
          child: const Text('Add All'),
        );
        
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AIInsightCard.suggestions(
                content: suggestions.join('\n'),
                actions: [actionButton],
              ),
            ),
          ),
        );

        // Property: Action button should be present
        expect(find.text('Add All'), findsOneWidget);
        
        // Tap the action button
        await tester.tap(find.text('Add All'));
        await tester.pump();
        
        // Property: Action callback should be called
        expect(actionCalled, isTrue);
      }
    });
  });
}