// Feature: ai-decision-assistant, Property 6: Factor Validation
import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'dart:math';

void main() {
  group('Property 6: Factor Validation', () {
    final random = Random();
    
    /// Generates a random valid factor for testing
    Factor generateValidFactor() {
      return Factor(
        id: 'factor_${random.nextInt(10000)}',
        description: 'Test factor ${random.nextInt(1000)}',
        weight: 1 + random.nextInt(5), // 1-5
        impact: random.nextBool() ? 1 : -1, // +1 or -1
      );
    }
    
    /// Generates a random invalid factor for testing
    Factor generateInvalidFactor() {
      final invalidType = random.nextInt(4);
      
      switch (invalidType) {
        case 0: // Empty description
          return Factor(
            id: 'factor_${random.nextInt(10000)}',
            description: '',
            weight: 1 + random.nextInt(5),
            impact: random.nextBool() ? 1 : -1,
          );
        case 1: // Invalid weight (too low)
          return Factor(
            id: 'factor_${random.nextInt(10000)}',
            description: 'Test factor ${random.nextInt(1000)}',
            weight: -random.nextInt(10) - 1, // negative or 0
            impact: random.nextBool() ? 1 : -1,
          );
        case 2: // Invalid weight (too high)
          return Factor(
            id: 'factor_${random.nextInt(10000)}',
            description: 'Test factor ${random.nextInt(1000)}',
            weight: 6 + random.nextInt(10), // > 5
            impact: random.nextBool() ? 1 : -1,
          );
        case 3: // Invalid impact
          return Factor(
            id: 'factor_${random.nextInt(10000)}',
            description: 'Test factor ${random.nextInt(1000)}',
            weight: 1 + random.nextInt(5),
            impact: random.nextInt(10) + 2, // not +1 or -1
          );
        default:
          return generateValidFactor();
      }
    }
    
    test('Property: Valid factors should pass validation', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final factor = generateValidFactor();
        
        // Property: Valid factors should have no validation errors
        expect(factor.validate(), isNull, 
          reason: 'Valid factor should pass validation: $factor');
        expect(factor.isValid, isTrue,
          reason: 'Valid factor should be marked as valid: $factor');
      }
    });
    
    test('Property: Invalid factors should fail validation', () {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final factor = generateInvalidFactor();
        
        // Property: Invalid factors should have validation errors
        expect(factor.validate(), isNotNull,
          reason: 'Invalid factor should fail validation: $factor');
        expect(factor.isValid, isFalse,
          reason: 'Invalid factor should be marked as invalid: $factor');
      }
    });
    
    test('Property: Factor weight must be between 1 and 5 inclusive', () {
      for (int i = 0; i < 100; i++) {
        final validWeight = 1 + random.nextInt(5); // 1-5
        final factor = Factor(
          id: 'factor_$i',
          description: 'Test factor $i',
          weight: validWeight,
          impact: random.nextBool() ? 1 : -1,
        );
        
        // Property: Factors with weights 1-5 should be valid
        expect(factor.validate(), isNull,
          reason: 'Factor with weight $validWeight should be valid');
        expect(factor.weight >= 1 && factor.weight <= 5, isTrue,
          reason: 'Factor weight should be between 1 and 5: ${factor.weight}');
      }
    });
    
    test('Property: Factor impact must be exactly +1 or -1', () {
      for (int i = 0; i < 100; i++) {
        final validImpact = random.nextBool() ? 1 : -1;
        final factor = Factor(
          id: 'factor_$i',
          description: 'Test factor $i',
          weight: 1 + random.nextInt(5),
          impact: validImpact,
        );
        
        // Property: Factors with impact +1 or -1 should be valid
        expect(factor.validate(), isNull,
          reason: 'Factor with impact $validImpact should be valid');
        expect(factor.impact == 1 || factor.impact == -1, isTrue,
          reason: 'Factor impact should be +1 or -1: ${factor.impact}');
      }
    });
    
    test('Property: Factor description cannot be empty', () {
      for (int i = 0; i < 100; i++) {
        final nonEmptyDescription = 'Test factor ${random.nextInt(1000)}';
        final factor = Factor(
          id: 'factor_$i',
          description: nonEmptyDescription,
          weight: 1 + random.nextInt(5),
          impact: random.nextBool() ? 1 : -1,
        );
        
        // Property: Factors with non-empty descriptions should be valid
        expect(factor.validate(), isNull,
          reason: 'Factor with non-empty description should be valid');
        expect(factor.description.trim().isNotEmpty, isTrue,
          reason: 'Factor description should not be empty: "${factor.description}"');
      }
    });
    
    test('Property: Score contribution calculation is correct', () {
      for (int i = 0; i < 100; i++) {
        final weight = 1 + random.nextInt(5);
        final impact = random.nextBool() ? 1 : -1;
        final factor = Factor(
          id: 'factor_$i',
          description: 'Test factor $i',
          weight: weight,
          impact: impact,
        );
        
        // Property: Score contribution should equal weight * impact
        final expectedContribution = weight * impact;
        expect(factor.scoreContribution, equals(expectedContribution),
          reason: 'Score contribution should be $weight * $impact = $expectedContribution');
      }
    });
  });
}