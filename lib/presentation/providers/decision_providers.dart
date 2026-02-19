/// Decision-related providers for presentation layer state management
/// 
/// This file contains Riverpod providers for managing decision-related
/// UI state including decision lists, decision details, and decision editing.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/decision.dart';
import '../../domain/entities/option.dart';
import '../../domain/entities/factor.dart';
import '../../domain/usecases/get_user_decisions_usecase.dart';
import '../../domain/services/scoring_service.dart';
import '../../domain/providers/domain_providers.dart';
import '../../data/providers/data_providers.dart';
import 'auth_providers.dart';

/// Provider for the decision list state
/// 
/// This provider manages the list of decisions for the current user,
/// including loading state, error handling, and automatic refresh
/// when decisions are created, updated, or deleted.
final decisionListProvider = StateNotifierProvider<DecisionListNotifier, DecisionListState>((ref) {
  final decisionUseCases = ref.watch(decisionUseCasesProvider);
  final userId = ref.watch(userIdProvider);
  
  return DecisionListNotifier(
    decisionUseCases: decisionUseCases,
    userId: userId,
  );
});

/// Provider for individual decision details
/// 
/// This provider manages the state of a specific decision including
/// its options, factors, and calculated scores. It automatically
/// recalculates scores when factors change.
final decisionDetailProvider = StateNotifierProvider.family<DecisionDetailNotifier, DecisionDetailState, String>((ref, decisionId) {
  final decisionUseCases = ref.watch(decisionUseCasesProvider);
  final scoringService = ref.watch(scoringServiceProvider);
  final authenticatedRepository = ref.watch(authenticatedDecisionRepositoryProvider);
  
  return DecisionDetailNotifier(
    decisionId: decisionId,
    decisionUseCases: decisionUseCases,
    scoringService: scoringService,
    authenticatedRepository: authenticatedRepository,
  );
});

/// Provider for decision creation state
/// 
/// This provider manages the state during decision creation,
/// including form validation, AI suggestions, and creation progress.
final decisionCreationProvider = StateNotifierProvider<DecisionCreationNotifier, DecisionCreationState>((ref) {
  final decisionUseCases = ref.watch(decisionUseCasesProvider);
  final aiUseCases = ref.watch(aiUseCasesProvider);
  final userId = ref.watch(userIdProvider);
  
  return DecisionCreationNotifier(
    decisionUseCases: decisionUseCases,
    aiUseCases: aiUseCases,
    userId: userId,
  );
});

/// State class for decision list
class DecisionListState {
  final List<Decision> decisions;
  final bool isLoading;
  final String? error;
  final String? searchQuery;
  final DecisionListFilter? filter;
  
  const DecisionListState({
    this.decisions = const [],
    this.isLoading = false,
    this.error,
    this.searchQuery,
    this.filter,
  });
  
  DecisionListState copyWith({
    List<Decision>? decisions,
    bool? isLoading,
    String? error,
    String? searchQuery,
    DecisionListFilter? filter,
  }) {
    return DecisionListState(
      decisions: decisions ?? this.decisions,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      searchQuery: searchQuery ?? this.searchQuery,
      filter: filter ?? this.filter,
    );
  }
}

/// State notifier for decision list management
class DecisionListNotifier extends StateNotifier<DecisionListState> {
  final DecisionUseCases _decisionUseCases;
  final String? _userId;
  
  DecisionListNotifier({
    required DecisionUseCases decisionUseCases,
    required String? userId,
  }) : _decisionUseCases = decisionUseCases,
       _userId = userId,
       super(const DecisionListState()) {
    _loadDecisions();
  }
  
  /// Loads all decisions for the current user
  Future<void> loadDecisions() async {
    await _loadDecisions();
  }
  
  /// Refreshes the decision list
  Future<void> refresh() async {
    await _loadDecisions();
  }
  
  /// Searches decisions by title
  Future<void> searchDecisions(String query) async {
    if (_userId == null) return;
    
    state = state.copyWith(isLoading: true, searchQuery: query);
    
    try {
      final decisions = query.isEmpty
          ? await _decisionUseCases.getUserDecisions.execute(_userId!)
          : await _decisionUseCases.getUserDecisions.searchByTitle(
              userId: _userId!,
              searchTerm: query,
            );
      
      state = state.copyWith(
        decisions: decisions,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
  
  /// Applies a filter to the decision list
  Future<void> applyFilter(DecisionListFilter filter) async {
    if (_userId == null) return;
    
    state = state.copyWith(isLoading: true, filter: filter);
    
    try {
      final decisions = await _decisionUseCases.getUserDecisions.executeWithFilter(
        userId: _userId!,
        filter: filter.toDecisionFilter(),
      );
      
      state = state.copyWith(
        decisions: decisions,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
  
  /// Clears the current filter
  Future<void> clearFilter() async {
    state = state.copyWith(filter: null);
    await _loadDecisions();
  }
  
  /// Gets recent decisions
  Future<void> loadRecentDecisions({int days = 7}) async {
    if (_userId == null) return;
    
    state = state.copyWith(isLoading: true);
    
    try {
      final decisions = await _decisionUseCases.getUserDecisions.getRecentDecisions(
        userId: _userId!,
        days: days,
      );
      
      state = state.copyWith(
        decisions: decisions,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
  
  Future<void> _loadDecisions() async {
    if (_userId == null) {
      state = state.copyWith(
        decisions: [],
        isLoading: false,
        error: 'User not authenticated',
      );
      return;
    }
    
    state = state.copyWith(isLoading: true);
    
    try {
      final decisions = await _decisionUseCases.getUserDecisions.execute(_userId!);
      state = state.copyWith(
        decisions: decisions,
        isLoading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

/// State class for decision details
class DecisionDetailState {
  final Decision? decision;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final String? saveError;
  final Map<String, int> optionScores;
  final String? recommendation;
  
  const DecisionDetailState({
    this.decision,
    this.isLoading = false,
    this.isSaving = false,
    this.error,
    this.saveError,
    this.optionScores = const {},
    this.recommendation,
  });
  
  DecisionDetailState copyWith({
    Decision? decision,
    bool? isLoading,
    bool? isSaving,
    String? error,
    String? saveError,
    Map<String, int>? optionScores,
    String? recommendation,
  }) {
    return DecisionDetailState(
      decision: decision ?? this.decision,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      error: error ?? this.error,
      saveError: saveError ?? this.saveError,
      optionScores: optionScores ?? this.optionScores,
      recommendation: recommendation ?? this.recommendation,
    );
  }
}

/// State notifier for decision detail management
class DecisionDetailNotifier extends StateNotifier<DecisionDetailState> {
  final String _decisionId;
  final DecisionUseCases _decisionUseCases;
  final ScoringService _scoringService;
  final AuthenticatedDecisionRepository _repository;
  
  DecisionDetailNotifier({
    required String decisionId,
    required DecisionUseCases decisionUseCases,
    required ScoringService scoringService,
    required AuthenticatedDecisionRepository authenticatedRepository,
  }) : _decisionId = decisionId,
       _decisionUseCases = decisionUseCases,
       _scoringService = scoringService,
       _repository = authenticatedRepository,
       super(const DecisionDetailState()) {
    _loadDecision();
  }
  
  /// Loads the decision details
  Future<void> loadDecision() async {
    await _loadDecision();
  }
  
  /// Updates the decision title
  Future<void> updateTitle(String title) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final updatedDecision = decision.copyWith(
      title: title,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Adds a new option to the decision
  Future<void> addOption(String title) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final newOption = Option(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      factors: [],
    );
    
    final updatedDecision = decision.copyWith(
      options: [...decision.options, newOption],
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Updates an existing option
  Future<void> updateOption(String optionId, String title) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final updatedOptions = decision.options.map((option) {
      if (option.id == optionId) {
        return option.copyWith(title: title);
      }
      return option;
    }).toList();
    
    final updatedDecision = decision.copyWith(
      options: updatedOptions,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Removes an option from the decision
  Future<void> removeOption(String optionId) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final updatedOptions = decision.options.where((option) => option.id != optionId).toList();
    
    final updatedDecision = decision.copyWith(
      options: updatedOptions,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Adds a factor to an option
  Future<void> addFactor(String optionId, String description, int weight, int impact) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final newFactor = Factor(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      description: description,
      weight: weight,
      impact: impact,
    );
    
    final updatedOptions = decision.options.map((option) {
      if (option.id == optionId) {
        return option.copyWith(factors: [...option.factors, newFactor]);
      }
      return option;
    }).toList();
    
    final updatedDecision = decision.copyWith(
      options: updatedOptions,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Updates an existing factor
  Future<void> updateFactor(String optionId, String factorId, String description, int weight, int impact) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final updatedOptions = decision.options.map((option) {
      if (option.id == optionId) {
        final updatedFactors = option.factors.map((factor) {
          if (factor.id == factorId) {
            return factor.copyWith(
              description: description,
              weight: weight,
              impact: impact,
            );
          }
          return factor;
        }).toList();
        return option.copyWith(factors: updatedFactors);
      }
      return option;
    }).toList();
    
    final updatedDecision = decision.copyWith(
      options: updatedOptions,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  /// Removes a factor from an option
  Future<void> removeFactor(String optionId, String factorId) async {
    final decision = state.decision;
    if (decision == null) return;
    
    final updatedOptions = decision.options.map((option) {
      if (option.id == optionId) {
        final updatedFactors = option.factors.where((factor) => factor.id != factorId).toList();
        return option.copyWith(factors: updatedFactors);
      }
      return option;
    }).toList();
    
    final updatedDecision = decision.copyWith(
      options: updatedOptions,
      updatedAt: DateTime.now(),
    );
    
    await _saveDecision(updatedDecision);
  }
  
  Future<void> _loadDecision() async {
    state = state.copyWith(isLoading: true);
    
    try {
      final decisions = await _repository.getUserDecisions();
      final decision = decisions.where((d) => d.id == _decisionId).firstOrNull;
      
      if (decision == null) {
        state = state.copyWith(
          isLoading: false,
          error: 'Decision not found',
        );
        return;
      }
      
      _updateScoresAndRecommendation(decision);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }
  
  Future<void> _saveDecision(Decision decision) async {
    state = state.copyWith(isSaving: true, saveError: null);
    
    try {
      final updatedDecision = await _decisionUseCases.updateDecision.execute(decision);
      _updateScoresAndRecommendation(updatedDecision);
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        saveError: e.toString(),
      );
    }
  }
  
  void _updateScoresAndRecommendation(Decision decision) {
    // Calculate scores for all options
    final scores = <String, int>{};
    
    for (final option in decision.options) {
      final score = _scoringService.calculateOptionScore(option.factors);
      scores[option.id] = score;
    }
    
    final recommendation = _scoringService.generateRecommendation(decision);
    
    state = state.copyWith(
      decision: decision,
      isLoading: false,
      isSaving: false,
      error: null,
      optionScores: scores,
      recommendation: recommendation,
    );
  }
}

/// State class for decision creation
class DecisionCreationState {
  final String title;
  final List<String> aiSuggestions;
  final bool isLoadingSuggestions;
  final bool isCreating;
  final String? error;
  final String? suggestionsError;
  final Decision? createdDecision;
  
  const DecisionCreationState({
    this.title = '',
    this.aiSuggestions = const [],
    this.isLoadingSuggestions = false,
    this.isCreating = false,
    this.error,
    this.suggestionsError,
    this.createdDecision,
  });
  
  DecisionCreationState copyWith({
    String? title,
    List<String>? aiSuggestions,
    bool? isLoadingSuggestions,
    bool? isCreating,
    String? error,
    String? suggestionsError,
    Decision? createdDecision,
  }) {
    return DecisionCreationState(
      title: title ?? this.title,
      aiSuggestions: aiSuggestions ?? this.aiSuggestions,
      isLoadingSuggestions: isLoadingSuggestions ?? this.isLoadingSuggestions,
      isCreating: isCreating ?? this.isCreating,
      error: error ?? this.error,
      suggestionsError: suggestionsError ?? this.suggestionsError,
      createdDecision: createdDecision ?? this.createdDecision,
    );
  }
}

/// State notifier for decision creation
class DecisionCreationNotifier extends StateNotifier<DecisionCreationState> {
  final DecisionUseCases _decisionUseCases;
  final AIUseCases _aiUseCases;
  final String? _userId;
  
  DecisionCreationNotifier({
    required DecisionUseCases decisionUseCases,
    required AIUseCases aiUseCases,
    required String? userId,
  }) : _decisionUseCases = decisionUseCases,
       _aiUseCases = aiUseCases,
       _userId = userId,
       super(const DecisionCreationState());
  
  /// Updates the decision title
  void updateTitle(String title) {
    state = state.copyWith(title: title);
  }
  
  /// Generates AI suggestions based on the current title
  Future<void> generateSuggestions() async {
    if (state.title.trim().isEmpty) {
      state = state.copyWith(suggestionsError: 'Please enter a decision title first');
      return;
    }
    
    state = state.copyWith(isLoadingSuggestions: true, suggestionsError: null);
    
    try {
      final suggestions = await _aiUseCases.generateSuggestions.execute(state.title);
      state = state.copyWith(
        aiSuggestions: suggestions,
        isLoadingSuggestions: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingSuggestions: false,
        suggestionsError: e.toString(),
      );
    }
  }
  
  /// Creates the decision
  Future<void> createDecision() async {
    if (_userId == null) {
      state = state.copyWith(error: 'User not authenticated');
      return;
    }
    
    if (state.title.trim().isEmpty) {
      state = state.copyWith(error: 'Decision title cannot be empty');
      return;
    }
    
    state = state.copyWith(isCreating: true, error: null);
    
    try {
      final decision = await _decisionUseCases.createDecision.execute(
        title: state.title,
        userId: _userId!,
      );
      
      state = state.copyWith(
        isCreating: false,
        createdDecision: decision,
      );
    } catch (e) {
      state = state.copyWith(
        isCreating: false,
        error: e.toString(),
      );
    }
  }
  
  /// Resets the creation state
  void reset() {
    state = const DecisionCreationState();
  }
}

/// Filter options for decision list
class DecisionListFilter {
  final int? minOptionsCount;
  final int? maxOptionsCount;
  final bool? hasFactors;
  final DateTime? createdAfter;
  final DateTime? createdBefore;
  
  const DecisionListFilter({
    this.minOptionsCount,
    this.maxOptionsCount,
    this.hasFactors,
    this.createdAfter,
    this.createdBefore,
  });
  
  /// Converts to domain filter
  DecisionFilter toDecisionFilter() {
    return DecisionFilter(
      minOptionsCount: minOptionsCount,
      maxOptionsCount: maxOptionsCount,
      hasFactors: hasFactors,
      createdAfter: createdAfter,
      createdBefore: createdBefore,
    );
  }
}