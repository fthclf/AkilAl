/// Application constants and enums
/// 
/// This file contains constants, enums, and static values used
/// throughout the AI Decision Assistant application.
library;

/// HTTP headers for OpenRouter API requests
class ApiHeaders {
  static const String authorization = 'Authorization';
  static const String httpReferer = 'HTTP-Referer';
  static const String xTitle = 'X-Title';
  static const String contentType = 'Content-Type';
  static const String applicationJson = 'application/json';
}

/// Firestore collection names
class FirestoreCollections {
  static const String users = 'users';
  static const String decisions = 'decisions';
}

/// Error messages
class ErrorMessages {
  static const String networkError = 'Network connection failed. Please check your internet connection.';
  static const String authError = 'Authentication failed. Please try logging in again.';
  static const String aiServiceError = 'AI service is temporarily unavailable. Please try again later.';
  static const String validationError = 'Please check your input and try again.';
  static const String unknownError = 'An unexpected error occurred. Please try again.';
  
  // Validation specific errors
  static const String emptyTitle = 'Decision title cannot be empty';
  static const String emptyDescription = 'Factor description cannot be empty';
  static const String invalidWeight = 'Weight must be between 1 and 5';
  static const String invalidImpact = 'Impact must be either +1 (pro) or -1 (con)';
}

/// Success messages
class SuccessMessages {
  static const String decisionCreated = 'Decision created successfully';
  static const String decisionUpdated = 'Decision updated successfully';
  static const String decisionDeleted = 'Decision deleted successfully';
  static const String factorAdded = 'Factor added successfully';
  static const String aiSuggestionsGenerated = 'AI suggestions generated successfully';
}

/// UI Constants
class UIConstants {
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;
  
  static const double defaultBorderRadius = 8.0;
  static const double cardElevation = 2.0;
  
  static const int animationDurationMs = 300;
  static const int loadingTimeoutSeconds = 30;
}

/// Chart Configuration
class ChartConstants {
  static const double chartHeight = 300.0;
  static const double barWidth = 20.0;
  static const double chartPadding = 16.0;
}

/// Task Status Enum for tracking implementation progress
enum TaskStatus {
  notStarted,
  queued,
  inProgress,
  completed,
}

/// Factor Impact Enum
enum FactorImpact {
  positive(1),
  negative(-1);
  
  const FactorImpact(this.value);
  final int value;
}

/// Weight levels for factors
enum WeightLevel {
  veryLow(1),
  low(2),
  medium(3),
  high(4),
  veryHigh(5);
  
  const WeightLevel(this.value);
  final int value;
  
  String get label {
    switch (this) {
      case WeightLevel.veryLow:
        return 'Very Low';
      case WeightLevel.low:
        return 'Low';
      case WeightLevel.medium:
        return 'Medium';
      case WeightLevel.high:
        return 'High';
      case WeightLevel.veryHigh:
        return 'Very High';
    }
  }
}