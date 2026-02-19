/// Validated form field widgets with integrated error handling and highlighting
/// 
/// This module provides form field widgets that integrate with the validation
/// error handler to provide real-time validation feedback and consistent
/// error display across the application.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/validation/validation_error_handler.dart';

/// A text form field with integrated validation error handling
class ValidatedTextField extends StatefulWidget {
  final String fieldName;
  final ValidationErrorHandler validationHandler;
  final List<FieldValidator> validators;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;
  final int? maxLength;
  final bool enabled;
  final String? initialValue;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onTap;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool validateOnChange;
  final bool showErrorImmediately;
  final TextStyle? style;
  final InputDecoration? decoration;

  const ValidatedTextField({
    super.key,
    required this.fieldName,
    required this.validationHandler,
    this.validators = const [],
    this.labelText,
    this.hintText,
    this.helperText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
    this.maxLength,
    this.enabled = true,
    this.initialValue,
    this.onChanged,
    this.onTap,
    this.controller,
    this.focusNode,
    this.validateOnChange = true,
    this.showErrorImmediately = false,
    this.style,
    this.decoration,
  });

  @override
  State<ValidatedTextField> createState() => _ValidatedTextFieldState();
}

class _ValidatedTextFieldState extends State<ValidatedTextField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? TextEditingController(text: widget.initialValue);
    _focusNode = widget.focusNode ?? FocusNode();
    
    _focusNode.addListener(_onFocusChange);
    
    // Initial validation if there's an initial value
    if (_controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _validateField(_controller.text);
      });
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onFocusChange() {
    setState(() {
      _hasFocus = _focusNode.hasFocus;
    });
    
    // Mark field as touched when focus is lost
    if (!_hasFocus) {
      widget.validationHandler.touchField(widget.fieldName);
      _validateField(_controller.text);
    }
  }

  void _validateField(String value) {
    widget.validationHandler.validateField(
      widget.fieldName,
      value,
      validators: widget.validators,
      showErrorImmediately: widget.showErrorImmediately,
    );
  }

  void _onChanged(String value) {
    if (widget.validateOnChange) {
      _validateField(value);
    }
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ValidationState>(
      valueListenable: widget.validationHandler.stateNotifier,
      builder: (context, validationState, child) {
        final hasError = validationState.hasFieldErrors(widget.fieldName);
        final errorMessage = validationState.getFieldErrorMessage(widget.fieldName);
        final theme = Theme.of(context);
        
        // Determine border color based on validation state
        Color? borderColor;
        if (hasError) {
          borderColor = theme.colorScheme.error;
        } else if (_hasFocus) {
          borderColor = theme.colorScheme.primary;
        }
        
        final decoration = widget.decoration ?? InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          helperText: widget.helperText,
          prefixIcon: widget.prefixIcon,
          suffixIcon: widget.suffixIcon,
          errorText: hasError ? errorMessage : null,
          errorMaxLines: 2,
          border: OutlineInputBorder(
            borderSide: BorderSide(
              color: borderColor ?? theme.colorScheme.outline,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: borderColor ?? theme.colorScheme.outline,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: borderColor ?? theme.colorScheme.primary,
              width: 2,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: theme.colorScheme.error,
            ),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: theme.colorScheme.error,
              width: 2,
            ),
          ),
        );

        return TextFormField(
          controller: _controller,
          focusNode: _focusNode,
          decoration: decoration,
          obscureText: widget.obscureText,
          keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          maxLines: widget.maxLines,
          maxLength: widget.maxLength,
          enabled: widget.enabled,
          style: widget.style,
          onChanged: _onChanged,
          onTap: widget.onTap,
        );
      },
    );
  }
}

/// A dropdown form field with integrated validation error handling
class ValidatedDropdownField<T> extends StatefulWidget {
  final String fieldName;
  final ValidationErrorHandler validationHandler;
  final List<FieldValidator> validators;
  final String? labelText;
  final String? hintText;
  final String? helperText;
  final Widget? prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final bool enabled;
  final bool validateOnChange;
  final bool showErrorImmediately;
  final InputDecoration? decoration;

  const ValidatedDropdownField({
    super.key,
    required this.fieldName,
    required this.validationHandler,
    required this.items,
    this.validators = const [],
    this.labelText,
    this.hintText,
    this.helperText,
    this.prefixIcon,
    this.value,
    this.onChanged,
    this.enabled = true,
    this.validateOnChange = true,
    this.showErrorImmediately = false,
    this.decoration,
  });

  @override
  State<ValidatedDropdownField<T>> createState() => _ValidatedDropdownFieldState<T>();
}

class _ValidatedDropdownFieldState<T> extends State<ValidatedDropdownField<T>> {
  T? _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value;
    
    // Initial validation if there's an initial value
    if (_currentValue != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _validateField(_currentValue.toString());
      });
    }
  }

  void _validateField(String value) {
    widget.validationHandler.validateField(
      widget.fieldName,
      value,
      validators: widget.validators,
      showErrorImmediately: widget.showErrorImmediately,
    );
  }

  void _onChanged(T? value) {
    setState(() {
      _currentValue = value;
    });
    
    widget.validationHandler.touchField(widget.fieldName);
    
    if (widget.validateOnChange) {
      _validateField(value?.toString() ?? '');
    }
    
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ValidationState>(
      valueListenable: widget.validationHandler.stateNotifier,
      builder: (context, validationState, child) {
        final hasError = validationState.hasFieldErrors(widget.fieldName);
        final errorMessage = validationState.getFieldErrorMessage(widget.fieldName);
        final theme = Theme.of(context);
        
        final decoration = widget.decoration ?? InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          helperText: widget.helperText,
          prefixIcon: widget.prefixIcon,
          errorText: hasError ? errorMessage : null,
          errorMaxLines: 2,
          border: const OutlineInputBorder(),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(
              color: theme.colorScheme.error,
            ),
          ),
        );

        return DropdownButtonFormField<T>(
          value: _currentValue,
          items: widget.items,
          onChanged: widget.enabled ? _onChanged : null,
          decoration: decoration,
        );
      },
    );
  }
}

/// A slider form field with integrated validation error handling
class ValidatedSliderField extends StatefulWidget {
  final String fieldName;
  final ValidationErrorHandler validationHandler;
  final List<FieldValidator> validators;
  final String? labelText;
  final String? helperText;
  final double min;
  final double max;
  final int? divisions;
  final double value;
  final ValueChanged<double>? onChanged;
  final bool enabled;
  final bool validateOnChange;
  final bool showErrorImmediately;
  final String Function(double)? valueFormatter;

  const ValidatedSliderField({
    super.key,
    required this.fieldName,
    required this.validationHandler,
    required this.min,
    required this.max,
    required this.value,
    this.validators = const [],
    this.labelText,
    this.helperText,
    this.divisions,
    this.onChanged,
    this.enabled = true,
    this.validateOnChange = true,
    this.showErrorImmediately = false,
    this.valueFormatter,
  });

  @override
  State<ValidatedSliderField> createState() => _ValidatedSliderFieldState();
}

class _ValidatedSliderFieldState extends State<ValidatedSliderField> {
  late double _currentValue;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.value;
    
    // Initial validation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _validateField(_currentValue);
    });
  }

  void _validateField(double value) {
    widget.validationHandler.validateField(
      widget.fieldName,
      value.toString(),
      validators: widget.validators,
      showErrorImmediately: widget.showErrorImmediately,
    );
  }

  void _onChanged(double value) {
    setState(() {
      _currentValue = value;
    });
    
    widget.validationHandler.touchField(widget.fieldName);
    
    if (widget.validateOnChange) {
      _validateField(value);
    }
    
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ValidationState>(
      valueListenable: widget.validationHandler.stateNotifier,
      builder: (context, validationState, child) {
        final hasError = validationState.hasFieldErrors(widget.fieldName);
        final errorMessage = validationState.getFieldErrorMessage(widget.fieldName);
        final theme = Theme.of(context);
        
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.labelText != null) ...[
              Text(
                widget.labelText!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: hasError ? theme.colorScheme.error : null,
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            Row(
              children: [
                Text(
                  widget.min.toString(),
                  style: theme.textTheme.bodySmall,
                ),
                Expanded(
                  child: Slider(
                    value: _currentValue,
                    min: widget.min,
                    max: widget.max,
                    divisions: widget.divisions,
                    onChanged: widget.enabled ? _onChanged : null,
                    activeColor: hasError ? theme.colorScheme.error : null,
                  ),
                ),
                Text(
                  widget.max.toString(),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            
            Center(
              child: Text(
                widget.valueFormatter?.call(_currentValue) ?? _currentValue.toString(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: hasError ? theme.colorScheme.error : theme.colorScheme.primary,
                ),
              ),
            ),
            
            if (widget.helperText != null && !hasError) ...[
              const SizedBox(height: 4),
              Text(
                widget.helperText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            
            if (hasError) ...[
              const SizedBox(height: 4),
              Text(
                errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// A validation summary widget that shows all current validation errors
class ValidationSummary extends StatelessWidget {
  final ValidationErrorHandler validationHandler;
  final String? title;
  final bool showOnlyTouched;
  final VoidCallback? onDismiss;

  const ValidationSummary({
    super.key,
    required this.validationHandler,
    this.title,
    this.showOnlyTouched = true,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ValidationState>(
      valueListenable: validationHandler.stateNotifier,
      builder: (context, validationState, child) {
        final errors = validationState.errors;
        
        if (errors.isEmpty) {
          return const SizedBox.shrink();
        }
        
        final theme = Theme.of(context);
        
        return Card(
          color: theme.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title ?? 'Please fix the following errors:',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: theme.colorScheme.onErrorContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (onDismiss != null)
                      IconButton(
                        onPressed: onDismiss,
                        icon: Icon(
                          Icons.close,
                          color: theme.colorScheme.onErrorContainer,
                          size: 20,
                        ),
                        tooltip: 'Dismiss',
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                ...errors.map((error) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        error.severity.getIcon(),
                        size: 16,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${error.fieldName}: ${error.message}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                )),
              ],
            ),
          ),
        );
      },
    );
  }
}