import 'package:flutter/material.dart';

/// A loading overlay widget that displays a loading indicator with optional message.
/// 
/// Can be used as a full-screen overlay or as a widget within a specific area.
/// Provides consistent loading states across the application.
class LoadingOverlay extends StatelessWidget {
  /// Whether the loading overlay is visible
  final bool isLoading;
  
  /// The child widget to display when not loading
  final Widget child;
  
  /// Optional loading message to display
  final String? message;
  
  /// Whether to show as a full-screen overlay
  final bool isFullScreen;
  
  /// Custom loading widget (defaults to CircularProgressIndicator)
  final Widget? loadingWidget;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.isFullScreen = false,
    this.loadingWidget,
  });

  /// Creates a full-screen loading overlay
  const LoadingOverlay.fullScreen({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.loadingWidget,
  }) : isFullScreen = true;

  @override
  Widget build(BuildContext context) {
    if (!isLoading) {
      return child;
    }

    return Stack(
      children: [
        child,
        if (isLoading)
          Positioned.fill(
            child: Container(
              color: isFullScreen 
                  ? Colors.black54 
                  : Theme.of(context).colorScheme.surface.withOpacity(0.8),
              child: Center(
                child: _buildLoadingContent(context),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildLoadingContent(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          loadingWidget ?? const CircularProgressIndicator(),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// A simple loading widget for inline use
class LoadingWidget extends StatelessWidget {
  /// Optional loading message
  final String? message;
  
  /// Size of the loading indicator
  final double? size;

  const LoadingWidget({
    super.key,
    this.message,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size ?? 24,
            height: size ?? 24,
            child: const CircularProgressIndicator(),
          ),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(
              message!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

/// A loading button that shows loading state
class LoadingButton extends StatelessWidget {
  /// Whether the button is in loading state
  final bool isLoading;
  
  /// Button text when not loading
  final String text;
  
  /// Loading text (optional)
  final String? loadingText;
  
  /// Callback when button is pressed
  final VoidCallback? onPressed;
  
  /// Button style
  final ButtonStyle? style;
  
  /// Button icon (optional)
  final Widget? icon;

  const LoadingButton({
    super.key,
    required this.isLoading,
    required this.text,
    this.loadingText,
    this.onPressed,
    this.style,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (icon != null) {
      return ElevatedButton.icon(
        onPressed: isLoading ? null : onPressed,
        style: style,
        icon: isLoading 
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : icon!,
        label: Text(isLoading ? (loadingText ?? 'Loading...') : text),
      );
    }

    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: style,
      child: isLoading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 8),
                Text(loadingText ?? 'Loading...'),
              ],
            )
          : Text(text),
    );
  }
}