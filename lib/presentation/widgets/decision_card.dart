import 'package:flutter/material.dart';
import '../../domain/entities/decision.dart';
import '../../core/utils/accessibility_utils.dart';

/// A card widget that displays a decision summary for use in decision lists.
/// 
/// Shows the decision title, creation date, number of options, and best option score.
/// Provides tap functionality for navigation to decision details.
class DecisionCard extends StatelessWidget {
  /// The decision to display
  final Decision decision;
  
  /// Callback when the card is tapped
  final VoidCallback? onTap;
  
  /// Callback when the delete button is pressed
  final VoidCallback? onDelete;

  const DecisionCard({
    super.key,
    required this.decision,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bestOption = decision.bestOption;
    final hasOptions = decision.options.isNotEmpty;
    
    return AccessibilityUtils.createAccessibleCard(
      semanticLabel: 'Decision: ${decision.title}. ${hasOptions ? 'Best option: ${bestOption?.title ?? 'None'} with score ${decision.highestScore}' : 'No options added yet'}. Created ${_formatDate(decision.createdAt)}',
      semanticHint: 'Double tap to view and edit this decision',
      onTap: onTap,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with title and delete button
              Row(
                children: [
                  Expanded(
                    child: Text(
                      decision.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (onDelete != null)
                    AccessibilityUtils.createAccessibleIconButton(
                      icon: Icons.delete_outline,
                      onPressed: onDelete,
                      semanticLabel: 'Delete decision ${decision.title}',
                      tooltip: 'Delete decision',
                    ),
                ],
              ),
              
              const SizedBox(height: 8),
              
              // Decision summary
              Text(
                decision.summary,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              
              const SizedBox(height: 12),
              
              // Best option and score (if available)
              if (hasOptions) ...[
                Row(
                  children: [
                    Icon(
                      Icons.star_outline,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Best: ${bestOption?.title ?? 'None'}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getScoreColor(decision.highestScore, theme),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Score: ${decision.highestScore}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Tie indicator
                if (decision.hasTie)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        Icon(
                          Icons.balance,
                          size: 14,
                          color: theme.colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tie between ${decision.topOptions.length} options',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.secondary,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
              ] else
                Text(
                  'No options added yet',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              
              const SizedBox(height: 8),
              
              // Creation date
              Text(
                'Created ${_formatDate(decision.createdAt)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
    );
  }

  /// Returns appropriate color for the score based on its value
  Color _getScoreColor(int score, ThemeData theme) {
    if (score > 0) {
      return Colors.green;
    } else if (score < 0) {
      return Colors.red;
    } else {
      return theme.colorScheme.outline;
    }
  }

  /// Formats a DateTime for display
  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays == 0) {
      return 'today';
    } else if (difference.inDays == 1) {
      return 'yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}