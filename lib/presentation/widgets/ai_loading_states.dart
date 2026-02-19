import 'package:flutter/material.dart';

/// A widget that provides consistent loading states for AI operations.
/// 
/// Shows different loading animations and messages based on the AI operation type.
class AILoadingStates extends StatefulWidget {
  /// The type of AI operation being performed
  final AIOperationType operationType;
  
  /// Custom loading message (optional)
  final String? customMessage;
  
  /// Whether to show a cancel button
  final bool showCancelButton;
  
  /// Callback when cancel is pressed
  final VoidCallback? onCancel;
  
  /// Size of the loading indicator
  final double size;

  const AILoadingStates({
    super.key,
    required this.operationType,
    this.customMessage,
    this.showCancelButton = false,
    this.onCancel,
    this.size = 24,
  });

  @override
  State<AILoadingStates> createState() => _AILoadingStatesState();
}

class _AILoadingStatesState extends State<AILoadingStates>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    _rotationController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );
    
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));
    
    _pulseController.repeat(reverse: true);
    _rotationController.repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated loading indicator
            _buildLoadingIndicator(theme),
            
            const SizedBox(height: 16),
            
            // Loading message
            Text(
              widget.customMessage ?? _getDefaultMessage(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 8),
            
            // Operation-specific subtitle
            Text(
              _getOperationSubtitle(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
              ),
              textAlign: TextAlign.center,
            ),
            
            // Cancel button
            if (widget.showCancelButton && widget.onCancel != null) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: widget.onCancel,
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator(ThemeData theme) {
    switch (widget.operationType) {
      case AIOperationType.generating:
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: widget.size * 2,
                height: widget.size * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.amber.withOpacity(0.3),
                ),
                child: Icon(
                  Icons.lightbulb,
                  size: widget.size,
                  color: Colors.amber,
                ),
              ),
            );
          },
        );
        
      case AIOperationType.analyzing:
        return AnimatedBuilder(
          animation: _rotationAnimation,
          builder: (context, child) {
            return Transform.rotate(
              angle: _rotationAnimation.value * 2 * 3.14159,
              child: Container(
                width: widget.size * 2,
                height: widget.size * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue.withOpacity(0.3),
                ),
                child: Icon(
                  Icons.psychology,
                  size: widget.size,
                  color: Colors.blue,
                ),
              ),
            );
          },
        );
        
      case AIOperationType.detecting:
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Container(
                width: widget.size * 2,
                height: widget.size * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.orange.withOpacity(0.3),
                ),
                child: Icon(
                  Icons.search,
                  size: widget.size,
                  color: Colors.orange,
                ),
              ),
            );
          },
        );
        
      case AIOperationType.processing:
      default:
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation<Color>(
              theme.colorScheme.primary,
            ),
          ),
        );
    }
  }

  String _getDefaultMessage() {
    switch (widget.operationType) {
      case AIOperationType.generating:
        return 'AI is generating suggestions...';
      case AIOperationType.analyzing:
        return 'AI is analyzing your decision...';
      case AIOperationType.detecting:
        return 'AI is detecting issues...';
      case AIOperationType.processing:
        return 'AI is processing...';
    }
  }

  String _getOperationSubtitle() {
    switch (widget.operationType) {
      case AIOperationType.generating:
        return 'This may take a few seconds';
      case AIOperationType.analyzing:
        return 'Reviewing factors and scores';
      case AIOperationType.detecting:
        return 'Checking for duplicates and contradictions';
      case AIOperationType.processing:
        return 'Please wait...';
    }
  }
}

/// Types of AI operations that can be performed
enum AIOperationType {
  /// Generating suggestions
  generating,
  
  /// Analyzing decision
  analyzing,
  
  /// Detecting issues
  detecting,
  
  /// General processing
  processing,
}

/// A simple AI loading button that shows loading state
class AILoadingButton extends StatelessWidget {
  /// Whether the AI operation is in progress
  final bool isLoading;
  
  /// Button text when not loading
  final String text;
  
  /// Loading text (optional)
  final String? loadingText;
  
  /// Callback when button is pressed
  final VoidCallback? onPressed;
  
  /// Button icon
  final IconData icon;
  
  /// AI operation type for loading state
  final AIOperationType operationType;

  const AILoadingButton({
    super.key,
    required this.isLoading,
    required this.text,
    required this.icon,
    required this.operationType,
    this.loadingText,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: isLoading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
            )
          : Icon(icon, size: 16),
      label: Text(
        isLoading 
            ? (loadingText ?? _getDefaultLoadingText()) 
            : text,
      ),
    );
  }

  String _getDefaultLoadingText() {
    switch (operationType) {
      case AIOperationType.generating:
        return 'Generating...';
      case AIOperationType.analyzing:
        return 'Analyzing...';
      case AIOperationType.detecting:
        return 'Detecting...';
      case AIOperationType.processing:
        return 'Processing...';
    }
  }
}

/// A compact AI status indicator
class AIStatusIndicator extends StatelessWidget {
  /// The current AI operation status
  final AIStatus status;
  
  /// Optional status message
  final String? message;
  
  /// Size of the indicator
  final double size;

  const AIStatusIndicator({
    super.key,
    required this.status,
    this.message,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildStatusIcon(theme),
        if (message != null) ...[
          const SizedBox(width: 4),
          Text(
            message!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _getStatusColor(theme),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildStatusIcon(ThemeData theme) {
    switch (status) {
      case AIStatus.idle:
        return Icon(
          Icons.smart_toy_outlined,
          size: size,
          color: theme.colorScheme.onSurfaceVariant,
        );
      case AIStatus.loading:
        return SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
              theme.colorScheme.primary,
            ),
          ),
        );
      case AIStatus.success:
        return Icon(
          Icons.check_circle_outline,
          size: size,
          color: Colors.green,
        );
      case AIStatus.error:
        return Icon(
          Icons.error_outline,
          size: size,
          color: theme.colorScheme.error,
        );
    }
  }

  Color _getStatusColor(ThemeData theme) {
    switch (status) {
      case AIStatus.idle:
        return theme.colorScheme.onSurfaceVariant;
      case AIStatus.loading:
        return theme.colorScheme.primary;
      case AIStatus.success:
        return Colors.green;
      case AIStatus.error:
        return theme.colorScheme.error;
    }
  }
}

/// AI operation status
enum AIStatus {
  /// AI is idle
  idle,
  
  /// AI is processing
  loading,
  
  /// AI operation completed successfully
  success,
  
  /// AI operation failed
  error,
}