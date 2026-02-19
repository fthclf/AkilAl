import '../entities/decision.dart';

/// Abstract service interface for AI-powered decision assistance.
/// 
/// This interface defines the contract for AI operations including suggestion generation,
/// decision explanations, and issue detection. All methods use text-based input and output
/// to maintain simplicity and flexibility.
abstract class AIService {
  /// Generates relevant pros and cons suggestions based on a decision title.
  /// 
  /// [decisionTitle] - The title/description of the decision to analyze
  /// 
  /// Returns a list of suggestion strings that can be converted to factors.
  /// Each suggestion should be clear, concise, and relevant to the decision.
  /// The list may contain both positive (pro) and negative (con) suggestions.
  /// 
  /// Returns an empty list if no suggestions can be generated.
  /// 
  /// Throws [ArgumentError] if the decision title is empty or invalid.
  /// Throws [Exception] if the AI service is unavailable or returns an error.
  Future<List<String>> generateSuggestions(String decisionTitle);

  /// Generates an explanation for why one option scores higher than others.
  /// 
  /// [decision] - The complete decision with all options and factors
  /// 
  /// Returns a structured explanation analyzing the factors and scores.
  /// The explanation should be objective, logical, and easy to understand.
  /// Should highlight key factors that drive score differences.
  /// 
  /// Returns a generic message if the decision has no options or factors.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [Exception] if the AI service is unavailable or returns an error.
  Future<String> explainDecision(Decision decision);

  /// Detects potential issues in decision factors such as duplicates or contradictions.
  /// 
  /// [decision] - The complete decision to analyze for issues
  /// 
  /// Returns a list of issue descriptions with suggestions for resolution.
  /// Each issue should clearly identify the problem and provide actionable advice.
  /// Common issues include:
  /// - Duplicate factors across options
  /// - Contradictory factors within the same option
  /// - Vague or unclear factor descriptions
  /// 
  /// Returns an empty list if no issues are detected.
  /// 
  /// Throws [ArgumentError] if the decision is invalid.
  /// Throws [Exception] if the AI service is unavailable or returns an error.
  Future<List<String>> detectIssues(Decision decision);

  /// Checks if the AI service is currently available and responsive.
  /// 
  /// Returns true if the service can handle requests, false otherwise.
  /// This method should be lightweight and complete quickly.
  /// 
  /// Does not throw exceptions - returns false for any errors.
  Future<bool> isAvailable();

  /// Gets information about the current AI model being used.
  /// 
  /// Returns a string describing the current model (e.g., "Llama 3.3 70B").
  /// Returns "Unknown" if model information is not available.
  /// 
  /// Does not throw exceptions.
  Future<String> getCurrentModel();
}