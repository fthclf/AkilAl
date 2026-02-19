import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/decision.dart';
import '../../domain/entities/option.dart';
import '../widgets/option_widget.dart';
import '../widgets/score_chart.dart';

import '../widgets/responsive_chart_container.dart';

/// Screen for viewing and editing decision details.
/// 
/// Features:
/// - Decision title editing
/// - Option management (add, edit, delete)
/// - Real-time score calculation and display
/// - Chart visualization of scores
/// - AI insights integration
/// - Factor management within options
class DecisionDetailScreen extends ConsumerStatefulWidget {
  /// The decision to display and edit
  final Decision decision;

  const DecisionDetailScreen({
    super.key,
    required this.decision,
  });

  @override
  ConsumerState<DecisionDetailScreen> createState() => _DecisionDetailScreenState();
}

class _DecisionDetailScreenState extends ConsumerState<DecisionDetailScreen> {
  late Decision _currentDecision;
  late TextEditingController _titleController;
  bool _isEditing = false;
  bool _hasUnsavedChanges = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _currentDecision = widget.decision;
    _titleController = TextEditingController(text: _currentDecision.title);
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _hasUnsavedChanges) {
          _showUnsavedChangesDialog();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: _isEditing
              ? TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    hintText: 'Karar başlığı',
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                  onChanged: (value) {
                    _updateDecisionTitle(value);
                  },
                )
              : Text(_currentDecision.title),
          actions: [
            if (_isEditing) ...[
              if (_hasUnsavedChanges)
                IconButton(
                  icon: _isSaving 
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  onPressed: _isSaving ? null : _saveChanges,
                  tooltip: 'Değişiklikleri kaydet',
                ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: _cancelEditing,
                tooltip: 'Düzenlemeyi iptal et',
              ),
            ] else ...[
              IconButton(
                icon: const Icon(Icons.psychology),
                onPressed: () => _navigateToAIInsights(),
                tooltip: 'AI Öngörüleri',
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () => _startEditing(),
                tooltip: 'Kararı düzenle',
              ),
              PopupMenuButton(
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'duplicate',
                    child: Row(
                      children: [
                        Icon(Icons.copy),
                        SizedBox(width: 8),
                        Text('Kopyala'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'export',
                    child: Row(
                      children: [
                        Icon(Icons.share),
                        SizedBox(width: 8),
                        Text('Dışa Aktar'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Sil', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
                onSelected: (value) {
                  switch (value) {
                    case 'duplicate':
                      _duplicateDecision();
                      break;
                    case 'export':
                      _exportDecision();
                      break;
                    case 'delete':
                      _confirmDeleteDecision();
                      break;
                  }
                },
              ),
            ],
          ],
        ),
        body: _buildBody(),
        floatingActionButton: _isEditing
            ? FloatingActionButton(
                onPressed: _addOption,
                tooltip: 'Seçenek Ekle',
                child: const Icon(Icons.add),
              )
            : null,
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Decision summary card
          _buildSummaryCard(),
          
          const SizedBox(height: 16),
          
          // Score visualization
          if (_currentDecision.options.isNotEmpty) ...[
            _buildScoreVisualization(),
            const SizedBox(height: 16),
          ],
          
          // Options section
          _buildOptionsSection(),
          
          // Add some bottom padding for FAB
          if (_isEditing) const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Karar Özeti',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Summary stats
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryItem(
                        icon: Icons.list,
                        label: 'Seçenekler',
                        value: '${_currentDecision.options.length}',
                        theme: theme,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildSummaryItem(
                        icon: Icons.psychology,
                        label: 'Toplam Faktör',
                        value: '${_currentDecision.options.fold(0, (sum, option) => sum + option.factors.length)}',
                        theme: theme,
                      ),
                    ),
                  ],
                ),
                if (_currentDecision.options.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryItem(
                          icon: Icons.star,
                          label: 'En İyi Puan',
                          value: '${_currentDecision.highestScore}',
                          theme: theme,
                        ),
                      ),
                      if (_currentDecision.hasTie) ...[
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildSummaryItem(
                            icon: Icons.balance,
                            label: 'Beraberlik',
                            value: '${_currentDecision.topOptions.length} seçenek',
                            theme: theme,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Timestamps
            Text(
              'Oluşturulma: ${_formatDateTime(_currentDecision.createdAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_currentDecision.updatedAt != _currentDecision.createdAt)
              Text(
                'Güncellenme: ${_formatDateTime(_currentDecision.updatedAt)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String label,
    required String value,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildScoreVisualization() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bar_chart,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Puan Karşılaştırması',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (_currentDecision.bestOption != null)
                  Flexible(
                    child: Chip(
                      label: Text(
                        'En İyi: ${_currentDecision.bestOption!.title}',
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                      backgroundColor: Colors.green.withOpacity(0.1),
                      side: const BorderSide(color: Colors.green),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Puan hesaplama açıklaması
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calculate,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Puan Hesaplama',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Her seçeneğin puanı: (Önem × Tür) toplamı\n'
                      '• Artı faktörler: +puan • Eksi faktörler: -puan\n'
                      '• Yüksek puan = Daha iyi seçenek',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 12),
            
            ResponsiveChartContainer(
              child: ScoreChart(
                decision: _currentDecision,
                height: 250,
                animate: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsSection() {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.list,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Seçenekler',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const Spacer(),
            if (_isEditing)
              TextButton.icon(
                onPressed: _addOption,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Seçenek Ekle'),
              ),
          ],
        ),
        
        const SizedBox(height: 8),
        
        if (_currentDecision.options.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.list_alt,
                      size: 48,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Henüz seçenek eklenmedi',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Seçeneklerinizi karşılaştırmaya başlamak için seçenek ekleyin',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_isEditing) ...[
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: _addOption,
                        icon: const Icon(Icons.add),
                        label: const Text('İlk Seçeneği Ekle'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          )
        else
          ...List.generate(_currentDecision.options.length, (index) {
            final option = _currentDecision.options[index];
            return OptionWidget(
              key: ValueKey(option.id),
              option: option,
              isEditing: _isEditing,
              onOptionChanged: (updatedOption) {
                _updateOption(option.id, updatedOption);
              },
              onDelete: () => _confirmDeleteOption(option),
            );
          }),
      ],
    );
  }

  void _startEditing() {
    setState(() {
      _isEditing = true;
    });
  }

  void _cancelEditing() {
    if (_hasUnsavedChanges) {
      _showUnsavedChangesDialog();
    } else {
      setState(() {
        _isEditing = false;
        _currentDecision = widget.decision;
        _titleController.text = _currentDecision.title;
      });
    }
  }

  void _updateDecisionTitle(String newTitle) {
    setState(() {
      _currentDecision = _currentDecision.updateTitle(newTitle);
      _hasUnsavedChanges = true;
    });
  }

  void _addOption() {
    final newOption = Option(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: 'Seçenek ${_currentDecision.options.length + 1}',
      factors: [],
    );
    
    setState(() {
      _currentDecision = _currentDecision.addOption(newOption);
      _hasUnsavedChanges = true;
    });
  }

  void _updateOption(String optionId, Option updatedOption) {
    setState(() {
      _currentDecision = _currentDecision.updateOption(optionId, updatedOption);
      _hasUnsavedChanges = true;
    });
  }

  void _confirmDeleteOption(Option option) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seçeneği Sil'),
        content: Text(
          '"${option.title}" seçeneğini silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteOption(option.id);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  void _deleteOption(String optionId) {
    setState(() {
      _currentDecision = _currentDecision.removeOption(optionId);
      _hasUnsavedChanges = true;
    });
  }

  Future<void> _saveChanges() async {
    setState(() {
      _isSaving = true;
    });

    try {
      // TODO: Implement save functionality with proper use case
      await Future.delayed(const Duration(milliseconds: 1000)); // Simulate save
      
      setState(() {
        _hasUnsavedChanges = false;
        _isEditing = false;
        _isSaving = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Değişiklikler başarıyla kaydedildi')),
        );
      }
    } catch (e) {
      setState(() {
        _isSaving = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Değişiklikler kaydedilemedi: $e')),
        );
      }
    }
  }

  void _showUnsavedChangesDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kaydedilmemiş Değişiklikler'),
        content: const Text(
          'Kaydedilmemiş değişiklikleriniz var. Ayrılmadan önce kaydetmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                _isEditing = false;
                _hasUnsavedChanges = false;
                _currentDecision = widget.decision;
                _titleController.text = _currentDecision.title;
              });
              context.go('/decisions');
            },
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _saveChanges().then((_) {
                if (mounted && !_hasUnsavedChanges) {
                  context.go('/decisions');
                }
              });
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _navigateToAIInsights() {
    context.go('/decisions/${_currentDecision.id}/insights', extra: _currentDecision);
  }

  void _duplicateDecision() {
    // TODO: Implement duplicate functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kopyalama özelliği yakında geliyor')),
    );
  }

  void _exportDecision() {
    // TODO: Implement export functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Dışa aktarma özelliği yakında geliyor')),
    );
  }

  void _confirmDeleteDecision() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kararı Sil'),
        content: Text(
          '"${_currentDecision.title}" kararını silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteDecision();
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  void _deleteDecision() {
    // TODO: Implement delete functionality with proper use case
    context.go('/decisions');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${_currentDecision.title}" silindi')),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);
    
    if (difference.inDays == 0) {
      return 'Bugün ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays == 1) {
      return 'Dün ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün önce';
    } else {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    }
  }
}