import 'package:flutter_test/flutter_test.dart';
import '../../../lib/core/validation/validation_error_handler.dart';

void main() {
  group('ValidationErrorHandler', () {
    late ValidationErrorHandler validationHandler;

    setUp(() {
      validationHandler = ValidationErrorHandler();
    });

    tearDown(() {
      validationHandler.dispose();
    });

    test('should validate required field correctly', () {
      // Arrange
      const validators = [RequiredValidator()];

      // Act
      final isValid = validationHandler.validateField(
        'testField',
        '',
        validators: validators,
        showErrorImmediately: true,
      );

      // Assert
      expect(isValid, false);
      expect(validationHandler.hasFieldError('testField'), true);
      expect(validationHandler.getFieldErrorMessage('testField'), 'This field is required');
    });

    test('should validate min length correctly', () {
      // Arrange
      const validators = [MinLengthValidator(5)];

      // Act
      final isValid = validationHandler.validateField(
        'testField',
        'abc',
        validators: validators,
        showErrorImmediately: true,
      );

      // Assert
      expect(isValid, false);
      expect(validationHandler.hasFieldError('testField'), true);
      expect(validationHandler.getFieldErrorMessage('testField'), 'Must be at least 5 characters');
    });

    test('should validate range correctly', () {
      // Arrange
      const validators = [RangeValidator(1, 5)];

      // Act
      final isValid = validationHandler.validateField(
        'testField',
        '10',
        validators: validators,
        showErrorImmediately: true,
      );

      // Assert
      expect(isValid, false);
      expect(validationHandler.hasFieldError('testField'), true);
      expect(validationHandler.getFieldErrorMessage('testField'), 'Must be between 1 and 5');
    });

    test('should pass validation with valid input', () {
      // Arrange
      const validators = [
        RequiredValidator(),
        MinLengthValidator(3),
        MaxLengthValidator(10),
      ];

      // Act
      final isValid = validationHandler.validateField(
        'testField',
        'valid',
        validators: validators,
        showErrorImmediately: true,
      );

      // Assert
      expect(isValid, true);
      expect(validationHandler.hasFieldError('testField'), false);
    });

    test('should clear field error', () {
      // Arrange
      const validators = [RequiredValidator()];
      validationHandler.validateField(
        'testField',
        '',
        validators: validators,
        showErrorImmediately: true,
      );

      // Act
      validationHandler.clearFieldError('testField');

      // Assert
      expect(validationHandler.hasFieldError('testField'), false);
    });

    test('should validate all fields', () {
      // Arrange
      final validators = {
        'field1': [const RequiredValidator()],
        'field2': [const MinLengthValidator(5)],
      };

      // Set field values
      validationHandler.validateField('field1', 'valid', validators: []);
      validationHandler.validateField('field2', 'abc', validators: []);

      // Act
      final allValid = validationHandler.validateAll(validators);

      // Assert
      expect(allValid, false);
      expect(validationHandler.state.hasErrors, true);
    });
  });
}