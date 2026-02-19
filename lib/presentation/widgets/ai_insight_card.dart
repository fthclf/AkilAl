import 'package:flutter/material.dart';

/// A card widget for displaying AI-generated insights, suggestions, and explanations.
/// 
/// Provides consistent styling for AI content with loading states and interaction capabilities.
class AIInsightCard extends StatelessWidget {
  /// The type of AI insight being displayed
  final AIInsightType type;
  
  /// The AI-generated content to display
  final String? content;
  
  /// Whether the AI is currently processing
  final bool isLoading;
  
  /// Error message if AI processing failed
  final String? error;
  
  /// Callback when the user wants to retry
  final VoidCallback? onRetry;
  
  /// Callback when the user wants to refresh the content
  final VoidCallback? onRefresh;
  
  /// Additional actions for the card
  final List<Widget>? actions;
  
  /// Whether the card can be collapsed/expanded
  final bool isCollapsible;
  
  /// Whether the card is initially expanded
  final bool initiallyExpanded;

  const AIInsightCard({
    super.key,
    required this.type,
    this.content,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.actions,
    this.isCollapsible = false,
    this.initiallyExpanded = true,
  });

  /// Creates a suggestions card
  const AIInsightCard.suggestions({
    super.key,
    this.content,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.actions,
    this.isCollapsible = false,
    this.initiallyExpanded = true,
  }) : type = AIInsightType.suggestions;

  /// Creates an explanation card
  const AIInsightCard.explanation({
    super.key,
    this.content,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.actions,
    this.isCollapsible = false,
    this.initiallyExpanded = true,
  }) : type = AIInsightType.explanation;

  /// Creates an issue detection card
  const AIInsightCard.issues({
    super.key,
    this.content,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onRefresh,
    this.actions,
    this.isCollapsible = false,
    this.initiallyExpanded = true,
  }) : type = AIInsightType.issues;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (isCollapsible) {
      return _buildCollapsibleCard(theme);
    } else {
      return _buildStaticCard(theme);
    }
  }

  Widget _buildCollapsibleCard(ThemeData theme) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: _getTypeIcon(theme),
        title: Text(
          _getTypeTitle(),
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: _getTypeSubtitle() != null
            ? Text(
                _getTypeSubtitle()!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : null,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildCardContent(theme),
          ),
        ],
      ),
    );
  }

  Widget _buildStaticCard(ThemeData theme) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                _getTypeIcon(theme),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getTypeTitle(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_getTypeSubtitle() != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _getTypeSubtitle()!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (onRefresh != null && !isLoading)
                  IconButton(
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Yenile',
                  ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Content
            _buildCardContent(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildCardContent(ThemeData theme) {
    if (isLoading) {
      return _buildLoadingContent(theme);
    } else if (error != null) {
      return _buildErrorContent(theme);
    } else if (content != null && content!.isNotEmpty) {
      return _buildContentDisplay(theme);
    } else {
      return _buildEmptyContent(theme);
    }
  }

  Widget _buildLoadingContent(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              _getLoadingMessage(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorContent(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: theme.colorScheme.error.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline,
                color: theme.colorScheme.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'AI İşleme Başarısız',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            error!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onErrorContainer,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Tekrar Dene'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildContentDisplay(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _getTypeColor(theme).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _getTypeColor(theme).withOpacity(0.3),
            ),
          ),
          child: Text(
            content!,
            style: theme.textTheme.bodyMedium,
          ),
        ),
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: actions!,
          ),
        ],
      ],
    );
  }

  Widget _buildEmptyContent(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _getEmptyIcon(),
              size: 48,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              _getEmptyMessage(),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _getTypeIcon(ThemeData theme) {
    IconData iconData;
    Color color;
    
    switch (type) {
      case AIInsightType.suggestions:
        iconData = Icons.lightbulb_outline;
        color = Colors.amber;
        break;
      case AIInsightType.explanation:
        iconData = Icons.psychology_outlined;
        color = Colors.blue;
        break;
      case AIInsightType.issues:
        iconData = Icons.warning_outlined;
        color = Colors.orange;
        break;
    }
    
    return Icon(iconData, color: color);
  }

  String _getTypeTitle() {
    switch (type) {
      case AIInsightType.suggestions:
        return 'AI Önerileri';
      case AIInsightType.explanation:
        return 'AI Açıklaması';
      case AIInsightType.issues:
        return 'Tespit Edilen Sorunlar';
    }
  }

  String? _getTypeSubtitle() {
    switch (type) {
      case AIInsightType.suggestions:
        return 'Kararınız için dikkate almanız gereken faktörler';
      case AIInsightType.explanation:
        return 'Bir seçeneğin neden diğerlerinden daha yüksek puan aldığı';
      case AIInsightType.issues:
        return 'Faktörlerinizdeki olası sorunlar';
    }
  }

  Color _getTypeColor(ThemeData theme) {
    switch (type) {
      case AIInsightType.suggestions:
        return Colors.amber;
      case AIInsightType.explanation:
        return Colors.blue;
      case AIInsightType.issues:
        return Colors.orange;
    }
  }

  String _getLoadingMessage() {
    switch (type) {
      case AIInsightType.suggestions:
        return 'AI öneriler oluşturuyor...';
      case AIInsightType.explanation:
        return 'AI kararınızı analiz ediyor...';
      case AIInsightType.issues:
        return 'AI sorunları kontrol ediyor...';
    }
  }

  IconData _getEmptyIcon() {
    switch (type) {
      case AIInsightType.suggestions:
        return Icons.lightbulb_outline;
      case AIInsightType.explanation:
        return Icons.psychology_outlined;
      case AIInsightType.issues:
        return Icons.check_circle_outline;
    }
  }

  String _getEmptyMessage() {
    switch (type) {
      case AIInsightType.suggestions:
        return 'Henüz öneri yok.\nAI önerileri almak için yenile butonuna tıklayın.';
      case AIInsightType.explanation:
        return 'Henüz açıklama yok.\nAI açıklaması almak için seçenek ve faktör ekleyin.';
      case AIInsightType.issues:
        return 'Sorun tespit edilmedi.\nFaktörleriniz iyi görünüyor!';
    }
  }
}

/// Types of AI insights that can be displayed
enum AIInsightType {
  /// AI-generated suggestions for factors
  suggestions,
  
  /// AI explanation of decision results
  explanation,
  
  /// AI-detected issues with factors
  issues,
}