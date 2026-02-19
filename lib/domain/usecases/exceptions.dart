/// Common exceptions used by domain use cases
/// 
/// This file contains exception classes that are shared across
/// multiple use cases to avoid duplication.
library;

/// Exception thrown when the AI service is unavailable.
class AIServiceUnavailableException implements Exception {
  final String message;
  
  const AIServiceUnavailableException(this.message);
  
  @override
  String toString() => 'AIServiceUnavailableException: $message';
}

/// Exception thrown when a user is not authorized to perform an operation.
class UnauthorizedError extends Error {
  final String message;
  
  UnauthorizedError(this.message);
  
  @override
  String toString() => 'UnauthorizedError: $message';
}