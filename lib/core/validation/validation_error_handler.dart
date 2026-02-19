/// Validation error handling utilities with field-level validation and highlighting
/// 
/// This module provides comprehensive validation error handling including:
/// - Field-level validation with highlighting
/// - Consistent error message display
/// - Form validation state management
/// - Real-time validation feedback
library;

import 'package:flutter/material.dart';

/// Validation error handler for form fields and user input
class ValidationErrorHandler {
  final Map<String, ValidationError> _fieldErrors = {};
  final Map<String, String> _fieldValues = {};
  final Set<String> _touchedFields = {};
  
  /// Stream controller for validation state changes
  final ValueNotifier<ValidationState> _stateNotifier = ValueNotifier(
    ValidationState.initial(),
  );
  
  /// Current validation state
  ValidationState get state => _stateNotifier.value;
  
  /// Notifier for validation state changes
  ValueNotifier<ValidationState> get stateNotifier => _stateNotifier;
  
  /// Validates a field and updates the error state
  /// 
  /// [fieldName] - Name of the field being validated
  /// [value] - Current value of the field
  /// [validators] - List of validators to apply
  /// [showErrorImmediately] - Whether to show error immediately or wait for touch
  /// 
  /// Returns true if validation passes, false otherwise
  bool validateField(
    String fieldName,
    String value, {
    List<FieldValidator> validators = const [],
    bool showErrorImmediately = false,
  }) {
    _fieldValues[fieldName] = value;
    
    if (showErrorImmediately) {
      _touchedFields.add(fieldName);
    }
    
    // Run all validators
    ValidationError? error;
    for (final validator in validators) {
      final result = validator.validate(value);
      if (result != null) {
        error = ValidationError(
          fieldName: fieldName,
          message: result,
          severity: validator.severity,
          type: validator.type,
        );
        break;
      }
    }
    
    // Update error state
    if (error != null) {
      _fieldErrors[fieldName] = error;
    } else {
      _fieldErrors.remove(fieldName);
    }
    
    _updateState();
    return error == null;
  }
  
  /// Marks a field as touched (user has interacted with it)
  void touchField(String fieldName) {
    _touchedFields.add(fieldName);
    _updateState();
  }
  
  /// Gets the validation error for a specific field
  /// 
  /// [fieldName] - Name of the field
  /// [onlyIfTouched] - Whether to return error only if field was touched
  /// 
  /// Returns the validation error or null if no error
  ValidationError? getFieldError(String fieldName, {bool onlyIfTouched = true}) {
    if (onlyIfTouched && !_touchedFields.contains(fieldName)) {
      return null;
    }
    return _fieldErrors[fieldName];
  }
  
  /// Gets the error message for a specific field
  String? getFieldErrorMessage(String fieldName, {bool onlyIfTouched = true}) {
    return getFieldError(fieldName, onlyIfTouched: onlyIfTouched)?.message;
  }
  
  /// Checks if a field has an error
  bool hasFieldError(String fieldName, {bool onlyIfTouched = true}) {
    return getFieldError(fieldName, onlyIfTouched: onlyIfTouched) != null;
  }
  
  /// Gets all current validation errors
  List<ValidationError> getAllErrors({bool onlyTouched = true}) {
    if (onlyTouched) {
      return _fieldErrors.entries
          .where((entry) => _touchedFields.contains(entry.key))
          .map((entry) => entry.value)
          .toList();
    }
    return _fieldErrors.values.toList();
  }
  
  /// Validates all fields at once
  /// 
  /// [validators] - Map of field names to their validators
  /// [markAllTouched] - Whether to mark all fields as touched
  /// 
  /// Returns true if all validations pass
  bool validateAll(
    Map<String, List<FieldValidator>> validators, {
    bool markAllTouched = true,
  }) {
    bool allValid = true;
    
    for (final entry in validators.entries) {
      final fieldName = entry.key;
      final fieldValidators = entry.value;
      final value = _fieldValues[fieldName] ?? '';
      
      if (markAllTouched) {
        _touchedFields.add(fieldName);
      }
      
      final isValid = validateField(
        fieldName,
        value,
        validators: fieldValidators,
        showErrorImmediately: markAllTouched,
      );
      
      if (!isValid) {
        allValid = false;
      }
    }
    
    return allValid;
  }
  
  /// Clears validation error for a specific field
  void clearFieldError(String fieldName) {
    _fieldErrors.remove(fieldName);
    _updateState();
  }
  
  /// Clears all validation errors
  void clearAllErrors() {
    _fieldErrors.clear();
    _touchedFields.clear();
    _fieldValues.clear();
    _updateState();
  }
  
  /// Resets the validation state
  void reset() {
    clearAllErrors();
  }
  
  /// Updates the validation state and notifies listeners
  void _updateState() {
    final touchedErrors = _fieldErrors.entries
        .where((entry) => _touchedFields.contains(entry.key))
        .map((entry) => entry.value)
        .toList();
    
    _stateNotifier.value = ValidationState(
      hasErrors: touchedErrors.isNotEmpty,
      errors: touchedErrors,
      touchedFields: Set.from(_touchedFields),
      fieldValues: Map.from(_fieldValues),
    );
  }
  
  /// Disposes of resources
  void dispose() {
    _stateNotifier.dispose();
  }
}

/// Represents a validation error for a specific field
class ValidationError {
  final String fieldName;
  final String message;
  final ValidationSeverity severity;
  final ValidationType type;
  
  const ValidationError({
    required this.fieldName,
    required this.message,
    required this.severity,
    required this.type,
  });
  
  @override
  String toString() {
    return 'ValidationError(field: $fieldName, message: $message, severity: $severity)';
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ValidationError &&
        other.fieldName == fieldName &&
        other.message == message &&
        other.severity == severity &&
        other.type == type;
  }
  
  @override
  int get hashCode {
    return Object.hash(fieldName, message, severity, type);
  }
}

/// Current validation state
class ValidationState {
  final bool hasErrors;
  final List<ValidationError> errors;
  final Set<String> touchedFields;
  final Map<String, String> fieldValues;
  
  const ValidationState({
    required this.hasErrors,
    required this.errors,
    required this.touchedFields,
    required this.fieldValues,
  });
  
  factory ValidationState.initial() {
    return const ValidationState(
      hasErrors: false,
      errors: [],
      touchedFields: {},
      fieldValues: {},
    );
  }
  
  /// Gets errors for a specific field
  List<ValidationError> getFieldErrors(String fieldName) {
    return errors.where((error) => error.fieldName == fieldName).toList();
  }
  
  /// Checks if a field has errors
  bool hasFieldErrors(String fieldName) {
    return getFieldErrors(fieldName).isNotEmpty;
  }
  
  /// Gets the first error message for a field
  String? getFieldErrorMessage(String fieldName) {
    final fieldErrors = getFieldErrors(fieldName);
    return fieldErrors.isNotEmpty ? fieldErrors.first.message : null;
  }
  
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ValidationState &&
        other.hasErrors == hasErrors &&
        other.errors.length == errors.length &&
        other.touchedFields.length == touchedFields.length;
  }
  
  @override
  int get hashCode {
    return Object.hash(hasErrors, errors.length, touchedFields.length, fieldValues.length);
  }
}

/// Base class for field validators
abstract class FieldValidator {
  final ValidationSeverity severity;
  final ValidationType type;
  
  const FieldValidator({
    this.severity = ValidationSeverity.error,
    this.type = ValidationType.format,
  });
  
  /// Validates the given value
  /// Returns error message if validation fails, null if passes
  String? validate(String value);
}

/// Validator for required fields
class RequiredValidator extends FieldValidator {
  final String? customMessage;
  
  const RequiredValidator({
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.required);
  
  @override
  String? validate(String value) {
    if (value.trim().isEmpty) {
      return customMessage ?? 'This field is required';
    }
    return null;
  }
}

/// Validator for minimum length
class MinLengthValidator extends FieldValidator {
  final int minLength;
  final String? customMessage;
  
  const MinLengthValidator(
    this.minLength, {
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.length);
  
  @override
  String? validate(String value) {
    if (value.length < minLength) {
      return customMessage ?? 'Must be at least $minLength characters';
    }
    return null;
  }
}

/// Validator for maximum length
class MaxLengthValidator extends FieldValidator {
  final int maxLength;
  final String? customMessage;
  
  const MaxLengthValidator(
    this.maxLength, {
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.length);
  
  @override
  String? validate(String value) {
    if (value.length > maxLength) {
      return customMessage ?? 'Must be no more than $maxLength characters';
    }
    return null;
  }
}

/// Validator for numeric values
class NumericValidator extends FieldValidator {
  final String? customMessage;
  
  const NumericValidator({
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.format);
  
  @override
  String? validate(String value) {
    if (value.trim().isEmpty) return null; // Let RequiredValidator handle empty
    
    if (int.tryParse(value) == null) {
      return customMessage ?? 'Must be a valid number';
    }
    return null;
  }
}

/// Validator for numeric range
class RangeValidator extends FieldValidator {
  final int min;
  final int max;
  final String? customMessage;
  
  const RangeValidator(
    this.min,
    this.max, {
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.range);
  
  @override
  String? validate(String value) {
    if (value.trim().isEmpty) return null; // Let RequiredValidator handle empty
    
    final numValue = int.tryParse(value);
    if (numValue == null) {
      return 'Must be a valid number';
    }
    
    if (numValue < min || numValue > max) {
      return customMessage ?? 'Must be between $min and $max';
    }
    return null;
  }
}

/// Validator for email format
class EmailValidator extends FieldValidator {
  final String? customMessage;
  
  const EmailValidator({
    this.customMessage,
    super.severity,
  }) : super(type: ValidationType.format);
  
  @override
  String? validate(String value) {
    if (value.trim().isEmpty) return null; // Let RequiredValidator handle empty
    
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+$');
    if (!emailRegex.hasMatch(value)) {
      return customMessage ?? 'Must be a valid email address';
    }
    return null;
  }
}

/// Custom validator with a validation function
class CustomValidator extends FieldValidator {
  final String? Function(String) validationFunction;
  
  const CustomValidator(
    this.validationFunction, {
    super.severity,
    super.type,
  });
  
  @override
  String? validate(String value) {
    return validationFunction(value);
  }
}

/// Severity levels for validation errors
enum ValidationSeverity {
  error,
  warning,
  info,
}

/// Types of validation
enum ValidationType {
  required,
  format,
  length,
  range,
  custom,
}

/// Extension methods for ValidationSeverity
extension ValidationSeverityExtension on ValidationSeverity {
  Color getColor(BuildContext context) {
    final theme = Theme.of(context);
    switch (this) {
      case ValidationSeverity.error:
        return theme.colorScheme.error;
      case ValidationSeverity.warning:
        return Colors.orange;
      case ValidationSeverity.info:
        return theme.colorScheme.primary;
    }
  }
  
  IconData getIcon() {
    switch (this) {
      case ValidationSeverity.error:
        return Icons.error;
      case ValidationSeverity.warning:
        return Icons.warning;
      case ValidationSeverity.info:
        return Icons.info;
    }
  }
}