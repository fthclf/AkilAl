/// Form validation mixin for easy integration of validation error handling
/// 
/// This mixin provides common validation functionality that can be mixed into
/// StatefulWidget states to provide consistent form validation across the app.
library;

import 'package:flutter/material.dart';
import '../../core/validation/validation_error_handler.dart';
import '../../core/config.dart';

/// Mixin that provides form validation functionality to StatefulWidget states
mixin FormValidationMixin<T extends StatefulWidget> on State<T> {
  late ValidationErrorHandler _validationHandler;
  
  /// The validation error handler instance
  ValidationErrorHandler get validationHandler => _validationHandler;
  
  @override
  void initState() {
    super.initState();
    _validationHandler = ValidationErrorHandler();
  }
  
  @override
  void dispose() {
    _validationHandler.dispose();
    super.dispose();
  }
  
  /// Common validators for decision-related fields
  
  /// Validators for decision title
  List<FieldValidator> get decisionTitleValidators => [
    const RequiredValidator(customMessage: 'Decision title is required'),
    const MinLengthValidator(3, customMessage: 'Title must be at least 3 characters'),
    const MaxLengthValidator(100, customMessage: 'Title must be no more than 100 characters'),
  ];
  
  /// Validators for option title
  List<FieldValidator> get optionTitleValidators => [
    const RequiredValidator(customMessage: 'Option title is required'),
    const MinLengthValidator(2, customMessage: 'Option title must be at least 2 characters'),
    const MaxLengthValidator(50, customMessage: 'Option title must be no more than 50 characters'),
  ];
  
  /// Validators for factor description
  List<FieldValidator> get factorDescriptionValidators => [
    const RequiredValidator(customMessage: 'Factor description is required'),
    const MinLengthValidator(5, customMessage: 'Description must be at least 5 characters'),
    const MaxLengthValidator(200, customMessage: 'Description must be no more than 200 characters'),
  ];
  
  /// Validators for factor weight
  List<FieldValidator> get factorWeightValidators => [
    const RequiredValidator(customMessage: 'Weight is required'),
    const NumericValidator(customMessage: 'Weight must be a number'),
    RangeValidator(
      AppConfig.minFactorWeight,
      AppConfig.maxFactorWeight,
      customMessage: 'Weight must be between ${AppConfig.minFactorWeight} and ${AppConfig.maxFactorWeight}',
    ),
  ];
  
  /// Validators for email fields
  List<FieldValidator> get emailValidators => [
    const RequiredValidator(customMessage: 'Email is required'),
    const EmailValidator(customMessage: 'Please enter a valid email address'),
  ];
  
  /// Validators for password fields
  List<FieldValidator> get passwordValidators => [
    const RequiredValidator(customMessage: 'Password is required'),
    const MinLengthValidator(6, customMessage: 'Password must be at least 6 characters'),
  ];
  
  /// Validates all fields in the form
  /// 
  /// [fieldValidators] - Map of field names to their validators
  /// [showErrors] - Whether to show errors immediately
  /// 
  /// Returns true if all validations pass
  bool validateForm(Map<String, List<FieldValidator>> fieldValidators, {bool showErrors = true}) {
    return _validationHandler.validateAll(fieldValidators, markAllTouched: showErrors);
  }
  
  /// Validates a specific field
  /// 
  /// [fieldName] - Name of the field to validate
  /// [value] - Current value of the field
  /// [validators] - List of validators to apply
  /// 
  /// Returns true if validation passes
  bool validateField(String fieldName, String value, List<FieldValidator> validators) {
    return _validationHandler.validateField(fieldName, value, validators: validators);
  }
  
  /// Gets the error message for a field
  String? getFieldError(String fieldName) {
    return _validationHandler.getFieldErrorMessage(fieldName);
  }
  
  /// Checks if a field has an error
  bool hasFieldError(String fieldName) {
    return _validationHandler.hasFieldError(fieldName);
  }
  
  /// Clears all validation errors
  void clearValidationErrors() {
    _validationHandler.clearAllErrors();
  }
  
  /// Clears error for a specific field
  void clearFieldError(String fieldName) {
    _validationHandler.clearFieldError(fieldName);
  }
  
  /// Shows a validation error snackbar
  void showValidationErrorSnackBar(BuildContext context, {String? message}) {
    final errors = _validationHandler.getAllErrors();
    if (errors.isEmpty && message == null) return;
    
    final errorMessage = message ?? 'Please fix the validation errors and try again.';
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(context).colorScheme.onError,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(errorMessage)),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Theme.of(context).colorScheme.onError,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }
  
  /// Shows a success snackbar
  void showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              Icons.check_circle_outline,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  /// Creates a validator for confirming password match
  FieldValidator createPasswordConfirmValidator(String originalPassword) {
    return CustomValidator(
      (value) {
        if (value != originalPassword) {
          return 'Passwords do not match';
        }
        return null;
      },
      type: ValidationType.custom,
    );
  }
  
  /// Creates a validator for unique values in a list
  FieldValidator createUniqueValidator(List<String> existingValues, {String? customMessage}) {
    return CustomValidator(
      (value) {
        if (existingValues.contains(value.trim())) {
          return customMessage ?? 'This value already exists';
        }
        return null;
      },
      type: ValidationType.custom,
    );
  }
  
  /// Creates a validator for factor impact values
  FieldValidator get factorImpactValidator {
    return CustomValidator(
      (value) {
        final intValue = int.tryParse(value);
        if (intValue == null) {
          return 'Impact must be a number';
        }
        if (intValue != AppConfig.positiveImpact && intValue != AppConfig.negativeImpact) {
          return 'Impact must be ${AppConfig.positiveImpact} (positive) or ${AppConfig.negativeImpact} (negative)';
        }
        return null;
      },
      type: ValidationType.custom,
    );
  }
  
  /// Validates decision data before saving
  bool validateDecisionData({
    required String title,
    required List<String> optionTitles,
    required Map<String, List<Map<String, dynamic>>> optionFactors,
  }) {
    final validators = <String, List<FieldValidator>>{
      'title': decisionTitleValidators,
    };
    
    // Validate option titles
    for (int i = 0; i < optionTitles.length; i++) {
      validators['option_$i'] = optionTitleValidators;
    }
    
    // Validate factors for each option
    for (final entry in optionFactors.entries) {
      final optionId = entry.key;
      final factors = entry.value;
      
      for (int i = 0; i < factors.length; i++) {
        validators['${optionId}_factor_${i}_description'] = factorDescriptionValidators;
        validators['${optionId}_factor_${i}_weight'] = factorWeightValidators;
        validators['${optionId}_factor_${i}_impact'] = [factorImpactValidator];
      }
    }
    
    // Set field values for validation
    _validationHandler.validateField('title', title, validators: validators['title']!);
    
    for (int i = 0; i < optionTitles.length; i++) {
      _validationHandler.validateField('option_$i', optionTitles[i], validators: validators['option_$i']!);
    }
    
    for (final entry in optionFactors.entries) {
      final optionId = entry.key;
      final factors = entry.value;
      
      for (int i = 0; i < factors.length; i++) {
        final factor = factors[i];
        _validationHandler.validateField(
          '${optionId}_factor_${i}_description',
          factor['description']?.toString() ?? '',
          validators: validators['${optionId}_factor_${i}_description']!,
        );
        _validationHandler.validateField(
          '${optionId}_factor_${i}_weight',
          factor['weight']?.toString() ?? '',
          validators: validators['${optionId}_factor_${i}_weight']!,
        );
        _validationHandler.validateField(
          '${optionId}_factor_${i}_impact',
          factor['impact']?.toString() ?? '',
          validators: validators['${optionId}_factor_${i}_impact']!,
        );
      }
    }
    
    return !_validationHandler.state.hasErrors;
  }
}