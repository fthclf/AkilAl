import 'package:flutter_test/flutter_test.dart';
import 'package:akilal/domain/entities/entities.dart';
import 'package:akilal/domain/services/scoring_service.dart';

void main() {
  group('ScoringService', () {
    late ScoringService scoringService;

    setUp(() {
      scoringService = ScoringService();
    });

    group('calculateOptionScore', () {
      test('returns 0 for empty factors list', () {
        final score = scoringService.calculateOptionScore([]);
        expect(score, equals(0));
      });

      test('calculates correct score for single factor', () {
        final factor = Factor(
          id: '1',
          description: 'Test factor',
          weight: 3,
          impact: 1,
        );
        final score = scoringService.calculateOptionScore([factor]);
        expect(score, equals(3)); // 3 * 1 = 3
      });

      test('calculates correct score for multiple factors', () {
        final factors = [
          Factor(id: '1', description: 'Pro factor', weight: 4, impact: 1),
          Factor(id: '2', description: 'Con factor', weight: 2, impact: -1),
          Factor(id: '3', description: 'Another pro', weight: 3, impact: 1),
        ];
        final score = scoringService.calculateOptionScore(factors);
        expect(score, equals(5)); // (4*1) + (2*-1) + (3*1) = 4 - 2 + 3 = 5
      });

      test('handles negative scores correctly', () {
        final factors = [
          Factor(id: '1', description: 'Small pro', weight: 1, impact: 1),
          Factor(id: '2', description: 'Big con', weight: 5, impact: -1),
        ];
        final score = scoringService.calculateOptionScore(factors);
        expect(score, equals(-4)); // (1*1) + (5*-1) = 1 - 5 = -4
      });

      // Edge case tests for requirement 4.4
      group('edge cases', () {
        test('handles extreme positive weight and impact combinations', () {
          final factors = [
            Factor(id: '1', description: 'Max pro', weight: 5, impact: 1),
            Factor(id: '2', description: 'Max pro 2', weight: 5, impact: 1),
            Factor(id: '3', description: 'Max pro 3', weight: 5, impact: 1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(15)); // (5*1) + (5*1) + (5*1) = 15
        });

        test('handles extreme negative weight and impact combinations', () {
          final factors = [
            Factor(id: '1', description: 'Max con', weight: 5, impact: -1),
            Factor(id: '2', description: 'Max con 2', weight: 5, impact: -1),
            Factor(id: '3', description: 'Max con 3', weight: 5, impact: -1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(-15)); // (5*-1) + (5*-1) + (5*-1) = -15
        });

        test('handles mixed extreme weight and impact combinations', () {
          final factors = [
            Factor(id: '1', description: 'Max pro', weight: 5, impact: 1),
            Factor(id: '2', description: 'Min con', weight: 1, impact: -1),
            Factor(id: '3', description: 'Max con', weight: 5, impact: -1),
            Factor(id: '4', description: 'Min pro', weight: 1, impact: 1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(0)); // (5*1) + (1*-1) + (5*-1) + (1*1) = 5 - 1 - 5 + 1 = 0
        });

        test('handles minimum weight with positive impact', () {
          final factors = [
            Factor(id: '1', description: 'Min pro', weight: 1, impact: 1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(1)); // (1*1) = 1
        });

        test('handles minimum weight with negative impact', () {
          final factors = [
            Factor(id: '1', description: 'Min con', weight: 1, impact: -1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(-1)); // (1*-1) = -1
        });

        test('handles maximum weight with positive impact', () {
          final factors = [
            Factor(id: '1', description: 'Max pro', weight: 5, impact: 1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(5)); // (5*1) = 5
        });

        test('handles maximum weight with negative impact', () {
          final factors = [
            Factor(id: '1', description: 'Max con', weight: 5, impact: -1),
          ];
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(-5)); // (5*-1) = -5
        });

        test('handles large number of factors with alternating impacts', () {
          final factors = <Factor>[];
          for (int i = 1; i <= 10; i++) {
            factors.add(Factor(
              id: i.toString(),
              description: 'Factor $i',
              weight: 3,
              impact: i % 2 == 1 ? 1 : -1, // Alternating +1, -1
            ));
          }
          final score = scoringService.calculateOptionScore(factors);
          expect(score, equals(0)); // 5 pros (3*1) + 5 cons (3*-1) = 15 - 15 = 0
        });
      });
    });

    group('getBestOption', () {
      test('throws ArgumentError for empty options list', () {
        expect(
          () => scoringService.getBestOption([]),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('returns single option when only one exists', () {
        final option = Option(
          id: '1',
          title: 'Only option',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final best = scoringService.getBestOption([option]);
        expect(best, equals(option));
      });

      test('returns option with highest score', () {
        final option1 = Option(
          id: '1',
          title: 'Lower score',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 2, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Higher score',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        final best = scoringService.getBestOption([option1, option2]);
        expect(best, equals(option2));
        expect(best.calculatedScore, equals(4));
      });

      test('returns first option when scores are tied', () {
        final option1 = Option(
          id: '1',
          title: 'First option',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Second option',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final best = scoringService.getBestOption([option1, option2]);
        expect(best, equals(option1));
      });

      // Edge case tests for getBestOption with extreme combinations
      group('getBestOption edge cases', () {
        test('returns option with highest extreme positive score', () {
          final option1 = Option(
            id: '1',
            title: 'Moderate score',
            factors: [
              Factor(id: '1', description: 'Pro', weight: 3, impact: 1),
            ], // Score: 3
          );
          final option2 = Option(
            id: '2',
            title: 'Extreme positive',
            factors: [
              Factor(id: '2', description: 'Max pro', weight: 5, impact: 1),
              Factor(id: '3', description: 'Max pro 2', weight: 5, impact: 1),
              Factor(id: '4', description: 'Max pro 3', weight: 5, impact: 1),
            ], // Score: 15
          );
          final best = scoringService.getBestOption([option1, option2]);
          expect(best, equals(option2));
          expect(best.calculatedScore, equals(15));
        });

        test('returns option with least negative score when all are negative', () {
          final option1 = Option(
            id: '1',
            title: 'Very negative',
            factors: [
              Factor(id: '1', description: 'Max con', weight: 5, impact: -1),
              Factor(id: '2', description: 'Max con 2', weight: 5, impact: -1),
            ], // Score: -10
          );
          final option2 = Option(
            id: '2',
            title: 'Less negative',
            factors: [
              Factor(id: '3', description: 'Con', weight: 2, impact: -1),
            ], // Score: -2
          );
          final best = scoringService.getBestOption([option1, option2]);
          expect(best, equals(option2));
          expect(best.calculatedScore, equals(-2));
        });

        test('returns option with zero score when competing with negative scores', () {
          final option1 = Option(
            id: '1',
            title: 'Negative score',
            factors: [
              Factor(id: '1', description: 'Con', weight: 3, impact: -1),
            ], // Score: -3
          );
          final option2 = Option(
            id: '2',
            title: 'Zero score',
            factors: [], // Score: 0
          );
          final option3 = Option(
            id: '3',
            title: 'More negative',
            factors: [
              Factor(id: '2', description: 'Big con', weight: 5, impact: -1),
            ], // Score: -5
          );
          final best = scoringService.getBestOption([option1, option2, option3]);
          expect(best, equals(option2));
          expect(best.calculatedScore, equals(0));
        });

        test('handles complex mixed factor scenarios', () {
          final option1 = Option(
            id: '1',
            title: 'Mixed factors 1',
            factors: [
              Factor(id: '1', description: 'Big pro', weight: 5, impact: 1),
              Factor(id: '2', description: 'Small con', weight: 1, impact: -1),
              Factor(id: '3', description: 'Medium pro', weight: 3, impact: 1),
            ], // Score: (5*1) + (1*-1) + (3*1) = 7
          );
          final option2 = Option(
            id: '2',
            title: 'Mixed factors 2',
            factors: [
              Factor(id: '4', description: 'Medium pro', weight: 4, impact: 1),
              Factor(id: '5', description: 'Big con', weight: 5, impact: -1),
              Factor(id: '6', description: 'Big pro', weight: 5, impact: 1),
            ], // Score: (4*1) + (5*-1) + (5*1) = 4
          );
          final best = scoringService.getBestOption([option1, option2]);
          expect(best, equals(option1));
          expect(best.calculatedScore, equals(7));
        });
      });
    });

    group('hasTie', () {
      test('returns false for empty options list', () {
        expect(scoringService.hasTie([]), isFalse);
      });

      test('returns false for single option', () {
        final option = Option(
          id: '1',
          title: 'Only option',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        expect(scoringService.hasTie([option]), isFalse);
      });

      test('returns false when no tie exists', () {
        final option1 = Option(
          id: '1',
          title: 'Lower score',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 2, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Higher score',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        expect(scoringService.hasTie([option1, option2]), isFalse);
      });

      test('returns true when tie exists', () {
        final option1 = Option(
          id: '1',
          title: 'First option',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Second option',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        expect(scoringService.hasTie([option1, option2]), isTrue);
      });

      test('returns true when multiple options tie for highest score', () {
        final option1 = Option(
          id: '1',
          title: 'Tied for first',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Lower score',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 2, impact: 1),
          ],
        );
        final option3 = Option(
          id: '3',
          title: 'Also tied for first',
          factors: [
            Factor(id: '3', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        expect(scoringService.hasTie([option1, option2, option3]), isTrue);
      });

      // Edge case tests for tie scenarios
      group('tie edge cases', () {
        test('returns true when all options have identical zero scores', () {
          final option1 = Option(
            id: '1',
            title: 'Zero score 1',
            factors: [], // Empty factors = score 0
          );
          final option2 = Option(
            id: '2',
            title: 'Zero score 2',
            factors: [], // Empty factors = score 0
          );
          final option3 = Option(
            id: '3',
            title: 'Zero score 3',
            factors: [], // Empty factors = score 0
          );
          expect(scoringService.hasTie([option1, option2, option3]), isTrue);
        });

        test('returns true when all options have identical negative scores', () {
          final option1 = Option(
            id: '1',
            title: 'Negative score 1',
            factors: [
              Factor(id: '1', description: 'Con', weight: 3, impact: -1),
            ],
          );
          final option2 = Option(
            id: '2',
            title: 'Negative score 2',
            factors: [
              Factor(id: '2', description: 'Con', weight: 3, impact: -1),
            ],
          );
          expect(scoringService.hasTie([option1, option2]), isTrue);
        });

        test('returns true when options have complex identical scores', () {
          final option1 = Option(
            id: '1',
            title: 'Complex score 1',
            factors: [
              Factor(id: '1', description: 'Pro', weight: 5, impact: 1),
              Factor(id: '2', description: 'Con', weight: 2, impact: -1),
            ], // Score: (5*1) + (2*-1) = 3
          );
          final option2 = Option(
            id: '2',
            title: 'Complex score 2',
            factors: [
              Factor(id: '3', description: 'Pro', weight: 4, impact: 1),
              Factor(id: '4', description: 'Con', weight: 1, impact: -1),
            ], // Score: (4*1) + (1*-1) = 3
          );
          expect(scoringService.hasTie([option1, option2]), isTrue);
        });

        test('returns true when multiple options tie with extreme scores', () {
          final option1 = Option(
            id: '1',
            title: 'Extreme positive 1',
            factors: [
              Factor(id: '1', description: 'Max pro', weight: 5, impact: 1),
              Factor(id: '2', description: 'Max pro 2', weight: 5, impact: 1),
            ], // Score: 10
          );
          final option2 = Option(
            id: '2',
            title: 'Extreme positive 2',
            factors: [
              Factor(id: '3', description: 'Max pro 3', weight: 5, impact: 1),
              Factor(id: '4', description: 'Max pro 4', weight: 5, impact: 1),
            ], // Score: 10
          );
          final option3 = Option(
            id: '3',
            title: 'Lower score',
            factors: [
              Factor(id: '5', description: 'Pro', weight: 3, impact: 1),
            ], // Score: 3
          );
          expect(scoringService.hasTie([option1, option2, option3]), isTrue);
        });

        test('returns false when options have different extreme scores', () {
          final option1 = Option(
            id: '1',
            title: 'Max positive',
            factors: [
              Factor(id: '1', description: 'Max pro', weight: 5, impact: 1),
              Factor(id: '2', description: 'Max pro 2', weight: 5, impact: 1),
            ], // Score: 10
          );
          final option2 = Option(
            id: '2',
            title: 'Max negative',
            factors: [
              Factor(id: '3', description: 'Max con', weight: 5, impact: -1),
              Factor(id: '4', description: 'Max con 2', weight: 5, impact: -1),
            ], // Score: -10
          );
          expect(scoringService.hasTie([option1, option2]), isFalse);
        });
      });
    });

    group('generateRecommendation', () {
      test('handles empty decision', () {
        final decision = Decision(
          id: '1',
          title: 'Empty decision',
          userId: 'user1',
          options: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final recommendation = scoringService.generateRecommendation(decision);
        expect(recommendation, contains('No options available'));
      });

      test('handles single option', () {
        final option = Option(
          id: '1',
          title: 'Only choice',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final decision = Decision(
          id: '1',
          title: 'Single option decision',
          userId: 'user1',
          options: [option],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final recommendation = scoringService.generateRecommendation(decision);
        expect(recommendation, contains('Only one option available'));
        expect(recommendation, contains('Only choice'));
        expect(recommendation, contains('3'));
      });

      test('recommends best option when clear winner exists', () {
        final option1 = Option(
          id: '1',
          title: 'Lower option',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 2, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Better option',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 5, impact: 1),
          ],
        );
        final decision = Decision(
          id: '1',
          title: 'Clear winner decision',
          userId: 'user1',
          options: [option1, option2],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final recommendation = scoringService.generateRecommendation(decision);
        expect(recommendation, contains('Recommended option'));
        expect(recommendation, contains('Better option'));
        expect(recommendation, contains('5'));
        expect(recommendation, contains('3 points higher'));
      });

      test('handles tie situation', () {
        final option1 = Option(
          id: '1',
          title: 'First tied',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Second tied',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 3, impact: 1),
          ],
        );
        final decision = Decision(
          id: '1',
          title: 'Tied decision',
          userId: 'user1',
          options: [option1, option2],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final recommendation = scoringService.generateRecommendation(decision);
        expect(recommendation, contains('All options are tied'));
        expect(recommendation, contains('First tied'));
        expect(recommendation, contains('Second tied'));
      });

      test('handles partial tie situation', () {
        final option1 = Option(
          id: '1',
          title: 'Tied for first',
          factors: [
            Factor(id: '1', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        final option2 = Option(
          id: '2',
          title: 'Lower score',
          factors: [
            Factor(id: '2', description: 'Factor', weight: 2, impact: 1),
          ],
        );
        final option3 = Option(
          id: '3',
          title: 'Also tied for first',
          factors: [
            Factor(id: '3', description: 'Factor', weight: 4, impact: 1),
          ],
        );
        final decision = Decision(
          id: '1',
          title: 'Partial tie decision',
          userId: 'user1',
          options: [option1, option2, option3],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        final recommendation = scoringService.generateRecommendation(decision);
        expect(recommendation, contains('Tie between 2 options'));
        expect(recommendation, contains('Tied for first'));
        expect(recommendation, contains('Also tied for first'));
      });
    });
  });
}