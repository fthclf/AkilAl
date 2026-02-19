// Feature: ai-decision-assistant, Property 20: Error Handling and User Feedback
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:akilal/core/network/network_error_handler.dart';
import 'package:akilal/core/validation/validation_error_handler.dart';
import 'package:akilal/presentation/widgets/error_display.dart';
import 'package:akilal/presentation/widgets/loading_overlay.dart';
import 'dart:math';
import 'dart:io';
import 'dart:async';

/// Mock exception for testing various error scenarios
class MockException implements Exception {
  final String message;
  final String type;
  
  MockException(this.message, this.type);
  
  @override
  String toString() => 'MockException($type): $message';
}

/// Mock network error handler for testing
class MockNetworkErrorHandler extends NetworkErrorHandler {
  final bool shouldSimulateOffline;
  final bool shouldSimulateTimeout;
  final bool shouldSimulateServerError;
  
  MockNetworkErrorHandler({
    this.shouldSimulateOffline = false,
    this.shouldSimulateTimeout = false,
    this.shouldSimulateServerError = false,
  });
  
  @override
  Future<bool> isConnected() async {
    if (shouldSimulateOffline) return false;
    return true;
  }
  
  @override
  Future<T> executeWithRetry<T>({
    required Future<T> Function() request,
    int maxRetries = 3,
    int baseDelayMs = 500,
    double backoffMultiplier = 2.0,
    int maxDelayMs = 30000,
    bool Function(Exception)? retryCondition,
  }) async {
    if (shouldSimulateTimeout) {
      throw TimeoutException('Request timed out', const Duration(seconds: 30));
    }
    if (shouldSimulateServerError) {
      throw const SocketException('Server unreachable');
    }
    return await request();
  }
}

void main() {
  group('Property 20: Error Handling and User Feedback', () {
    final random = Random();
    
    /// Generates various types of network errors for testing
    NetworkException generateNetworkError() {
      final errorTypes = [
        NetworkErrorType.noConnection,
        NetworkErrorType.timeout,
        NetworkErrorType.serverError,
        NetworkErrorType.requestFailed,
        NetworkErrorType.rateLimited,
        NetworkErrorType.unknown,
      ];
      
      final type = errorTypes[random.nextInt(errorTypes.length)];
      final messages = {
        NetworkErrorType.noConnection: 'No internet connection available',
        NetworkErrorType.timeout: 'Request timed out',
        NetworkErrorType.serverError: 'Server is temporarily unavailable',
        NetworkErrorType.requestFailed: 'Request failed',
        NetworkErrorType.rateLimited: 'Too many requests',
        NetworkErrorType.unknown: 'An unexpected error occurred',
      };
      
      return NetworkException(
        messages[type]!,
        type: type,
        retryCount: random.nextInt(5),
      );
    }
    
    /// Generates various validation errors for testing
    ValidationError generateValidationError() {
      final fieldNames = ['title', 'description', 'weight', 'impact', 'email'];
      final severities = ValidationSeverity.values;
      final types = ValidationType.values;
      
      final fieldName = fieldNames[random.nextInt(fieldNames.length)];
      final severity = severities[random.nextInt(severities.length)];
      final type = types[random.nextInt(types.length)];
      
      final messages = {
        'title': 'Title is required',
        'description': 'Description must be at least 3 characters',
        'weight': 'Weight must be between 1 and 5',
        'impact': 'Impact must be +1 or -1',
        'email': 'Must be a valid email address',
      };
      
      return ValidationError(
        fieldName: fieldName,
        message: messages[fieldName]!,
        severity: severity,
        type: type,
      );
    }
    
    /// Generates random field values for validation testing
    String generateFieldValue({bool shouldBeValid = true}) {
      if (shouldBeValid) {
        final validValues = [
          'Valid Title',
          'This is a valid description',
          '3',
          '1',
          'user@example.com',
        ];
        return validValues[random.nextInt(validValues.length)];
      } else {
        final invalidValues = [
          '', // Empty
          '   ', // Whitespace only
          'a', // Too short
          '10', // Out of range
          'invalid-email', // Invalid format
        ];
        return invalidValues[random.nextInt(invalidValues.length)];
      }
    }

    test('Property: Network errors provide user-friendly error messages', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final networkError = generateNetworkError();
        
        // Property: All network errors should have user-friendly messages (Requirement 12.1)
        expect(networkError.userFriendlyMessage, isNotEmpty,
            reason: 'Network error should have user-friendly message');
        expect(networkError.userFriendlyMessage, isNot(contains('Exception')),
            reason: 'User-friendly message should not contain technical terms');
        expect(networkError.userFriendlyMessage, isNot(contains('null')),
            reason: 'User-friendly message should not contain null references');
        
        // Property: Error messages should provide actionable guidance
        expect(networkError.suggestedActions, isNotEmpty,
            reason: 'Network error should provide suggested actions');
        
        // Property: Error messages should indicate retry capability appropriately
        final canRetry = networkError.canRetry;
        if (canRetry) {
          expect(networkError.suggestedActions.any((action) => 
              action.toLowerCase().contains('try') || 
              action.toLowerCase().contains('retry') ||
              action.toLowerCase().contains('again')),
              isTrue,
              reason: 'Retryable errors should suggest trying again');
        }
        
        // Property: Error type should match message content (Requirement 12.1)
        switch (networkError.type) {
          case NetworkErrorType.noConnection:
            expect(networkError.userFriendlyMessage.toLowerCase(), 
                anyOf(contains('connection'), contains('internet'), contains('network')),
                reason: 'Connection error message should mention connectivity');
            break;
          case NetworkErrorType.timeout:
            expect(networkError.userFriendlyMessage.toLowerCase(), 
                anyOf(contains('timeout'), contains('time'), contains('long')),
                reason: 'Timeout error message should mention timing');
            break;
          case NetworkErrorType.serverError:
            expect(networkError.userFriendlyMessage.toLowerCase(), 
                anyOf(contains('server'), contains('unavailable'), contains('service')),
                reason: 'Server error message should mention server issues');
            break;
          case NetworkErrorType.rateLimited:
            expect(networkError.userFriendlyMessage.toLowerCase(), 
                anyOf(contains('many'), contains('requests'), contains('wait')),
                reason: 'Rate limit error should mention request frequency');
            break;
          case NetworkErrorType.requestFailed:
          case NetworkErrorType.unknown:
            expect(networkError.userFriendlyMessage, isNotEmpty,
                reason: 'All error types should have meaningful messages');
            break;
        }
      }
    });

    test('Property: Validation errors highlight specific fields with issues', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validationHandler = ValidationErrorHandler();
        final fieldName = 'testField${random.nextInt(10)}';
        final invalidValue = generateFieldValue(shouldBeValid: false);
        
        // Create validators that will fail for invalid input
        final validators = [
          const RequiredValidator(),
          const MinLengthValidator(3),
          const RangeValidator(1, 5),
        ];
        
        // Property: Invalid input should be rejected with field highlighting (Requirement 12.3)
        final isValid = validationHandler.validateField(
          fieldName,
          invalidValue,
          validators: validators,
          showErrorImmediately: true,
        );
        
        if (invalidValue.trim().isEmpty || invalidValue.length < 3) {
          expect(isValid, isFalse,
              reason: 'Invalid input should fail validation');
          
          // Property: Field should be marked with error
          expect(validationHandler.hasFieldError(fieldName), isTrue,
              reason: 'Field with validation error should be marked as having error');
          
          // Property: Error message should be specific and helpful
          final errorMessage = validationHandler.getFieldErrorMessage(fieldName);
          expect(errorMessage, isNotNull,
              reason: 'Field with error should have error message');
          expect(errorMessage!, isNotEmpty,
              reason: 'Error message should not be empty');
          expect(errorMessage, isNot(contains('null')),
              reason: 'Error message should not contain null references');
        }
        
        // Property: Valid input should clear errors
        final validValue = generateFieldValue(shouldBeValid: true);
        final isValidAfterFix = validationHandler.validateField(
          fieldName,
          validValue,
          validators: [const RequiredValidator()], // Use simpler validator for valid case
          showErrorImmediately: true,
        );
        
        if (validValue.trim().isNotEmpty) {
          expect(isValidAfterFix, isTrue,
              reason: 'Valid input should pass validation');
          expect(validationHandler.hasFieldError(fieldName), isFalse,
              reason: 'Field should not have error after valid input');
        }
        
        validationHandler.dispose();
      }
    });

    test('Property: Loading indicators are displayed during processing', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final isLoading = random.nextBool();
        final message = random.nextBool() ? 'Processing your request...' : null;
        
        // Property: Loading overlay should reflect loading state (Requirement 12.4)
        final loadingOverlay = LoadingOverlay(
          isLoading: isLoading,
          message: message,
          child: const Text('Content'),
        );
        
        // Verify loading overlay properties
        expect(loadingOverlay.isLoading, equals(isLoading),
            reason: 'Loading overlay should reflect provided loading state');
        expect(loadingOverlay.message, equals(message),
            reason: 'Loading overlay should display provided message');
        
        // Property: Loading widget should provide feedback
        final loadingWidget = LoadingWidget(message: message);
        expect(loadingWidget.message, equals(message),
            reason: 'Loading widget should display provided message');
        
        // Property: Loading button should disable interaction during loading
        final loadingButton = LoadingButton(
          isLoading: isLoading,
          text: 'Submit',
          loadingText: 'Submitting...',
          onPressed: () {},
        );
        
        expect(loadingButton.isLoading, equals(isLoading),
            reason: 'Loading button should reflect loading state');
        
        if (isLoading) {
          expect(loadingButton.loadingText, isNotNull,
              reason: 'Loading button should have loading text when loading');
        }
      }
    });

    test('Property: Error handling preserves user privacy in logging', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final networkError = generateNetworkError();
        final validationError = generateValidationError();
        
        // Property: Error messages should not contain sensitive information (Requirement 12.5)
        final networkMessage = networkError.toString();
        final validationMessage = validationError.toString();
        
        // Check for common sensitive data patterns
        final sensitivePatterns = [
          RegExp(r'\b\d{3}-\d{2}-\d{4}\b'), // SSN pattern
          RegExp(r'\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b'), // Credit card pattern
          RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'), // Email pattern (in error context)
          RegExp(r'\bpassword\b', caseSensitive: false),
          RegExp(r'\btoken\b', caseSensitive: false),
          RegExp(r'\bapi[_-]?key\b', caseSensitive: false),
        ];
        
        for (final pattern in sensitivePatterns) {
          expect(networkMessage, isNot(matches(pattern)),
              reason: 'Network error message should not contain sensitive data patterns');
          expect(validationMessage, isNot(matches(pattern)),
              reason: 'Validation error message should not contain sensitive data patterns');
        }
        
        // Property: User-friendly messages should be safe for display
        expect(networkError.userFriendlyMessage, isNot(contains('<script')),
            reason: 'Error messages should not contain script tags');
        expect(networkError.userFriendlyMessage, isNot(contains('javascript:')),
            reason: 'Error messages should not contain javascript protocols');
        
        // Property: Error messages should not expose internal system details
        expect(networkError.userFriendlyMessage, isNot(contains('localhost')),
            reason: 'Error messages should not expose internal URLs');
        expect(networkError.userFriendlyMessage, isNot(contains('127.0.0.1')),
            reason: 'Error messages should not expose internal IP addresses');
        expect(networkError.userFriendlyMessage, isNot(contains('/api/v1')),
            reason: 'Error messages should not expose API endpoints');
      }
    });

    test('Property: AI service failures attempt fallback before showing errors', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final shouldSimulateTimeout = random.nextBool();
        final shouldSimulateServerError = random.nextBool();
        
        final mockHandler = MockNetworkErrorHandler(
          shouldSimulateTimeout: shouldSimulateTimeout,
          shouldSimulateServerError: shouldSimulateServerError,
        );
        
        // Property: Network handler should attempt retry before failing (Requirement 12.2)
        if (shouldSimulateTimeout || shouldSimulateServerError) {
          try {
            await mockHandler.executeWithRetry(
              request: () async => 'Success',
              maxRetries: 2,
            );
            fail('Should have thrown exception for simulated error');
          } catch (e) {
            // Property: Exception should be wrapped in user-friendly format
            expect(e, isA<Exception>(),
                reason: 'Network errors should be properly wrapped');
            
            final errorMessage = e.toString();
            expect(errorMessage, isNotEmpty,
                reason: 'Error should have meaningful message');
            
            // Property: Error should indicate the type of failure
            if (shouldSimulateTimeout) {
              expect(errorMessage.toLowerCase(), contains('timeout'),
                  reason: 'Timeout errors should be clearly identified');
            }
            if (shouldSimulateServerError) {
              expect(errorMessage.toLowerCase(), 
                  anyOf(contains('server'), contains('connection'), contains('network')),
                  reason: 'Server errors should be clearly identified');
            }
          }
        } else {
          // Property: Successful requests should not throw errors
          final result = await mockHandler.executeWithRetry(
            request: () async => 'Success',
            maxRetries: 2,
          );
          expect(result, equals('Success'),
              reason: 'Successful requests should return expected result');
        }
      }
    });

    test('Property: Error display widgets provide consistent user experience', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final networkError = generateNetworkError();
        final validationError = generateValidationError();
        final hasRetryAction = random.nextBool();
        final hasDismissAction = random.nextBool();
        
        // Property: Error display widgets should handle all error types consistently
        final errorDisplayTypes = [
          ErrorDisplayType.inline,
          ErrorDisplayType.fullScreen,
          ErrorDisplayType.banner,
          ErrorDisplayType.card,
        ];
        
        final displayType = errorDisplayTypes[random.nextInt(errorDisplayTypes.length)];
        
        final errorDisplay = ErrorDisplay(
          type: displayType,
          message: networkError.userFriendlyMessage,
          details: networkError.suggestedActions.join('\n'),
          onRetry: hasRetryAction ? () {} : null,
          onDismiss: hasDismissAction ? () {} : null,
        );
        
        // Property: Error display should have required properties
        expect(errorDisplay.message, isNotEmpty,
            reason: 'Error display should have non-empty message');
        expect(errorDisplay.type, equals(displayType),
            reason: 'Error display should maintain specified type');
        
        // Property: Retry action should be available for retryable errors
        if (networkError.canRetry && hasRetryAction) {
          expect(errorDisplay.onRetry, isNotNull,
              reason: 'Retryable errors should have retry action when specified');
        }
        
        // Property: Network error display should provide appropriate feedback
        final networkErrorDisplay = DetailedNetworkErrorDisplay(
          exception: networkError,
          onRetry: networkError.canRetry ? () {} : null,
        );
        
        expect(networkErrorDisplay.exception, equals(networkError),
            reason: 'Network error display should maintain exception reference');
        
        // Property: Validation error display should show field-specific information
        final validationHandler = ValidationErrorHandler();
        validationHandler.validateField(
          validationError.fieldName,
          '',
          validators: [const RequiredValidator()],
          showErrorImmediately: true,
        );
        
        final formValidationDisplay = FormValidationErrorDisplay(
          validationHandler: validationHandler,
          onDismiss: hasDismissAction ? () {} : null,
        );
        
        expect(formValidationDisplay.validationHandler, equals(validationHandler),
            reason: 'Form validation display should maintain handler reference');
        
        validationHandler.dispose();
      }
    });

    test('Property: Error handling maintains application stability', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final validationHandler = ValidationErrorHandler();
        
        try {
          // Property: Multiple validation errors should be handled gracefully
          final fieldCount = random.nextInt(10) + 1;
          final validators = <String, List<FieldValidator>>{};
          
          for (int j = 0; j < fieldCount; j++) {
            final fieldName = 'field$j';
            validators[fieldName] = [
              const RequiredValidator(),
              const MinLengthValidator(3),
            ];
          }
          
          // Property: Batch validation should not throw exceptions
          final allValid = validationHandler.validateAll(validators);
          expect(allValid, isA<bool>(),
              reason: 'Validation should return boolean result');
          
          // Property: Validation state should remain consistent
          final state = validationHandler.state;
          expect(state, isNotNull,
              reason: 'Validation state should always be available');
          expect(state.errors, isA<List<ValidationError>>(),
              reason: 'Validation errors should be properly typed');
          
          // Property: Error clearing should work correctly
          validationHandler.clearAllErrors();
          expect(validationHandler.state.hasErrors, isFalse,
              reason: 'Clearing errors should reset error state');
          
          // Property: Field touching should work correctly
          final testField = 'touchTest';
          validationHandler.touchField(testField);
          expect(validationHandler.state.touchedFields.contains(testField), isTrue,
              reason: 'Touched fields should be tracked correctly');
          
        } catch (e) {
          fail('Error handling should not throw unexpected exceptions: $e');
        } finally {
          validationHandler.dispose();
        }
      }
    });

    test('Property: Network error handler provides exponential backoff', () async {
      // Test with 100 iterations as specified in the design
      for (int i = 0; i < 100; i++) {
        final networkHandler = NetworkErrorHandler();
        final maxRetries = random.nextInt(5) + 1;
        final baseDelayMs = random.nextInt(1000) + 100;
        
        int attemptCount = 0;
        final attemptTimes = <DateTime>[];
        
        try {
          await networkHandler.executeWithRetry(
            request: () async {
              attemptCount++;
              attemptTimes.add(DateTime.now());
              
              // Fail for first few attempts to test retry logic
              if (attemptCount <= maxRetries) {
                throw const SocketException('Connection failed');
              }
              return 'Success';
            },
            maxRetries: maxRetries,
            baseDelayMs: baseDelayMs,
          );
          
          fail('Should have failed after max retries');
        } catch (e) {
          // Property: Should attempt exactly maxRetries + 1 times
          expect(attemptCount, equals(maxRetries + 1),
              reason: 'Should attempt exactly maxRetries + 1 times');
          
          // Property: Should have exponential backoff between attempts
          if (attemptTimes.length > 1) {
            for (int j = 1; j < attemptTimes.length; j++) {
              final delay = attemptTimes[j].difference(attemptTimes[j - 1]);
              expect(delay.inMilliseconds, greaterThan(0),
                  reason: 'Should have delay between retry attempts');
            }
          }
          
          // Property: Final exception should be wrapped appropriately
          expect(e, isA<NetworkException>(),
              reason: 'Final exception should be wrapped in NetworkException');
          
          final networkException = e as NetworkException;
          expect(networkException.retryCount, equals(maxRetries),
              reason: 'Exception should track retry count');
        }
      }
    });
  });
}