import 'package:flutter_test/flutter_test.dart';
import '../../../lib/core/network/conflict_resolution_service.dart';
import '../../../lib/domain/entities/decision.dart';
import '../../../lib/domain/entities/option.dart';
import '../../../lib/domain/entities/factor.dart';

void main() {
  group('ConflictResolutionService', () {
    late ConflictResolutionService service;

    setUp(() {
      service = ConflictResolutionService();
    });

    test('should detect no conflicts when decisions are identical', () {
      final decision1 = _createTestDecision();
      final decision2 = _createTestDecision();

      final hasConflicts = service.hasConflicts(decision1, decision2);

      expect(hasConflicts, false);
    });

    test('should detect title conflicts', () {
      final decision1 = _createTestDecision();
      final decision2 = decision1.copyWith(title: 'Different Title');

      final hasConflicts = service.hasConflicts(decision1, decision2);

      expect(hasConflicts, true);
    });

    test('should resolve title conflicts using smart merge strategy', () {
      final decision1 = _createTestDecision(title: 'Short');
      final decision2 = decision1.copyWith(title: 'Much Longer Title');

      final resolution = service.resolveDecisionConflict(
        localDecision: decision1,
        remoteDecision: decision2,
        strategy: ConflictResolutionStrategy.smartMerge,
      );

      expect(resolution.hasConflicts, true);
      expect(resolution.resolvedDecision.title, 'Much Longer Title');
      expect(resolution.conflicts.length, 1);
      expect(resolution.conflicts.first.type, ConflictType.titleChange);
    });

    test('should resolve factor conflicts using smart merge strategy', () {
      final factor1 = Factor(
        id: 'factor1',
        description: 'Short desc',
        weight: 3,
        impact: 1,
      );
      final factor2 = factor1.copyWith(
        description: 'Much longer and more detailed description',
        weight: 4,
      );

      final option1 = Option(
        id: 'option1',
        title: 'Option 1',
        factors: [factor1],
      );
      final option2 = option1.copyWith(factors: [factor2]);

      final decision1 = _createTestDecision(options: [option1]);
      final decision2 = decision1.copyWith(options: [option2]);

      final resolution = service.resolveDecisionConflict(
        localDecision: decision1,
        remoteDecision: decision2,
        strategy: ConflictResolutionStrategy.smartMerge,
      );

      expect(resolution.hasConflicts, true);
      expect(resolution.resolvedDecision.options.first.factors.first.weight, 4);
      expect(resolution.resolvedDecision.options.first.factors.first.description,
          'Much longer and more detailed description');
    });

    test('should handle added options correctly', () {
      final decision1 = _createTestDecision();
      final newOption = Option(
        id: 'new_option',
        title: 'New Option',
        factors: [],
      );
      final decision2 = decision1.copyWith(
        options: [...decision1.options, newOption],
      );

      final resolution = service.resolveDecisionConflict(
        localDecision: decision1,
        remoteDecision: decision2,
        strategy: ConflictResolutionStrategy.smartMerge,
      );

      expect(resolution.hasConflicts, true);
      expect(resolution.resolvedDecision.options.length, 2);
      expect(resolution.conflicts.any((c) => c.type == ConflictType.optionAdded), true);
    });

    test('should provide meaningful conflict summary', () {
      final decision1 = _createTestDecision(title: 'Original Title');
      final decision2 = decision1.copyWith(title: 'Modified Title');

      final resolution = service.resolveDecisionConflict(
        localDecision: decision1,
        remoteDecision: decision2,
        strategy: ConflictResolutionStrategy.smartMerge,
      );

      expect(resolution.conflictSummary, contains('title change'));
    });
  });
}

Decision _createTestDecision({
  String? title,
  List<Option>? options,
}) {
  return Decision(
    id: 'test_decision',
    title: title ?? 'Test Decision',
    userId: 'test_user',
    options: options ?? [
      Option(
        id: 'option1',
        title: 'Option 1',
        factors: [
          Factor(
            id: 'factor1',
            description: 'Test factor',
            weight: 3,
            impact: 1,
          ),
        ],
      ),
    ],
    createdAt: DateTime(2024, 1, 1),
    updatedAt: DateTime(2024, 1, 1),
  );
}