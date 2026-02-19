// Feature: ai-decision-assistant, Property 2: Empty Input Rejection
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/usecases/usecases.dart';
import 'package:akilal/domain/repositories/repositories.dart';
import 'package:akilal/domain/services/services.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'dart:math';

/// Mock repository for testing
class MockDecisionRepository implements DecisionRepository {
  @override
  Future<List<Decision>> getUserDecisions(String userId) async => [];
  
  @override
  Future<Decision> createDecision(Decision decision) async => decision;
  
  @override
  Future<Decision> updateDecision(Decision decision) async => decision;
  
  @override
  Future<void> deleteDecision(String decisionId) async {}
  
  @override
  Future<Decision> getDecision(String decisionId) async {
    throw StateError('Decision not found');
  }
  
  @override
  Stream<Decision> watchDecision(String decisionId) => Stream.empty();
  
  @override
  Future<bool> decisionExists(String decisionId) async => false;
}

/// Mock AI service for testing
class MockAIService implements AIService {
  @override
  Future<List<String>> generateSuggestions(String decisionTitle) async => [];
  
  @override
  Future<String> explainDecision(Decision decision) async => 'Mock explanation';
  
  @override
  Future<List<String>> detectIssues(Decision decision) async => [];
  
  @override
  Future<bool> isAvailable() async => true;
  
  @override
  Future<String> getCurrentModel() async => 'Mock Model';
}

void main() {
  group('Property 2: Empty Input Rejection', () {
    late MockDecisionRepository mockRepository;
    late MockAIService mockAIService;
    late CreateDecisionUseCase createDecisionUseCase;
    late UpdateDecisionUseCase updateDecisionUseCase;
    late DeleteDecisionUseCase deleteDecisionUseCase;
    late GetUserDecisionsUseCase getUserDecisionsUseCase;
    late GenerateAISuggestionsUseCase generateAISuggestionsUseCase;
    
    final random = Random();
    
    setUp(() {
      mockRepository = MockDecisionRepository();
      mockAIService = MockAIService();
      createDecisionUseCase = CreateDecisionUseCase(mockRepository);
      updateDecisionUseCase = UpdateDecisionUseCase(mockRepository);
      deleteDecisionUseCase = DeleteDecisionUseCase(mockRepository);
      getUserDecisionsUseCase = GetUserDecisionsUseCase(mockRepository);
      generateAISuggestionsUseCase = GenerateAISuggestionsUseCase(mockAIService);
    });
    
    /// Generates various types of empty or whitespace-only strings
    String generateEmptyString() {
      final emptyTypes = [
        '', // Completely empty
        ' ', // Single space
        '  ', // Multiple spaces
        '\t', // Tab
        '\n', // Newline
        '\r', // Carriage return
        '   \t  \n  ', // Mixed whitespace
      ];
      
      return emptyTypes[random.nextInt(emptyTypes.length)];
    }
    
    /// Generates a valid non-empty string
    String generateValidString() {
      final validStrings = [
        'Valid decision title',
        'Test decision ${random.nextInt(1000)}',
        'A meaningful decision name',
        'Decision with numbers 123',
        'Decision-with-dashes',
        'Decision_with_underscores',
      ];
      
      return validStrings[random.nextInt(validStrings.length)];
    }
    
    /// Generates a valid user ID
    String generateValidUserId() {
      return 'user_${random.nextInt(10000)}';
    }
    
    test('Property: CreateDecisionUseCase rejects empty decision titles', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyTitle = generateEmptyString();
        final validUserId = generateValidUserId();
        
        // Property: Empty or whitespace-only titles should be rejected
        expect(
          () => createDecisionUseCase.execute(
            title: emptyTitle,
            userId: validUserId,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty title "$emptyTitle" should be rejected',
        );
      }
    });
    
    test('Property: CreateDecisionUseCase rejects empty user IDs', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validTitle = generateValidString();
        final emptyUserId = generateEmptyString();
        
        // Property: Empty or whitespace-only user IDs should be rejected
        expect(
          () => createDecisionUseCase.execute(
            title: validTitle,
            userId: emptyUserId,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty user ID "$emptyUserId" should be rejected',
        );
      }
    });
    
    test('Property: CreateDecisionUseCase accepts valid non-empty inputs', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validTitle = generateValidString();
        final validUserId = generateValidUserId();
        
        // Property: Valid non-empty inputs should be accepted
        expect(
          () => createDecisionUseCase.execute(
            title: validTitle,
            userId: validUserId,
          ),
          returnsNormally,
          reason: 'Valid inputs should be accepted: title="$validTitle", userId="$validUserId"',
        );
      }
    });
    
    test('Property: UpdateDecisionUseCase rejects empty decision titles', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyTitle = generateEmptyString();
        final validDecisionId = 'decision_$i';
        
        // Property: Empty or whitespace-only titles should be rejected
        expect(
          () => updateDecisionUseCase.updateTitle(
            decisionId: validDecisionId,
            newTitle: emptyTitle,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty title "$emptyTitle" should be rejected',
        );
      }
    });
    
    test('Property: DeleteDecisionUseCase rejects empty decision IDs', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyDecisionId = generateEmptyString();
        final validUserId = generateValidUserId();
        
        // Property: Empty or whitespace-only decision IDs should be rejected
        expect(
          () => deleteDecisionUseCase.execute(
            decisionId: emptyDecisionId,
            userId: validUserId,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty decision ID "$emptyDecisionId" should be rejected',
        );
      }
    });
    
    test('Property: DeleteDecisionUseCase rejects empty user IDs', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validDecisionId = 'decision_$i';
        final emptyUserId = generateEmptyString();
        
        // Property: Empty or whitespace-only user IDs should be rejected
        expect(
          () => deleteDecisionUseCase.execute(
            decisionId: validDecisionId,
            userId: emptyUserId,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty user ID "$emptyUserId" should be rejected',
        );
      }
    });
    
    test('Property: GetUserDecisionsUseCase rejects empty user IDs', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyUserId = generateEmptyString();
        
        // Property: Empty or whitespace-only user IDs should be rejected
        expect(
          () => getUserDecisionsUseCase.execute(emptyUserId),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty user ID "$emptyUserId" should be rejected',
        );
      }
    });
    
    test('Property: GetUserDecisionsUseCase searchByTitle rejects empty search terms', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validUserId = generateValidUserId();
        final emptySearchTerm = generateEmptyString();
        
        // Property: Empty or whitespace-only search terms should be rejected
        expect(
          () => getUserDecisionsUseCase.searchByTitle(
            userId: validUserId,
            searchTerm: emptySearchTerm,
          ),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty search term "$emptySearchTerm" should be rejected',
        );
      }
    });
    
    test('Property: GenerateAISuggestionsUseCase rejects empty decision titles', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyTitle = generateEmptyString();
        
        // Property: Empty or whitespace-only decision titles should be rejected
        expect(
          () => generateAISuggestionsUseCase.execute(emptyTitle),
          throwsA(isA<ArgumentError>()),
          reason: 'Empty decision title "$emptyTitle" should be rejected',
        );
      }
    });
    
    test('Property: Factor entity rejects empty descriptions', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyDescription = generateEmptyString();
        final validWeight = 1 + random.nextInt(5);
        final validImpact = random.nextBool() ? 1 : -1;
        
        final factor = Factor(
          id: 'factor_$i',
          description: emptyDescription,
          weight: validWeight,
          impact: validImpact,
        );
        
        // Property: Factors with empty descriptions should be invalid
        expect(factor.validate(), isNotNull,
          reason: 'Factor with empty description "$emptyDescription" should be invalid');
        expect(factor.isValid, isFalse,
          reason: 'Factor with empty description should be marked as invalid');
      }
    });
    
    test('Property: Option entity rejects empty titles', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyTitle = generateEmptyString();
        
        final option = Option(
          id: 'option_$i',
          title: emptyTitle,
          factors: [],
        );
        
        // Property: Options with empty titles should be invalid
        expect(option.validate(), isNotNull,
          reason: 'Option with empty title "$emptyTitle" should be invalid');
        expect(option.isValid, isFalse,
          reason: 'Option with empty title should be marked as invalid');
      }
    });
    
    test('Property: Decision entity rejects empty titles', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final emptyTitle = generateEmptyString();
        final validUserId = generateValidUserId();
        final now = DateTime.now();
        
        final decision = Decision(
          id: 'decision_$i',
          title: emptyTitle,
          userId: validUserId,
          options: [],
          createdAt: now,
          updatedAt: now,
        );
        
        // Property: Decisions with empty titles should be invalid
        expect(decision.validate(), isNotNull,
          reason: 'Decision with empty title "$emptyTitle" should be invalid');
        expect(decision.isValid, isFalse,
          reason: 'Decision with empty title should be marked as invalid');
      }
    });
    
    test('Property: Decision entity rejects empty user IDs', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validTitle = generateValidString();
        final emptyUserId = generateEmptyString();
        final now = DateTime.now();
        
        final decision = Decision(
          id: 'decision_$i',
          title: validTitle,
          userId: emptyUserId,
          options: [],
          createdAt: now,
          updatedAt: now,
        );
        
        // Property: Decisions with empty user IDs should be invalid
        expect(decision.validate(), isNotNull,
          reason: 'Decision with empty user ID "$emptyUserId" should be invalid');
        expect(decision.isValid, isFalse,
          reason: 'Decision with empty user ID should be marked as invalid');
      }
    });
    
    test('Property: Valid non-empty inputs are accepted by all entities', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validTitle = generateValidString();
        final validUserId = generateValidUserId();
        final validDescription = generateValidString();
        final validWeight = 1 + random.nextInt(5);
        final validImpact = random.nextBool() ? 1 : -1;
        final now = DateTime.now();
        
        // Create valid entities
        final factor = Factor(
          id: 'factor_$i',
          description: validDescription,
          weight: validWeight,
          impact: validImpact,
        );
        
        final option = Option(
          id: 'option_$i',
          title: validTitle,
          factors: [factor],
        );
        
        final decision = Decision(
          id: 'decision_$i',
          title: validTitle,
          userId: validUserId,
          options: [option],
          createdAt: now,
          updatedAt: now,
        );
        
        // Property: Valid entities should pass validation
        expect(factor.validate(), isNull,
          reason: 'Valid factor should pass validation');
        expect(factor.isValid, isTrue,
          reason: 'Valid factor should be marked as valid');
          
        expect(option.validate(), isNull,
          reason: 'Valid option should pass validation');
        expect(option.isValid, isTrue,
          reason: 'Valid option should be marked as valid');
          
        expect(decision.validate(), isNull,
          reason: 'Valid decision should pass validation');
        expect(decision.isValid, isTrue,
          reason: 'Valid decision should be marked as valid');
      }
    });
  });
}