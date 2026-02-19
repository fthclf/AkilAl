/// AI-related providers for presentation layer state management
/// 
/// This file contains Riverpod providers for managing AI-related
/// UI state including suggestions, explanations, and issue detection.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/decision.dart';
import '../../domain/providers/domain_providers.dart';
import '../../data/providers/data_providers.dart';

/// Provider for AI suggestions state
/// 
/// This provider manages the state of AI suggestions including
/// generation, loading states, and error handling.
final aiSuggestionsProvider = StateNotifierProvider<AISuggestionsNotifier, AISuggestionsState>((ref) {
  final aiUseCases = ref.watch(aiUseCasesProvider);
  final aiServiceAvailable = ref.watch(aiServiceAvailabilityProvider);
  
  return AISuggestionsNotifier(
    aiUseCases: aiUseCases,
    aiServiceAvailable: aiServiceAvailable,
  );
});

/// Provider for AI explanations state
/// 
/// This provider manages the state of AI explanations for decisions
/// including generation, loading states, and error handling.
final aiExplanationsProvider = StateNotifierProvider<AIExplanationsNotifier, AIExplanationsState>((ref) {
  final aiUseCases = ref.watch(aiUseCasesProvider);
  final aiServiceAvailable = ref.watch(aiServiceAvailabilityProvider);
  
  return AIExplanationsNotifier(
    aiUseCases: aiUseCases,
    aiServiceAvailable: aiServiceAvailable,
  );
});

/// Provider for AI issue detection state
/// 
/// This provider manages the state of AI issue detection for decisions
/// including analysis, loading states, and error handling.
final aiIssueDetectionProvider = StateNotifierProvider<AIIssueDetectionNotifier, AIIssueDetectionState>((ref) {
  final aiUseCases = ref.watch(aiUseCasesProvider);
  final aiServiceAvailable = ref.watch(aiServiceAvailabilityProvider);
  
  return AIIssueDetectionNotifier(
    aiUseCases: aiUseCases,
    aiServiceAvailable: aiServiceAvailable,
  );
});

/// State class for AI suggestions
class AISuggestionsState {
  final List<String> suggestions;
  final bool isLoading;
  final String? error;
  final String? lastDecisionTitle;
  final bool serviceAvailable;
  
  const AISuggestionsState({
    this.suggestions = const [],
    this.isLoading = false,
    this.error,
    this.lastDecisionTitle,
    this.serviceAvailable = false,
  });
  
  AISuggestionsState copyWith({
    List<String>? suggestions,
    bool? isLoading,
    String? error,
    String? lastDecisionTitle,
    bool? serviceAvailable,
  }) {
    return AISuggestionsState(
      suggestions: suggestions ?? this.suggestions,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastDecisionTitle: lastDecisionTitle ?? this.lastDecisionTitle,
      serviceAvailable: serviceAvailable ?? this.serviceAvailable,
    );
  }
  
  /// Returns true if suggestions are available and not loading
  bool get hasSuggestions => suggestions.isNotEmpty && !isLoading;
  
  /// Returns true if the service is available and not currently loading
  bool get canGenerateSuggestions => serviceAvailable && !isLoading;
}

/// State notifier for AI suggestions management
class AISuggestionsNotifier extends StateNotifier<AISuggestionsState> {
  final AIUseCases _aiUseCases;
  final AsyncValue<bool> _aiServiceAvailable;
  
  AISuggestionsNotifier({
    required AIUseCases aiUseCases,
    required AsyncValue<bool> aiServiceAvailable,
  }) : _aiUseCases = aiUseCases,
       _aiServiceAvailable = aiServiceAvailable,
       super(AISuggestionsState(
         serviceAvailable: aiServiceAvailable.value ?? false,
       ));
  
  /// Generates suggestions for a decision title
  Future<void> generateSuggestions(String decisionTitle) async {
    if (decisionTitle.trim().isEmpty) {
      if (mounted) {
        state = state.copyWith(error: 'Karar başlığı boş olamaz');
      }
      return;
    }
    
    // Don't regenerate if we already have suggestions for this title
    if (state.lastDecisionTitle == decisionTitle && state.suggestions.isNotEmpty) {
      return;
    }
    
    if (mounted) {
      state = state.copyWith(
        isLoading: true,
        error: null,
        lastDecisionTitle: decisionTitle,
      );
    }
    
    try {
      final suggestions = await _aiUseCases.generateSuggestions.execute(decisionTitle);
      if (mounted) {
        state = state.copyWith(
          suggestions: suggestions,
          isLoading: false,
          serviceAvailable: true, // Update availability on success
        );
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'AI önerileri yüklenirken hata oluştu: ${e.toString()}',
          serviceAvailable: false, // Update availability on failure
        );
      }
    }
  }
  
  /// Generates suggestions with retry logic
  Future<void> generateSuggestionsWithRetry(String decisionTitle, {int maxRetries = 2}) async {
    if (decisionTitle.trim().isEmpty) {
      if (mounted) {
        state = state.copyWith(error: 'Karar başlığı boş olamaz');
      }
      return;
    }
    
    if (mounted) {
      state = state.copyWith(
        isLoading: true,
        error: null,
        lastDecisionTitle: decisionTitle,
      );
    }
    
    try {
      final suggestions = await _aiUseCases.generateSuggestions.executeWithRetry(
        decisionTitle: decisionTitle,
        maxRetries: maxRetries,
      );
      if (mounted) {
        state = state.copyWith(
          suggestions: suggestions,
          isLoading: false,
          serviceAvailable: true,
        );
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'AI önerileri yüklenirken hata oluştu: ${e.toString()}',
          serviceAvailable: false,
        );
      }
    }
  }
  
  /// Clears current suggestions
  void clearSuggestions() {
    if (mounted) {
      state = state.copyWith(
        suggestions: [],
        error: null,
        lastDecisionTitle: null,
      );
    }
  }
  
  /// Updates service availability
  void updateServiceAvailability(bool available) {
    if (mounted) {
      state = state.copyWith(serviceAvailable: available);
    }
  }
}

/// State class for AI explanations
class AIExplanationsState {
  final String? explanation;
  final bool isLoading;
  final String? error;
  final String? lastDecisionId;
  final bool serviceAvailable;
  
  const AIExplanationsState({
    this.explanation,
    this.isLoading = false,
    this.error,
    this.lastDecisionId,
    this.serviceAvailable = false,
  });
  
  AIExplanationsState copyWith({
    String? explanation,
    bool? isLoading,
    String? error,
    String? lastDecisionId,
    bool? serviceAvailable,
  }) {
    return AIExplanationsState(
      explanation: explanation ?? this.explanation,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastDecisionId: lastDecisionId ?? this.lastDecisionId,
      serviceAvailable: serviceAvailable ?? this.serviceAvailable,
    );
  }
  
  /// Returns true if explanation is available and not loading
  bool get hasExplanation => explanation != null && !isLoading;
  
  /// Returns true if the service is available and not currently loading
  bool get canGenerateExplanation => serviceAvailable && !isLoading;
}

/// State notifier for AI explanations management
class AIExplanationsNotifier extends StateNotifier<AIExplanationsState> {
  final AIUseCases _aiUseCases;
  final AsyncValue<bool> _aiServiceAvailable;
  
  AIExplanationsNotifier({
    required AIUseCases aiUseCases,
    required AsyncValue<bool> aiServiceAvailable,
  }) : _aiUseCases = aiUseCases,
       _aiServiceAvailable = aiServiceAvailable,
       super(AIExplanationsState(
         serviceAvailable: aiServiceAvailable.value ?? false,
       ));
  
  /// Generates explanation for a decision
  Future<void> generateExplanation(Decision decision) async {
    // Don't regenerate if we already have explanation for this decision
    if (state.lastDecisionId == decision.id && state.explanation != null) {
      return;
    }
    
    if (mounted) {
      state = state.copyWith(
        isLoading: true,
        error: null,
        lastDecisionId: decision.id,
      );
    }
    
    try {
      final explanation = await _aiUseCases.generateExplanation.execute(decision);
      if (mounted) {
        state = state.copyWith(
          explanation: explanation,
          isLoading: false,
          serviceAvailable: true,
        );
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'AI açıklaması oluşturulamadı: ${e.toString()}',
          serviceAvailable: false,
        );
      }
    }
  }
  
  /// Clears current explanation
  void clearExplanation() {
    if (mounted) {
      state = state.copyWith(
        explanation: null,
        error: null,
        lastDecisionId: null,
      );
    }
  }
  
  /// Updates service availability
  void updateServiceAvailability(bool available) {
    if (mounted) {
      state = state.copyWith(serviceAvailable: available);
    }
  }
}

/// State class for AI issue detection
class AIIssueDetectionState {
  final List<String> issues;
  final bool isLoading;
  final String? error;
  final String? lastDecisionId;
  final bool serviceAvailable;
  
  const AIIssueDetectionState({
    this.issues = const [],
    this.isLoading = false,
    this.error,
    this.lastDecisionId,
    this.serviceAvailable = false,
  });
  
  AIIssueDetectionState copyWith({
    List<String>? issues,
    bool? isLoading,
    String? error,
    String? lastDecisionId,
    bool? serviceAvailable,
  }) {
    return AIIssueDetectionState(
      issues: issues ?? this.issues,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastDecisionId: lastDecisionId ?? this.lastDecisionId,
      serviceAvailable: serviceAvailable ?? this.serviceAvailable,
    );
  }
  
  /// Returns true if issues are available and not loading
  bool get hasIssues => issues.isNotEmpty && !isLoading;
  
  /// Returns true if the service is available and not currently loading
  bool get canDetectIssues => serviceAvailable && !isLoading;
  
  /// Returns true if no issues were found
  bool get noIssuesFound => issues.isEmpty && !isLoading && error == null;
}

/// State notifier for AI issue detection management
class AIIssueDetectionNotifier extends StateNotifier<AIIssueDetectionState> {
  final AIUseCases _aiUseCases;
  final AsyncValue<bool> _aiServiceAvailable;
  
  AIIssueDetectionNotifier({
    required AIUseCases aiUseCases,
    required AsyncValue<bool> aiServiceAvailable,
  }) : _aiUseCases = aiUseCases,
       _aiServiceAvailable = aiServiceAvailable,
       super(AIIssueDetectionState(
         serviceAvailable: aiServiceAvailable.value ?? false,
       ));
  
  /// Detects issues in a decision
  Future<void> detectIssues(Decision decision) async {
    // Don't reanalyze if we already have results for this decision
    if (state.lastDecisionId == decision.id && (state.issues.isNotEmpty || state.noIssuesFound)) {
      return;
    }
    
    if (mounted) {
      state = state.copyWith(
        isLoading: true,
        error: null,
        lastDecisionId: decision.id,
      );
    }
    
    try {
      final issueAnalysis = await _aiUseCases.detectIssues.execute(decision);
      if (mounted) {
        state = state.copyWith(
          issues: issueAnalysis.allIssues,
          isLoading: false,
          serviceAvailable: true,
        );
      }
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isLoading: false,
          error: 'AI sorun tespiti yapılamadı: ${e.toString()}',
          serviceAvailable: false,
        );
      }
    }
  }
  
  /// Forces re-analysis of issues
  Future<void> reanalyzeIssues(Decision decision) async {
    if (mounted) {
      state = state.copyWith(
        issues: [],
        error: null,
        lastDecisionId: null,
      );
    }
    
    await detectIssues(decision);
  }
  
  /// Clears current issues
  void clearIssues() {
    if (mounted) {
      state = state.copyWith(
        issues: [],
        error: null,
        lastDecisionId: null,
      );
    }
  }
  
  /// Updates service availability
  void updateServiceAvailability(bool available) {
    state = state.copyWith(serviceAvailable: available);
  }
}

/// Provider for combined AI insights state
/// 
/// This provider combines suggestions, explanations, and issue detection
/// into a single state for easier management in UI components.
final aiInsightsProvider = Provider<AIInsightsState>((ref) {
  final suggestions = ref.watch(aiSuggestionsProvider);
  final explanations = ref.watch(aiExplanationsProvider);
  final issues = ref.watch(aiIssueDetectionProvider);
  
  return AIInsightsState(
    suggestions: suggestions,
    explanations: explanations,
    issues: issues,
  );
});

/// Combined AI insights state
class AIInsightsState {
  final AISuggestionsState suggestions;
  final AIExplanationsState explanations;
  final AIIssueDetectionState issues;
  
  const AIInsightsState({
    required this.suggestions,
    required this.explanations,
    required this.issues,
  });
  
  /// Returns true if any AI service is currently loading
  bool get isLoading => suggestions.isLoading || explanations.isLoading || issues.isLoading;
  
  /// Returns true if all AI services are available
  bool get allServicesAvailable => 
      suggestions.serviceAvailable && 
      explanations.serviceAvailable && 
      issues.serviceAvailable;
  
  /// Returns true if any AI service has content
  bool get hasAnyContent => 
      suggestions.hasSuggestions || 
      explanations.hasExplanation || 
      issues.hasIssues;
  
  /// Returns a list of all current errors
  List<String> get allErrors {
    final errors = <String>[];
    if (suggestions.error != null) errors.add('Suggestions: ${suggestions.error}');
    if (explanations.error != null) errors.add('Explanations: ${explanations.error}');
    if (issues.error != null) errors.add('Issues: ${issues.error}');
    return errors;
  }
}