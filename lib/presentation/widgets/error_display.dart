import 'package:flutter/material.dart';
import '../../core/validation/validation_error_handler.dart';
import '../../core/network/network_error_handler.dart';

/// A widget for displaying error messages with consistent styling and actions.
/// 
/// Provides different error display modes and optional retry functionality.
class ErrorDisplay extends StatelessWidget {
  /// The error message to display
  final String message;
  
  /// Optional detailed error description
  final String? details;
  
  /// Callback for retry action
  final VoidCallback? onRetry;
  
  /// Callback for dismiss action
  final VoidCallback? onDismiss;
  
  /// Error display type
  final ErrorDisplayType type;
  
  /// Custom error icon
  final IconData? icon;

  const ErrorDisplay({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.onDismiss,
    this.type = ErrorDisplayType.card,
    this.icon,
  });

  /// Creates an inline error display
  const ErrorDisplay.inline({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.onDismiss,
    this.icon,
  }) : type = ErrorDisplayType.inline;

  /// Creates a full-screen error display
  const ErrorDisplay.fullScreen({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.onDismiss,
    this.icon,
  }) : type = ErrorDisplayType.fullScreen;

  /// Creates a banner error display
  const ErrorDisplay.banner({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.onDismiss,
    this.icon,
  }) : type = ErrorDisplayType.banner;

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case ErrorDisplayType.inline:
        return _buildInlineError(context);
      case ErrorDisplayType.fullScreen:
        return _buildFullScreenError(context);
      case ErrorDisplayType.banner:
        return _buildBannerError(context);
      case ErrorDisplayType.card:
        return _buildCardError(context);
    }
  }

  Widget _buildInlineError(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            icon ?? Icons.error_outline,
            color: theme.colorScheme.error,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  Widget _buildFullScreenError(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon ?? Icons.error_outline,
              size: 64,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
              textAlign: TextAlign.center,
            ),
            if (details != null) ...[
              const SizedBox(height: 8),
              Text(
                details!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onRetry != null) ...[
                  ElevatedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                  ),
                  if (onDismiss != null) const SizedBox(width: 8),
                ],
                if (onDismiss != null)
                  TextButton(
                    onPressed: onDismiss,
                    child: const Text('Dismiss'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerError(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        border: Border.all(
          color: theme.colorScheme.error.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon ?? Icons.warning,
            color: theme.colorScheme.onErrorContainer,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (details != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    details!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onErrorContainer.withOpacity(0.8),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: TextStyle(
                  color: theme.colorScheme.onErrorContainer,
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
    );
  }

  Widget _buildCardError(BuildContext context) {
    final theme = Theme.of(context);
    
    return Card(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  icon ?? Icons.error_outline,
                  color: theme.colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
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
            if (details != null) ...[
              const SizedBox(height: 8),
              Text(
                details!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer.withOpacity(0.8),
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Try Again'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Types of error display modes
enum ErrorDisplayType {
  /// Inline error display (minimal)
  inline,
  
  /// Full-screen error display (prominent)
  fullScreen,
  
  /// Banner error display (notification-style)
  banner,
  
  /// Card error display (default)
  card,
}

/// A specialized error widget for network errors
class NetworkErrorDisplay extends StatelessWidget {
  /// Callback for retry action
  final VoidCallback? onRetry;
  
  /// Whether to show as full screen
  final bool isFullScreen;

  const NetworkErrorDisplay({
    super.key,
    this.onRetry,
    this.isFullScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorDisplay(
      type: isFullScreen ? ErrorDisplayType.fullScreen : ErrorDisplayType.card,
      message: 'Connection Error',
      details: 'Please check your internet connection and try again.',
      icon: Icons.wifi_off,
      onRetry: onRetry,
    );
  }
}

/// A specialized error widget for validation errors
class ValidationErrorDisplay extends StatelessWidget {
  /// The validation error message
  final String message;
  
  /// Callback to dismiss the error
  final VoidCallback? onDismiss;

  const ValidationErrorDisplay({
    super.key,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return ErrorDisplay.banner(
      message: 'Validation Error',
      details: message,
      icon: Icons.warning,
      onDismiss: onDismiss,
    );
  }
}

/// A specialized error widget for network errors with detailed information
class DetailedNetworkErrorDisplay extends StatelessWidget {
  /// The network exception
  final NetworkException exception;
  
  /// Callback for retry action
  final VoidCallback? onRetry;
  
  /// Whether to show as full screen
  final bool isFullScreen;

  const DetailedNetworkErrorDisplay({
    super.key,
    required this.exception,
    this.onRetry,
    this.isFullScreen = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return ErrorDisplay(
      type: isFullScreen ? ErrorDisplayType.fullScreen : ErrorDisplayType.card,
      message: exception.userFriendlyMessage,
      details: _buildDetailsText(),
      icon: _getIconForErrorType(exception.type),
      onRetry: exception.canRetry ? onRetry : null,
    );
  }
  
  String _buildDetailsText() {
    final buffer = StringBuffer();
    
    // Add suggested actions
    final actions = exception.suggestedActions;
    if (actions.isNotEmpty) {
      buffer.writeln('Try the following:');
      for (final action in actions) {
        buffer.writeln('• $action');
      }
    }
    
    return buffer.toString().trim();
  }
  
  IconData _getIconForErrorType(NetworkErrorType type) {
    switch (type) {
      case NetworkErrorType.noConnection:
        return Icons.wifi_off;
      case NetworkErrorType.timeout:
        return Icons.access_time;
      case NetworkErrorType.serverError:
        return Icons.dns;
      case NetworkErrorType.rateLimited:
        return Icons.speed;
      case NetworkErrorType.requestFailed:
        return Icons.error_outline;
      case NetworkErrorType.unknown:
        return Icons.help_outline;
    }
  }
}

/// A specialized error widget for form validation errors
class FormValidationErrorDisplay extends StatelessWidget {
  /// The validation error handler
  final ValidationErrorHandler validationHandler;
  
  /// Optional title for the error display
  final String? title;
  
  /// Callback to dismiss the errors
  final VoidCallback? onDismiss;

  const FormValidationErrorDisplay({
    super.key,
    required this.validationHandler,
    this.title,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ValidationState>(
      valueListenable: validationHandler.stateNotifier,
      builder: (context, validationState, child) {
        if (!validationState.hasErrors) {
          return const SizedBox.shrink();
        }
        
        final theme = Theme.of(context);
        final errors = validationState.errors;
        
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
                          error.message,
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