import 'package:flutter/material.dart';
import '../../domain/entities/factor.dart';

/// A list item widget for displaying and editing individual factors.
/// 
/// Shows factor description, weight, impact, and score contribution.
/// Provides editing capabilities when in edit mode.
class FactorListItem extends StatefulWidget {
  /// The factor to display and edit
  final Factor factor;
  
  /// Callback when the factor is updated
  final ValueChanged<Factor>? onFactorChanged;
  
  /// Callback when the factor should be deleted
  final VoidCallback? onDelete;
  
  /// Whether the widget is in edit mode
  final bool isEditing;

  const FactorListItem({
    super.key,
    required this.factor,
    this.onFactorChanged,
    this.onDelete,
    this.isEditing = false,
  });

  @override
  State<FactorListItem> createState() => _FactorListItemState();
}

class _FactorListItemState extends State<FactorListItem> {
  late TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    _descriptionController = TextEditingController(text: widget.factor.description);
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final factor = widget.factor;
    final isPro = factor.impact == 1;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(
          color: theme.colorScheme.outline.withOpacity(0.3),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Factor header with impact indicator and delete button
            Row(
              children: [
                // Pro/Con indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: isPro ? Colors.green : Colors.red,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    isPro ? 'PRO' : 'CON',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // Weight indicator
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < factor.weight ? Icons.star : Icons.star_border,
                      size: 16,
                      color: Colors.amber,
                    );
                  }),
                ),
                
                const SizedBox(width: 8),
                
                // Score contribution
                Text(
                  '(${factor.scoreContribution > 0 ? '+' : ''}${factor.scoreContribution})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: factor.scoreContribution > 0 ? Colors.green : Colors.red,
                  ),
                ),
                
                const Spacer(),
                
                // Delete button (edit mode only)
                if (widget.isEditing && widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: widget.onDelete,
                    tooltip: 'Remove factor',
                    constraints: const BoxConstraints(
                      minWidth: 24,
                      minHeight: 24,
                    ),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
            
            const SizedBox(height: 8),
            
            // Factor description
            if (widget.isEditing)
              TextField(
                controller: _descriptionController,
                decoration: const InputDecoration(
                  hintText: 'Enter factor description...',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                maxLines: null,
                onChanged: (value) {
                  if (widget.onFactorChanged != null) {
                    widget.onFactorChanged!(
                      factor.copyWith(description: value),
                    );
                  }
                },
              )
            else
              Text(
                factor.description.isEmpty 
                    ? 'No description provided'
                    : factor.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontStyle: factor.description.isEmpty 
                      ? FontStyle.italic 
                      : FontStyle.normal,
                  color: factor.description.isEmpty 
                      ? theme.colorScheme.onSurfaceVariant 
                      : null,
                ),
              ),
            
            // Edit controls (edit mode only)
            if (widget.isEditing) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  // Weight selector
                  Text(
                    'Weight:',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 8),
                  ...List.generate(5, (index) {
                    final weight = index + 1;
                    return GestureDetector(
                      onTap: () {
                        if (widget.onFactorChanged != null) {
                          widget.onFactorChanged!(
                            factor.copyWith(weight: weight),
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 4),
                        child: Icon(
                          weight <= factor.weight ? Icons.star : Icons.star_border,
                          size: 20,
                          color: Colors.amber,
                        ),
                      ),
                    );
                  }),
                  
                  const SizedBox(width: 16),
                  
                  // Impact toggle
                  Text(
                    'Type:',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(width: 8),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment<int>(
                        value: 1,
                        label: Text('Pro'),
                        icon: Icon(Icons.thumb_up, size: 16),
                      ),
                      ButtonSegment<int>(
                        value: -1,
                        label: Text('Con'),
                        icon: Icon(Icons.thumb_down, size: 16),
                      ),
                    ],
                    selected: {factor.impact},
                    onSelectionChanged: (Set<int> selection) {
                      if (widget.onFactorChanged != null && selection.isNotEmpty) {
                        widget.onFactorChanged!(
                          factor.copyWith(impact: selection.first),
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}