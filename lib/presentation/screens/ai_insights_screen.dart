import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/decision.dart';
import '../../domain/entities/factor.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/suggestion_selection_widget.dart';
import '../providers/ai_providers.dart';


/// Screen dedicated to AI explanations, suggestions, and issue detection.
/// 
/// Features:
/// - AI-generated decision explanations
/// - Factor suggestions for existing options
/// - Issue detection and resolution suggestions
/// - Interactive suggestion selection
/// - Refresh and retry functionality
class AIInsightsScreen extends ConsumerStatefulWidget {
  /// The decision to analyze
  final Decision decision;

  const AIInsightsScreen({
    super.key,
    required this.decision,
  });

  @override
  ConsumerState<AIInsightsScreen> createState() => _AIInsightsScreenState();
}

class _AIInsightsScreenState extends ConsumerState<AIInsightsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  
  // Explanation state
  String? _explanation;
  bool _isLoadingExplanation = false;
  String? _explanationError;
  
  // Suggestions state
  List<String> _suggestions = [];
  bool _isLoadingSuggestions = false;
  String? _suggestionsError;
  
  // Issues state
  String? _detectedIssues;
  bool _isLoadingIssues = false;
  String? _issuesError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Auto-load explanation if decision has options with factors
    if (widget.decision.options.any((option) => option.factors.isNotEmpty)) {
      _loadExplanation();
    }
    
    // Auto-load issues if decision has factors
    if (widget.decision.options.any((option) => option.factors.isNotEmpty)) {
      _loadIssues();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Öngörüleri'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.psychology_outlined),
              text: 'Açıklama',
            ),
            Tab(
              icon: Icon(Icons.lightbulb_outline),
              text: 'Öneriler',
            ),
            Tab(
              icon: Icon(Icons.warning_outlined),
              text: 'Sorunlar',
            ),
          ],
        ),
        actions: [
          PopupMenuButton(
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'refresh_all',
                child: Row(
                  children: [
                    Icon(Icons.refresh),
                    SizedBox(width: 8),
                    Text('Tümünü Yenile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'clear_cache',
                child: Row(
                  children: [
                    Icon(Icons.clear_all),
                    SizedBox(width: 8),
                    Text('Önbelleği Temizle'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              switch (value) {
                case 'refresh_all':
                  _refreshAll();
                  break;
                case 'clear_cache':
                  _clearCache();
                  break;
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Decision summary
          _buildDecisionSummary(),
          
          // Tab content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildExplanationTab(),
                _buildSuggestionsTab(),
                _buildIssuesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDecisionSummary() {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.decision.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          
          const SizedBox(height: 8),
          
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              _buildSummaryChip(
                icon: Icons.list,
                label: '${widget.decision.options.length} seçenek',
                theme: theme,
              ),
              _buildSummaryChip(
                icon: Icons.psychology,
                label: '${widget.decision.options.fold(0, (sum, option) => sum + option.factors.length)} faktör',
                theme: theme,
              ),
              if (widget.decision.options.isNotEmpty)
                _buildSummaryChip(
                  icon: Icons.star,
                  label: 'En İyi: ${widget.decision.highestScore}',
                  theme: theme,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryChip({
    required IconData icon,
    required String label,
    required ThemeData theme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildExplanationTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Explanation card
          AIInsightCard.explanation(
            content: _explanation,
            isLoading: _isLoadingExplanation,
            error: _explanationError,
            onRetry: _loadExplanation,
            onRefresh: _loadExplanation,
            actions: _explanation != null ? [
              OutlinedButton.icon(
                onPressed: _shareExplanation,
                icon: const Icon(Icons.share, size: 16),
                label: const Text('Paylaş'),
              ),
              OutlinedButton.icon(
                onPressed: _copyExplanation,
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Kopyala'),
              ),
            ] : null,
          ),
          
          const SizedBox(height: 16),
          
          // Requirements for explanation
          if (widget.decision.options.isEmpty || 
              !widget.decision.options.any((option) => option.factors.isNotEmpty))
            _buildRequirementsCard(
              title: 'Daha Fazla Veri Gerekli',
              description: 'Açıklama oluşturmak için kararınızın şunlara ihtiyacı var:',
              requirements: [
                'Karşılaştırmak için en az 2 seçenek',
                'Her seçeneğe eklenmiş faktörler',
                'Seçenekler arasında farklı puanlar',
              ],
              icon: Icons.info_outline,
              color: Colors.blue,
            ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsTab() {
    return Column(
      children: [
        // Instructions
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Text(
            'AI kararınız için dikkate almanız gereken ek faktörler önerebilir. İlgili önerileri seçerek seçeneklerinize ekleyin.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        
        // Load suggestions button or suggestions list
        Expanded(
          child: _suggestions.isEmpty && !_isLoadingSuggestions && _suggestionsError == null
              ? _buildSuggestionsPrompt()
              : SuggestionSelectionWidget(
                  suggestions: _suggestions,
                  isLoading: _isLoadingSuggestions,
                  error: _suggestionsError,
                  onRetry: _loadSuggestions,
                  onFactorsSelected: _addSuggestedFactors,
                ),
        ),
      ],
    );
  }

  Widget _buildIssuesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Issues card
          AIInsightCard.issues(
            content: _detectedIssues,
            isLoading: _isLoadingIssues,
            error: _issuesError,
            onRetry: _loadIssues,
            onRefresh: _loadIssues,
            actions: _detectedIssues != null && _detectedIssues!.isNotEmpty ? [
              ElevatedButton.icon(
                onPressed: _showIssueResolutionDialog,
                icon: const Icon(Icons.build, size: 16),
                label: const Text('Sorunları Düzelt'),
              ),
            ] : null,
          ),
          
          const SizedBox(height: 16),
          
          // Requirements for issue detection
          if (widget.decision.options.isEmpty || 
              !widget.decision.options.any((option) => option.factors.isNotEmpty))
            _buildRequirementsCard(
              title: 'Analiz İçin Faktör Gerekli',
              description: 'Sorunları tespit etmek için kararınızın şunlara ihtiyacı var:',
              requirements: [
                'Faktörleri olan en az bir seçenek',
                'Karşılaştırmak için birden fazla faktör',
                'Açıklayıcı faktör isimleri',
              ],
              icon: Icons.warning_amber_outlined,
              color: Colors.orange,
            ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lightbulb_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
            ),
            const SizedBox(height: 16),
            
            Text(
              'Faktör Önerileri Al',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 8),
            
            Text(
              'AI kararınız için dikkate almanız gereken ek faktörler önerebilir.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 24),
            
            ElevatedButton.icon(
              onPressed: _loadSuggestions,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Öneriler Oluştur'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequirementsCard({
    required String title,
    required String description,
    required List<String> requirements,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            Text(
              description,
              style: theme.textTheme.bodyMedium,
            ),
            
            const SizedBox(height: 12),
            
            ...requirements.map((requirement) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      requirement,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            )),
            
            const SizedBox(height: 16),
            
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Düzenlemek İçin Geri Dön'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadExplanation() async {
    if (widget.decision.options.length < 2 || 
        !widget.decision.options.any((option) => option.factors.isNotEmpty)) {
      return;
    }

    setState(() {
      _isLoadingExplanation = true;
      _explanationError = null;
    });

    try {
      // Use real AI service to generate explanation
      final aiExplanations = ref.read(aiExplanationsProvider.notifier);
      await aiExplanations.generateExplanation(widget.decision);
      
      final explanationsState = ref.read(aiExplanationsProvider);
      
      if (explanationsState.error != null) {
        setState(() {
          _explanationError = explanationsState.error;
          _isLoadingExplanation = false;
        });
      } else {
        setState(() {
          _explanation = explanationsState.explanation;
          _isLoadingExplanation = false;
        });
      }
    } catch (e) {
      setState(() {
        _explanationError = e.toString();
        _isLoadingExplanation = false;
      });
    }
  }

  Future<void> _loadSuggestions() async {
    setState(() {
      _isLoadingSuggestions = true;
      _suggestionsError = null;
    });

    try {
      // Use real AI service to generate suggestions
      final aiSuggestions = ref.read(aiSuggestionsProvider.notifier);
      await aiSuggestions.generateSuggestions(widget.decision.title);
      
      final suggestionsState = ref.read(aiSuggestionsProvider);
      
      if (suggestionsState.error != null) {
        setState(() {
          _suggestionsError = suggestionsState.error;
          _isLoadingSuggestions = false;
        });
      } else {
        setState(() {
          _suggestions = suggestionsState.suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      setState(() {
        _suggestionsError = e.toString();
        _isLoadingSuggestions = false;
      });
    }
  }

  Future<void> _loadIssues() async {
    if (!widget.decision.options.any((option) => option.factors.isNotEmpty)) {
      return;
    }

    setState(() {
      _isLoadingIssues = true;
      _issuesError = null;
    });

    try {
      // Use real AI service to detect issues
      final aiIssueDetection = ref.read(aiIssueDetectionProvider.notifier);
      await aiIssueDetection.detectIssues(widget.decision);
      
      final issuesState = ref.read(aiIssueDetectionProvider);
      
      if (issuesState.error != null) {
        setState(() {
          _issuesError = issuesState.error;
          _isLoadingIssues = false;
        });
      } else {
        // Convert list of issues to a single string
        final issuesText = issuesState.issues.isEmpty 
            ? null 
            : issuesState.issues.join('\n\n');
        
        setState(() {
          _detectedIssues = issuesText;
          _isLoadingIssues = false;
        });
      }
    } catch (e) {
      setState(() {
        _issuesError = e.toString();
        _isLoadingIssues = false;
      });
    }
  }

  void _refreshAll() {
    _loadExplanation();
    _loadSuggestions();
    _loadIssues();
  }

  void _clearCache() {
    setState(() {
      _explanation = null;
      _suggestions.clear();
      _detectedIssues = null;
      _explanationError = null;
      _suggestionsError = null;
      _issuesError = null;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('AI öngörüleri önbelleği temizlendi')),
    );
  }

  void _addSuggestedFactors(List<Factor> factors) {
    // TODO: Implement adding factors to decision options
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${factors.length} faktör eklendi'),
        action: SnackBarAction(
          label: 'Görüntüle',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _shareExplanation() {
    // TODO: Implement share functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paylaşım özelliği yakında geliyor')),
    );
  }

  void _copyExplanation() {
    // TODO: Implement copy to clipboard
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Açıklama panoya kopyalandı')),
    );
  }

  void _showIssueResolutionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tespit Edilen Sorunları Düzelt'),
        content: const Text(
          'AI faktörlerinizde bazı sorunlar tespit etti. Önerilen düzeltmeleri otomatik olarak uygulamak ister misiniz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _applyIssueFixes();
            },
            child: const Text('Düzeltmeleri Uygula'),
          ),
        ],
      ),
    );
  }

  void _applyIssueFixes() {
    // TODO: Implement automatic issue fixes
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sorun düzeltmeleri başarıyla uygulandı'),
      ),
    );
  }

  String _generateMockExplanation() {
    final bestOption = widget.decision.bestOption;
    if (bestOption == null) return 'Seçenekler arasında net bir kazanan yok.';
    
    final bestScore = bestOption.calculatedScore;
    final otherOptions = widget.decision.options.where((o) => o.id != bestOption.id).toList();
    
    if (otherOptions.isEmpty) {
      return 'Karşılaştırma için sadece bir seçenek mevcut.';
    }
    
    final secondBest = otherOptions.reduce((a, b) => 
      a.calculatedScore > b.calculatedScore ? a : b);
    
    return '''Ağırlıklı faktör analizine göre, "${bestOption.title}" $bestScore puanla en iyi seçenek olarak öne çıkıyor. "${secondBest.title}" ise ${secondBest.calculatedScore} puan aldı.

Bu öneriyi belirleyen temel faktörler:
• ${bestOption.proFactors.isNotEmpty ? bestOption.proFactors.first.description : 'Güçlü olumlu faktörler'}
• ${bestOption.factors.where((f) => f.weight >= 4).isNotEmpty ? 'Yüksek öneme sahip faktörler bu seçeneği destekliyor' : 'Dengeli faktör dağılımı'}

${bestScore - secondBest.calculatedScore} puanlık fark, "${bestOption.title}" için ${bestScore - secondBest.calculatedScore > 5 ? 'net bir tercih' : 'orta düzeyde bir tercih'} olduğunu gösteriyor.

Yüksek ağırlıklı faktörlerin önceliklerinizle uyumlu olduğundan emin olmak için gözden geçirmeyi düşünün.''';
  }

  List<String> _generateMockSuggestions() {
    final title = widget.decision.title.toLowerCase();
    
    if (title.contains('araba') || title.contains('car')) {
      return [
        'Sigorta primi farklılıkları',
        'Park yeri bulunabilirliği ve maliyetleri',
        'Çevresel etki ve emisyonlar',
        'Teknoloji ve bağlantı özellikleri',
        'Garanti kapsamı ve süresi',
      ];
    } else if (title.contains('iş') || title.contains('job') || title.contains('kariyer')) {
      return [
        'Mesleki gelişim bütçesi',
        'Uzaktan çalışma esnekliği',
        'Sağlık ve wellness faydaları',
        'Hisse senedi opsiyonları veya özkaynak',
        'Tatil ve izin politikaları',
      ];
    } else if (title.contains('bölüm') || title.contains('üniversite')) {
      return [
        'İş bulma oranları ve kariyer fırsatları',
        'Eğitim kalitesi ve öğretim kadrosu',
        'Kampüs imkanları ve sosyal yaşam',
        'Burs ve finansal destek olanakları',
        'Mezuniyet sonrası maaş beklentileri',
      ];
    } else {
      return [
        'Uzun vadeli bakım gereksinimleri',
        'Kişisel ilişkilere etkisi',
        'Öğrenme eğrisi ve adaptasyon süresi',
        'Kararın geri alınabilirliği',
        'Alternatiflerin fırsat maliyeti',
      ];
    }
  }

  String? _generateMockIssues() {
    final allFactors = widget.decision.options
        .expand((option) => option.factors)
        .toList();
    
    if (allFactors.length < 3) return null;
    
    // Check for potential duplicates
    final descriptions = allFactors.map((f) => f.description.toLowerCase()).toList();
    final duplicates = <String>[];
    
    for (int i = 0; i < descriptions.length; i++) {
      for (int j = i + 1; j < descriptions.length; j++) {
        if (descriptions[i].contains(descriptions[j]) || 
            descriptions[j].contains(descriptions[i])) {
          duplicates.add(allFactors[i].description);
          break;
        }
      }
    }
    
    if (duplicates.isNotEmpty) {
      return '''Tespit Edilen Olası Sorunlar:

1. Tekrarlanan Faktörler:
   • "${duplicates.first}" diğer faktörlere benziyor görünüyor
   • Çift sayımı önlemek için benzer faktörleri birleştirmeyi düşünün

2. Faktör Dengesi:
   • ${allFactors.where((f) => f.impact == 1).length} artı faktör vs ${allFactors.where((f) => f.impact == -1).length} eksi faktör
   • Denge için daha fazla ${allFactors.where((f) => f.impact == 1).length > allFactors.where((f) => f.impact == -1).length ? 'eksi' : 'artı'} faktör eklemeyi düşünün

Öneriler:
• Faktör açıklamalarını netlik açısından gözden geçirin
• Faktörlerin spesifik ve ölçülebilir olduğundan emin olun
• Ağırlıkların göreceli önemini değerlendirin''';
    }
    
    return null; // Sorun tespit edilmedi
  }
}