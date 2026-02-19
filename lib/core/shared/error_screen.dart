/// Error screen component
/// 
/// This screen is displayed when authentication state fails to load
/// or other critical errors occur throughout the application.

import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Error screen shown when critical errors occur
class ErrorScreen extends StatelessWidget {
  final String error;
  final VoidCallback? onRetry;
  final bool showDetails;
  
  const ErrorScreen({
    super.key,
    required this.error,
    this.onRetry,
    this.showDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Error icon
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.error_outline,
                    size: 64,
                    color: theme.colorScheme.error,
                  ),
                ),
                
                const SizedBox(height: AppSpacing.xl),
                
                // Error title
                Text(
                  'Something went wrong',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: AppSpacing.md),
                
                // Error message
                Text(
                  _getDisplayMessage(error),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                if (showDetails) ...[
                  const SizedBox(height: AppSpacing.md),
                  
                  // Error details (expandable)
                  ExpansionTile(
                    title: Text(
                      'Error Details',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(AppBorderRadius.md),
                        ),
                        child: Text(
                          error,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                
                const SizedBox(height: AppSpacing.xl),
                
                // Action buttons
                Column(
                  children: [
                    if (onRetry != null)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: onRetry,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ),
                    
                    const SizedBox(height: AppSpacing.md),
                    
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _showSupportDialog(context),
                        icon: const Icon(Icons.help_outline),
                        label: const Text('Get Help'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getDisplayMessage(String error) {
    final lowerError = error.toLowerCase();
    
    if (lowerError.contains('network') || lowerError.contains('connection')) {
      return 'Please check your internet connection and try again.';
    } else if (lowerError.contains('timeout')) {
      return 'The request timed out. Please try again.';
    } else if (lowerError.contains('permission')) {
      return 'Permission denied. Please check your account permissions.';
    } else if (lowerError.contains('not found')) {
      return 'The requested resource was not found.';
    } else if (lowerError.contains('unauthorized')) {
      return 'You are not authorized to access this resource.';
    } else {
      return 'An unexpected error occurred. Please try again or contact support if the problem persists.';
    }
  }

  void _showSupportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Get Help'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('If you continue to experience issues, you can:'),
            SizedBox(height: AppSpacing.md),
            Text('• Restart the app'),
            Text('• Check your internet connection'),
            Text('• Update the app to the latest version'),
            Text('• Contact our support team'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // TODO: Implement support contact functionality
            },
            child: const Text('Contact Support'),
          ),
        ],
      ),
    );
  }
}

/// Compact error display for use within other widgets
class ErrorDisplay extends StatelessWidget {
  final String message;
  final String? details;
  final VoidCallback? onRetry;
  final bool isFullScreen;
  
  const ErrorDisplay({
    super.key,
    required this.message,
    this.details,
    this.onRetry,
    this.isFullScreen = false,
  });

  /// Factory constructor for full-screen error display
  factory ErrorDisplay.fullScreen({
    required String message,
    String? details,
    VoidCallback? onRetry,
  }) {
    return ErrorDisplay(
      message: message,
      details: details,
      onRetry: onRetry,
      isFullScreen: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    final content = Column(
      mainAxisSize: isFullScreen ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.error_outline,
          size: isFullScreen ? 48 : 32,
          color: theme.colorScheme.error,
        ),
        
        SizedBox(height: isFullScreen ? AppSpacing.lg : AppSpacing.md),
        
        Text(
          message,
          style: isFullScreen 
              ? theme.textTheme.titleMedium
              : theme.textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
        
        if (details != null) ...[
          SizedBox(height: isFullScreen ? AppSpacing.md : AppSpacing.sm),
          Text(
            details!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
        
        if (onRetry != null) ...[
          SizedBox(height: isFullScreen ? AppSpacing.lg : AppSpacing.md),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ],
    );
    
    if (isFullScreen) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: content,
      );
    } else {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: content,
        ),
      );
    }
  }
}