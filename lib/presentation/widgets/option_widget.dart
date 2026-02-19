import 'package:flutter/material.dart';
import '../../domain/entities/option.dart';
import '../../domain/entities/factor.dart';
import 'factor_list_item.dart';

/// A widget that displays and allows editing of an option within a decision.
/// 
/// Shows the option title, calculated score, and list of factors.
/// Provides functionality to add, edit, and remove factors.
class OptionWidget extends StatefulWidget {
  /// The option to display and edit
  final Option option;
  
  /// Callback when the option is updated
  final ValueChanged<Option>? onOptionChanged;
  
  /// Callback when the option should be deleted
  final VoidCallback? onDelete;
  
  /// Whether the widget is in edit mode
  final bool isEditing;

  const OptionWidget({
    super.key,
    required this.option,
    this.onOptionChanged,
    this.onDelete,
    this.isEditing = false,
  });

  @override
  State<OptionWidget> createState() => _OptionWidgetState();
}

class _OptionWidgetState extends State<OptionWidget> {
  late TextEditingController _titleController;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.option.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final option = widget.option;
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          // Option header
          ListTile(
            title: widget.isEditing
                ? TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      hintText: 'Option title',
                      border: InputBorder.none,
                    ),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    onChanged: (value) {
                      if (widget.onOptionChanged != null) {
                        widget.onOptionChanged!(
                          option.copyWith(title: value),
                        );
                      }
                    },
                  )
                : Text(
                    option.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    // Score display
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getScoreColor(option.calculatedScore, theme),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Score: ${option.calculatedScore}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Factor count
                    Text(
                      '${option.factors.length} factors',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (option.proFactorCount > 0 || option.conFactorCount > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        '(${option.proFactorCount} pros, ${option.conFactorCount} cons)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.isEditing && widget.onDelete != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: widget.onDelete,
                    tooltip: 'Delete option',
                  ),
                IconButton(
                  icon: Icon(
                    _isExpanded ? Icons.expand_less : Icons.expand_more,
                  ),
                  onPressed: () {
                    setState(() {
                      _isExpanded = !_isExpanded;
                    });
                  },
                  tooltip: _isExpanded ? 'Collapse' : 'Expand',
                ),
              ],
            ),
          ),
          
          // Expandable factors section
          if (_isExpanded) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Factors header
                  Row(
                    children: [
                      Text(
                        'Factors',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      if (widget.isEditing)
                        TextButton.icon(
                          onPressed: _addFactor,
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Factor'),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Factors list
                  if (option.factors.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No factors added yet',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    )
                  else
                    ...option.factors.map((factor) => FactorListItem(
                      factor: factor,
                      isEditing: widget.isEditing,
                      onFactorChanged: (updatedFactor) {
                        _updateFactor(factor.id, updatedFactor);
                      },
                      onDelete: widget.isEditing
                          ? () => _removeFactor(factor.id)
                          : null,
                    )),
                ],
              ),
            ),
          ],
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

  /// Adds a new factor to the option
  void _addFactor() {
    final newFactor = Factor(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      description: '',
      weight: 3,
      impact: 1,
    );
    
    final updatedOption = widget.option.addFactor(newFactor);
    widget.onOptionChanged?.call(updatedOption);
  }

  /// Updates a factor in the option
  void _updateFactor(String factorId, Factor updatedFactor) {
    final updatedOption = widget.option.updateFactor(factorId, updatedFactor);
    widget.onOptionChanged?.call(updatedOption);
  }

  /// Removes a factor from the option
  void _removeFactor(String factorId) {
    final updatedOption = widget.option.removeFactor(factorId);
    widget.onOptionChanged?.call(updatedOption);
  }
}