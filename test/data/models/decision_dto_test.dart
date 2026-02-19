import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/data/models/models.dart';

void main() {
  group('DecisionDTO', () {
    late Decision testDecision;
    late DecisionDTO testDecisionDTO;

    setUp(() {
      final factor1 = Factor(
        id: 'factor1',
        description: 'Test factor 1',
        weight: 3,
        impact: 1,
      );

      final factor2 = Factor(
        id: 'factor2',
        description: 'Test factor 2',
        weight: 2,
        impact: -1,
      );

      final option1 = Option(
        id: 'option1',
        title: 'Option 1',
        factors: [factor1],
      );

      final option2 = Option(
        id: 'option2',
        title: 'Option 2',
        factors: [factor2],
      );

      testDecision = Decision(
        id: 'decision1',
        title: 'Test Decision',
        userId: 'user1',
        options: [option1, option2],
        createdAt: DateTime(2024, 1, 1),
        updatedAt: DateTime(2024, 1, 2),
      );

      testDecisionDTO = DecisionDTO.fromEntity(testDecision);
    });

    test('should convert from entity correctly', () {
      expect(testDecisionDTO.id, equals('decision1'));
      expect(testDecisionDTO.title, equals('Test Decision'));
      expect(testDecisionDTO.userId, equals('user1'));
      expect(testDecisionDTO.options.length, equals(2));
      expect(testDecisionDTO.options[0].title, equals('Option 1'));
      expect(testDecisionDTO.options[1].title, equals('Option 2'));
    });

    test('should convert to entity correctly', () {
      final convertedDecision = testDecisionDTO.toEntity();
      
      expect(convertedDecision.id, equals(testDecision.id));
      expect(convertedDecision.title, equals(testDecision.title));
      expect(convertedDecision.userId, equals(testDecision.userId));
      expect(convertedDecision.options.length, equals(testDecision.options.length));
      expect(convertedDecision.options[0].title, equals(testDecision.options[0].title));
      expect(convertedDecision.options[1].title, equals(testDecision.options[1].title));
    });

    test('should convert to Firestore map correctly', () {
      final firestoreMap = testDecisionDTO.toFirestore();
      
      expect(firestoreMap['title'], equals('Test Decision'));
      expect(firestoreMap['userId'], equals('user1'));
      expect(firestoreMap['options'], isA<List>());
      expect(firestoreMap['createdAt'], isA<Timestamp>());
      expect(firestoreMap['updatedAt'], isA<Timestamp>());
      
      final options = firestoreMap['options'] as List;
      expect(options.length, equals(2));
      expect(options[0]['title'], equals('Option 1'));
      expect(options[1]['title'], equals('Option 2'));
    });

    test('should handle empty options list', () {
      final emptyDecision = testDecision.copyWith(options: []);
      final emptyDecisionDTO = DecisionDTO.fromEntity(emptyDecision);
      
      expect(emptyDecisionDTO.options.length, equals(0));
      
      final firestoreMap = emptyDecisionDTO.toFirestore();
      expect(firestoreMap['options'], equals([]));
      
      final convertedBack = emptyDecisionDTO.toEntity();
      expect(convertedBack.options.length, equals(0));
    });

    test('should handle null ID correctly', () {
      final decisionWithoutId = testDecision.copyWith(id: '');
      final dtoWithoutId = DecisionDTO.fromEntity(decisionWithoutId);
      
      expect(dtoWithoutId.id, isNull);
      
      final convertedBack = dtoWithoutId.toEntity();
      expect(convertedBack.id, equals(''));
    });
  });
}