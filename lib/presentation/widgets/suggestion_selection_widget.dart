import 'package:flutter/material.dart';
import '../../domain/entities/factor.dart';

/// A widget for displaying and selecting AI suggestions to convert into factors.
/// 
/// Allows users to review AI-generated suggestions and add them as factors
/// with customizable weight and impact values.
class SuggestionSelectionWidget extends StatefulWidget {
  /// List of AI-generated suggestions
  final List<String> suggestions;
  
  /// Callback when suggestions are selected and converted to factors
  final ValueChanged<List<Factor>>? onFactorsSelected;
  
  /// Whether the widget is in loading state
  final bool isLoading;
  
  /// Error message if suggestion loading failed
  final String? error;
  
  /// Callback to retry loading suggestions
  final VoidCallback? onRetry;

  const SuggestionSelectionWidget({
    super.key,
    required this.suggestions,
    this.onFactorsSelected,
    this.isLoading = false,
    this.error,
    this.onRetry,
  });

  @override
  State<SuggestionSelectionWidget> createState() => _SuggestionSelectionWidgetState();
}

class _SuggestionSelectionWidgetState extends State<SuggestionSelectionWidget> {
  final Map<String, SuggestionSelection> _selections = {};

  @override
  void initState() {
    super.initState();
    _initializeSelections();
  }

  @override
  void didUpdateWidget(SuggestionSelectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.suggestions != oldWidget.suggestions) {
      _initializeSelections();
    }
  }

  void _initializeSelections() {
    _selections.clear();
    for (final suggestion in widget.suggestions) {
      _selections[suggestion] = SuggestionSelection(
        suggestion: suggestion,
        isSelected: false,
        weight: 3,
        impact: 1, // Default to pro
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (widget.isLoading) {
      return _buildLoadingState(theme);
    }
    
    if (widget.error != null) {
      return _buildErrorState(theme);
    }
    
    if (widget.suggestions.isEmpty) {
      return _buildEmptyState(theme);
    }
    
    return _buildSuggestionsList(theme);
  }

  Widget _buildLoadingState(ThemeData theme) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading AI suggestions...'),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load suggestions',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (widget.onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: widget.onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try Again'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lightbulb_outline,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Öneriler yok',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'AI bu karar için öneri oluşturamadı.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionsList(ThemeData theme) {
    final selectedCount = _selections.values.where((s) => s.isSelected).length;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with selection count
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'AI Önerileri',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              if (selectedCount > 0)
                Chip(
                  label: Text('$selectedCount seçildi'),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
            ],
          ),
        ),
        
        // Suggestions list
        Expanded(
          child: ListView.builder(
            itemCount: widget.suggestions.length,
            itemBuilder: (context, index) {
              final suggestion = widget.suggestions[index];
              final selection = _selections[suggestion]!;
              
              return _buildSuggestionItem(theme, suggestion, selection);
            },
          ),
        ),
        
        // Action buttons
        if (selectedCount > 0) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                TextButton(
                  onPressed: _clearAllSelections,
                  child: const Text('Clear All'),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: _addSelectedFactors,
                  icon: const Icon(Icons.add),
                  label: Text('Add $selectedCount Factor${selectedCount == 1 ? '' : 's'}'),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSuggestionItem(
    ThemeData theme,
    String suggestion,
    SuggestionSelection selection,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          CheckboxListTile(
            value: selection.isSelected,
            onChanged: (value) {
              setState(() {
                _selections[suggestion] = selection.copyWith(
                  isSelected: value ?? false,
                );
              });
            },
            title: Text(
              suggestion,
              style: theme.textTheme.bodyMedium,
            ),
            subtitle: selection.isSelected
                ? Text(
                    'Önem: ${selection.weight}/5, Tür: ${selection.impact == 1 ? 'Artı' : 'Eksi'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : null,
          ),
          
          // Configuration options (shown when selected)
          if (selection.isSelected) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  // Weight selector
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Önem Derecesi:',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${selection.weight}/5)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      ...List.generate(5, (index) {
                        final weight = index + 1;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selections[suggestion] = selection.copyWith(
                                weight: weight,
                              );
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 4),
                            child: Icon(
                              weight <= selection.weight 
                                  ? Icons.star 
                                  : Icons.star_border,
                              size: 24,
                              color: Colors.amber,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Önem derecesi açıklaması
                  Text(
                    '1 yıldız: Az önemli • 5 yıldız: Çok önemli',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Impact selector
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Faktör Türü:',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          return SizedBox(
                            width: double.infinity,
                            child: SegmentedButton<int>(
                              segments: const [
                                ButtonSegment<int>(
                                  value: 1,
                                  label: Text('Artı', overflow: TextOverflow.ellipsis),
                                  icon: Icon(Icons.thumb_up, size: 14),
                                ),
                                ButtonSegment<int>(
                                  value: -1,
                                  label: Text('Eksi', overflow: TextOverflow.ellipsis),
                                  icon: Icon(Icons.thumb_down, size: 14),
                                ),
                              ],
                              selected: {selection.impact},
                              onSelectionChanged: (Set<int> newSelection) {
                                if (newSelection.isNotEmpty) {
                                  setState(() {
                                    _selections[suggestion] = selection.copyWith(
                                      impact: newSelection.first,
                                    );
                                  });
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Faktör türü açıklaması
                  Text(
                    'Artı: Kararı destekleyen faktör (+puan) • Eksi: Kararı engelleyen faktör (-puan)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _clearAllSelections() {
    setState(() {
      for (final key in _selections.keys) {
        _selections[key] = _selections[key]!.copyWith(isSelected: false);
      }
    });
  }

  void _addSelectedFactors() {
    final selectedFactors = _selections.values
        .where((selection) => selection.isSelected)
        .map((selection) => Factor(
              id: DateTime.now().millisecondsSinceEpoch.toString() + 
                  selection.suggestion.hashCode.toString(),
              description: selection.suggestion,
              weight: selection.weight,
              impact: selection.impact,
            ))
        .toList();
    
    widget.onFactorsSelected?.call(selectedFactors);
  }
}

/// Represents a suggestion with its selection state and configuration
class SuggestionSelection {
  final String suggestion;
  final bool isSelected;
  final int weight;
  final int impact;

  const SuggestionSelection({
    required this.suggestion,
    required this.isSelected,
    required this.weight,
    required this.impact,
  });

  SuggestionSelection copyWith({
    String? suggestion,
    bool? isSelected,
    int? weight,
    int? impact,
  }) {
    return SuggestionSelection(
      suggestion: suggestion ?? this.suggestion,
      isSelected: isSelected ?? this.isSelected,
      weight: weight ?? this.weight,
      impact: impact ?? this.impact,
    );
  }
}