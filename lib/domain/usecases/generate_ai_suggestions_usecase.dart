import '../services/ai_service.dart';
import 'exceptions.dart';

/// Use case for generating AI-powered suggestions for decision factors.
/// 
/// This use case handles the business logic for requesting AI suggestions
/// based on decision titles, including validation and error handling.
class GenerateAISuggestionsUseCase {
  final AIService _aiService;

  const GenerateAISuggestionsUseCase(this._aiService);

  /// Generates AI suggestions for decision factors based on the decision title.
  /// 
  /// [decisionTitle] - The title/description of the decision to analyze
  /// 
  /// Returns a list of suggestion strings that can be converted to factors.
  /// Each suggestion represents a potential pro or con factor to consider.
  /// 
  /// Throws [ArgumentError] if the decision title is empty or invalid.
  /// Throws [Exception] if the suggestion generation fails.
  Future<List<String>> execute(String decisionTitle) async {
    // Validate input
    if (decisionTitle.trim().isEmpty) {
      throw ArgumentError('Karar başlığı boş olamaz');
    }

    try {
      // Generate suggestions using AI service (with built-in fallback)
      final suggestions = await _aiService.generateSuggestions(decisionTitle.trim());
      
      // Filter and validate suggestions
      return _filterSuggestions(suggestions);
    } catch (e) {
      if (e is ArgumentError) {
        rethrow;
      }
      throw Exception('AI önerileri oluşturulamadı: $e');
    }
  }

  /// Generates suggestions with retry logic for better reliability.
  /// 
  /// [decisionTitle] - The title/description of the decision to analyze
  /// [maxRetries] - Maximum number of retry attempts (default: 2)
  /// 
  /// Returns a list of suggestion strings.
  /// 
  /// Throws [ArgumentError] if the decision title is empty.
  /// Throws [AIServiceUnavailableException] if all retry attempts fail.
  Future<List<String>> executeWithRetry({
    required String decisionTitle,
    int maxRetries = 2,
  }) async {
    if (maxRetries < 0) {
      throw ArgumentError('Max retries must be non-negative');
    }

    Exception? lastException;
    
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        return await execute(decisionTitle);
      } catch (e) {
        lastException = e is Exception ? e : Exception(e.toString());
        
        // Don't retry for validation errors
        if (e is ArgumentError) {
          rethrow;
        }
        
        // If this was the last attempt, rethrow the exception
        if (attempt == maxRetries) {
          break;
        }
        
        // Wait before retrying (exponential backoff)
        await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
      }
    }
    
    throw lastException ?? Exception('Failed to generate suggestions after $maxRetries retries');
  }

  /// Generates suggestions and categorizes them as pros or cons.
  /// 
  /// [decisionTitle] - The title/description of the decision to analyze
  /// 
  /// Returns a categorized result with separate lists for pros and cons.
  /// 
  /// Throws [ArgumentError] if the decision title is empty.
  /// Throws [AIServiceUnavailableException] if the AI service is not available.
  /// Throws [Exception] if the suggestion generation fails.
  Future<CategorizedSuggestions> executeWithCategories(String decisionTitle) async {
    final suggestions = await execute(decisionTitle);
    
    return _categorizeSuggestions(suggestions);
  }

  /// Filters and validates AI suggestions to ensure quality.
  /// 
  /// [suggestions] - Raw suggestions from the AI service
  /// 
  /// Returns filtered and validated suggestions.
  List<String> _filterSuggestions(List<String> suggestions) {
    return suggestions
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .where((s) => s.length >= 5) // Minimum meaningful length
        .where((s) => s.length <= 200) // Maximum reasonable length
        .where((s) => !_isGenericSuggestion(s))
        .take(10) // Limit to reasonable number
        .toList();
  }

  /// Checks if a suggestion is too generic to be useful.
  /// 
  /// [suggestion] - The suggestion to check
  /// 
  /// Returns true if the suggestion is too generic.
  bool _isGenericSuggestion(String suggestion) {
    final generic = [
      'consider the pros and cons',
      'think about it carefully',
      'make a list',
      'ask for advice',
      'sleep on it',
    ];
    
    final lowerSuggestion = suggestion.toLowerCase();
    return generic.any((g) => lowerSuggestion.contains(g));
  }

  /// Categorizes suggestions into pros and cons based on content analysis.
  /// 
  /// [suggestions] - List of suggestions to categorize
  /// 
  /// Returns categorized suggestions.
  CategorizedSuggestions _categorizeSuggestions(List<String> suggestions) {
    final pros = <String>[];
    final cons = <String>[];
    final neutral = <String>[];
    
    for (final suggestion in suggestions) {
      final category = _detectSuggestionCategory(suggestion);
      switch (category) {
        case SuggestionCategory.pro:
          pros.add(suggestion);
          break;
        case SuggestionCategory.con:
          cons.add(suggestion);
          break;
        case SuggestionCategory.neutral:
          neutral.add(suggestion);
          break;
      }
    }
    
    return CategorizedSuggestions(
      pros: pros,
      cons: cons,
      neutral: neutral,
    );
  }

  /// Detects the category of a suggestion based on its content.
  /// 
  /// [suggestion] - The suggestion to analyze
  /// 
  /// Returns the detected category.
  SuggestionCategory _detectSuggestionCategory(String suggestion) {
    final lowerSuggestion = suggestion.toLowerCase();
    
    // Pro indicators
    final proKeywords = [
      'benefit', 'advantage', 'positive', 'good', 'better', 'improve',
      'increase', 'gain', 'profit', 'save', 'efficient', 'effective',
      'opportunity', 'growth', 'success', 'valuable', 'useful'
    ];
    
    // Con indicators
    final conKeywords = [
      'cost', 'expensive', 'risk', 'problem', 'difficult', 'challenge',
      'negative', 'bad', 'worse', 'decrease', 'loss', 'waste', 'inefficient',
      'threat', 'danger', 'failure', 'harmful', 'drawback', 'disadvantage'
    ];
    
    final proCount = proKeywords.where((k) => lowerSuggestion.contains(k)).length;
    final conCount = conKeywords.where((k) => lowerSuggestion.contains(k)).length;
    
    if (proCount > conCount) {
      return SuggestionCategory.pro;
    } else if (conCount > proCount) {
      return SuggestionCategory.con;
    } else {
      return SuggestionCategory.neutral;
    }
  }
}

/// Categorized AI suggestions result.
class CategorizedSuggestions {
  final List<String> pros;
  final List<String> cons;
  final List<String> neutral;
  
  const CategorizedSuggestions({
    required this.pros,
    required this.cons,
    required this.neutral,
  });
  
  /// Gets all suggestions in a single list.
  List<String> get all => [...pros, ...cons, ...neutral];
  
  /// Gets the total number of suggestions.
  int get totalCount => pros.length + cons.length + neutral.length;
}

/// Category of a suggestion.
enum SuggestionCategory {
  pro,
  con,
  neutral,
}