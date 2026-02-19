import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/decision.dart';
import '../../domain/entities/option.dart';
import '../../domain/entities/factor.dart';
import '../widgets/suggestion_selection_widget.dart';

import '../providers/auth_providers.dart';
import '../providers/ai_providers.dart';

/// Screen for creating new decisions with AI suggestion integration.
/// 
/// Features:
/// - Decision title input with validation
/// - AI suggestion integration for initial factors
/// - Step-by-step creation flow
/// - Option to skip AI suggestions
/// - Navigation to decision detail screen upon creation
class CreateDecisionScreen extends ConsumerStatefulWidget {
  const CreateDecisionScreen({super.key});

  @override
  ConsumerState<CreateDecisionScreen> createState() => _CreateDecisionScreenState();
}

class _CreateDecisionScreenState extends ConsumerState<CreateDecisionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _pageController = PageController();
  final _optionControllers = <TextEditingController>[];
  
  int _currentStep = 0;
  bool _isCreating = false;
  bool _isLoadingSuggestions = false;
  Map<String, List<String>> _aiSuggestionsPerOption = {}; // Seçenek başına AI önerileri
  Map<String, String?> _suggestionsErrorPerOption = {}; // Seçenek başına hatalar
  Map<String, List<Factor>> _selectedFactorsPerOption = {}; // Seçenek başına faktörler
  int _currentOptionIndex = 0; // Şu anda düzenlenen seçenek

  static const int _stepTitle = 0;
  static const int _stepOptions = 1;
  static const int _stepSuggestions = 2;
  static const int _stepReview = 3;

  @override
  void initState() {
    super.initState();
    // Başlangıçta 2 seçenek ekle (evet/hayır kararları için)
    _addOptionController('Evet');
    _addOptionController('Hayır');
    
    // Title değiştiğinde AI önerilerini temizle
    _titleController.addListener(_onTitleChanged);
  }

  void _addOptionController([String? initialText]) {
    final controller = TextEditingController(text: initialText);
    _optionControllers.add(controller);
  }

  void _removeOptionController(int index) {
    if (_optionControllers.length > 2) {
      _optionControllers[index].dispose();
      _optionControllers.removeAt(index);
    }
  }

  void _onTitleChanged() {
    // Başlık değiştiğinde AI önerilerini ve hatalarını temizle
    if (mounted) {
      setState(() {
        _aiSuggestionsPerOption.clear();
        _suggestionsErrorPerOption.clear();
        _selectedFactorsPerOption.clear();
      });
      
      // Provider'daki önerileri de temizle
      ref.read(aiSuggestionsProvider.notifier).clearSuggestions();
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_onTitleChanged);
    _titleController.dispose();
    for (var controller in _optionControllers) {
      controller.dispose();
    }
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Karar Oluştur'),
        actions: [
          if (_currentStep > 0)
            TextButton(
              onPressed: _skipToReview,
              child: const Text('Atla'),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // Progress indicator
              _buildProgressIndicator(),
              
              // Step content
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildTitleStep(),
                    _buildOptionsStep(),
                    _buildSuggestionsStep(),
                    _buildReviewStep(),
                  ],
                ),
              ),
              
              // Navigation buttons
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          _buildStepIndicator(
            step: 0,
            label: 'Başlık',
            isActive: _currentStep == 0,
            isCompleted: _currentStep > 0,
            theme: theme,
          ),
          Expanded(child: _buildStepConnector(_currentStep > 0, theme)),
          _buildStepIndicator(
            step: 1,
            label: 'Seçenekler',
            isActive: _currentStep == 1,
            isCompleted: _currentStep > 1,
            theme: theme,
          ),
          Expanded(child: _buildStepConnector(_currentStep > 1, theme)),
          _buildStepIndicator(
            step: 2,
            label: 'Faktörler',
            isActive: _currentStep == 2,
            isCompleted: _currentStep > 2,
            theme: theme,
          ),
          Expanded(child: _buildStepConnector(_currentStep > 2, theme)),
          _buildStepIndicator(
            step: 3,
            label: 'İnceleme',
            isActive: _currentStep == 3,
            isCompleted: false,
            theme: theme,
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator({
    required int step,
    required String label,
    required bool isActive,
    required bool isCompleted,
    required ThemeData theme,
  }) {
    Color backgroundColor;
    Color textColor;
    Widget icon;

    if (isCompleted) {
      backgroundColor = theme.colorScheme.primary;
      textColor = theme.colorScheme.onPrimary;
      icon = const Icon(Icons.check, size: 16, color: Colors.white);
    } else if (isActive) {
      backgroundColor = theme.colorScheme.primary;
      textColor = theme.colorScheme.onPrimary;
      icon = Text(
        '${step + 1}',
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
    } else {
      backgroundColor = theme.colorScheme.outline.withOpacity(0.3);
      textColor = theme.colorScheme.onSurfaceVariant;
      icon = Text(
        '${step + 1}',
        style: TextStyle(
          color: textColor,
          fontSize: 12,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
          ),
          child: Center(child: icon),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: isActive ? theme.colorScheme.primary : textColor,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildStepConnector(bool isCompleted, ThemeData theme) {
    return Container(
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isCompleted
            ? theme.colorScheme.primary
            : theme.colorScheme.outline.withOpacity(0.3),
        borderRadius: BorderRadius.circular(1),
      ),
    );
  }

  Widget _buildTitleStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          
          // Header
          Text(
            'Hangi kararı vermeye çalışıyorsunuz?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'Kararınıza açık ve tanımlayıcı bir başlık verin. Bu, AI\'nın daha iyi öneriler üretmesine yardımcı olacaktır.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Title input
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Karar Başlığı',
              hintText: 'örn: "Yeni bir araba mı almalıyım yoksa mevcut arabamı mı tutmalıyım?"',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.title),
            ),
            maxLines: 2,
            textCapitalization: TextCapitalization.sentences,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Lütfen bir karar başlığı girin';
              }
              if (value.trim().length < 5) {
                return 'Başlık en az 5 karakter uzunluğunda olmalıdır';
              }
              return null;
            },
            onChanged: (value) {
              setState(() {}); // Update UI to enable/disable next button
            },
          ),
          
          const SizedBox(height: 24),
          
          // Examples
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Örnek Kararlar',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  
                  ..._getExampleTitles().map((example) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GestureDetector(
                      onTap: () {
                        _titleController.text = example;
                        setState(() {});
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          example,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  )),
                ],
              ),
            ),
          ),
          
          // Extra space for navigation buttons
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildOptionsStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          
          // Header
          Text(
            'Seçenekleriniz neler?',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'Karşılaştırmak istediğiniz seçenekleri girin. Evet/Hayır kararları için varsayılan seçenekler zaten eklenmiştir.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Info card
          Card(
            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Evet/Hayır kararları için: "Evet" ve "Hayır" seçenekleri kullanın.\n\nÇoklu seçenekli kararlar için: Seçenekleri düzenleyin veya yeni ekleyin (ör: "Bilgisayar Müh.", "Elektrik Müh.")',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Options list
          ...List.generate(_optionControllers.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _optionControllers[index],
                      decoration: InputDecoration(
                        labelText: 'Seçenek ${index + 1}',
                        hintText: 'örn: Evet, Hayır, veya başka bir seçenek',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.check_circle_outline),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Lütfen bir seçenek girin';
                        }
                        return null;
                      },
                    ),
                  ),
                  if (_optionControllers.length > 2) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        setState(() {
                          _removeOptionController(index);
                        });
                      },
                      tooltip: 'Seçeneği sil',
                    ),
                  ],
                ],
              ),
            );
          }),
          
          const SizedBox(height: 16),
          
          // Add option button
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _addOptionController();
              });
            },
            icon: const Icon(Icons.add),
            label: const Text('Yeni Seçenek Ekle'),
          ),
          
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSuggestionsStep() {
    final currentOption = _optionControllers[_currentOptionIndex].text.trim();
    final currentSuggestions = _aiSuggestionsPerOption[currentOption] ?? [];
    final currentError = _suggestionsErrorPerOption[currentOption];
    final currentFactors = _selectedFactorsPerOption[currentOption] ?? [];
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 16),
          
          // Header with option selector
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Faktörler Ekle',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seçenek: $currentOption',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'AI bu seçenek için dikkate almanız gereken faktörleri önerebilir. İlgili olanları seçin.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Option navigation
          if (_optionControllers.length > 1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _currentOptionIndex > 0
                          ? () {
                              setState(() {
                                _currentOptionIndex--;
                              });
                            }
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        'Seçenek ${_currentOptionIndex + 1} / ${_optionControllers.length}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _currentOptionIndex < _optionControllers.length - 1
                          ? () {
                              setState(() {
                                _currentOptionIndex++;
                              });
                            }
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          
          const SizedBox(height: 16),
          
          // Açıklayıcı bilgi kartı
          Card(
            color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Nasıl Çalışır?',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• AI size artı (PRO) ve eksi (CON) faktörler önerir\n'
                    '• Her faktörün önem derecesi (1-5 yıldız) vardır\n'
                    '• Artı faktörler puanı yükseltir, eksi faktörler düşürür\n'
                    '• Her seçenek için ayrı faktörler ekleyebilirsiniz',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // AI suggestions widget
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5, // Responsive height
            child: currentSuggestions.isEmpty && !_isLoadingSuggestions && currentError == null
                ? _buildSuggestionsPrompt()
                : SuggestionSelectionWidget(
                    suggestions: currentSuggestions,
                    isLoading: _isLoadingSuggestions,
                    error: currentError,
                    onRetry: _loadAISuggestions,
                    onFactorsSelected: (factors) {
                      setState(() {
                        _selectedFactorsPerOption[currentOption] = factors;
                      });
                    },
                  ),
          ),
          
          // Extra space for navigation buttons
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildSuggestionsPrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.7),
          ),
          const SizedBox(height: 16),
          
          Text(
            'AI Önerileri Al',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'AI\'nın kararınızı analiz etmesine ve dikkate almanız gereken faktörleri önermesine izin verin.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 24),
          
          ElevatedButton.icon(
            onPressed: _loadAISuggestions,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Öneriler Oluştur'),
          ),
          
          const SizedBox(height: 16),
          
          TextButton(
            onPressed: _skipToReview,
            child: const Text('Atla ve manuel oluştur'),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewStep() {
    // Tüm seçeneklerin toplam faktör sayısını hesapla
    int totalFactors = 0;
    for (var factors in _selectedFactorsPerOption.values) {
      totalFactors += factors.length;
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          
          // Header
          Text(
            'İnceleme ve Oluştur',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'Oluşturmadan önce karar detaylarınızı inceleyin.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Decision preview
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title preview
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.title,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Karar Başlığı',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _titleController.text,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Options preview
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Seçenekler (${_optionControllers.length})',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      ...List.generate(_optionControllers.length, (index) {
                        final optionTitle = _optionControllers[index].text.trim();
                        final factors = _selectedFactorsPerOption[optionTitle] ?? [];
                        
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.primaryContainer,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${index + 1}',
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      optionTitle,
                                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${factors.length} faktör',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              if (factors.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                ...factors.take(3).map((factor) => Padding(
                                  padding: const EdgeInsets.only(left: 32, bottom: 4),
                                  child: Row(
                                    children: [
                                      Icon(
                                        factor.impact == 1 ? Icons.thumb_up : Icons.thumb_down,
                                        size: 14,
                                        color: factor.impact == 1 ? Colors.green : Colors.red,
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          factor.description,
                                          style: Theme.of(context).textTheme.bodySmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                )),
                                if (factors.length > 3)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 32, top: 4),
                                    child: Text(
                                      '+${factors.length - 3} daha...',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 16),
              
              // Next steps info
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Sırada ne var?',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      Text(
                        '• Kararınız oluşturulacak ve kaydedilecek\n'
                        '• Karşılaştırmak için seçenekler ekleyebilirsiniz\n'
                        '• Faktörler seçenekleri puanlamaya yardımcı olacak\n'
                        '• AI açıklamalar sağlayabilir ve sorunları tespit edebilir',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              
              // Extra space for navigation buttons
              const SizedBox(height: 80),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            TextButton(
              onPressed: _previousStep,
              child: const Text('Geri'),
            ),
          
          const Spacer(),
          
          if (_currentStep < 3)
            ElevatedButton(
              onPressed: _canProceedToNextStep() ? _nextStep : null,
              child: Text(_currentStep == 0 ? 'Devam Et' : _currentStep == 1 ? 'Faktör Ekle' : 'İncele'),
            )
          else
            ElevatedButton(
              onPressed: _isCreating ? null : _createDecision,
              child: _isCreating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Karar Oluştur'),
            ),
        ],
      ),
    );
  }

  bool _canProceedToNextStep() {
    switch (_currentStep) {
      case _stepTitle:
        return _titleController.text.trim().isNotEmpty && 
               _titleController.text.trim().length >= 5;
      case _stepOptions:
        // En az 2 seçenek olmalı ve hepsi dolu olmalı
        return _optionControllers.length >= 2 &&
               _optionControllers.every((c) => c.text.trim().isNotEmpty);
      case _stepSuggestions:
        return true; // Can always proceed from suggestions step
      case _stepReview:
        return true;
      default:
        return false;
    }
  }

  void _nextStep() {
    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
      });
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      
      // Auto-load suggestions when entering suggestions step
      if (_currentStep == _stepSuggestions) {
        final currentOption = _optionControllers[_currentOptionIndex].text.trim();
        if (!_aiSuggestionsPerOption.containsKey(currentOption) || 
            _aiSuggestionsPerOption[currentOption]!.isEmpty) {
          _loadAISuggestions();
        }
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipToReview() {
    setState(() {
      _currentStep = _stepReview;
    });
    _pageController.animateToPage(
      _stepReview,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _loadAISuggestions() async {
    if (_titleController.text.trim().isEmpty) return;
    
    final currentOption = _optionControllers[_currentOptionIndex].text.trim();
    if (currentOption.isEmpty) return;
    
    // Eğer bu seçenek için zaten öneri varsa, tekrar yükleme
    if (_aiSuggestionsPerOption.containsKey(currentOption) && 
        _aiSuggestionsPerOption[currentOption]!.isNotEmpty) {
      return;
    }
    
    setState(() {
      _isLoadingSuggestions = true;
      _suggestionsErrorPerOption[currentOption] = null;
    });

    try {
      // Use the actual AI service through providers
      final aiSuggestions = ref.read(aiSuggestionsProvider.notifier);
      // Seçenek bağlamında öneri iste
      final prompt = '${_titleController.text.trim()} - Seçenek: $currentOption';
      await aiSuggestions.generateSuggestions(prompt);
      
      final suggestionsState = ref.read(aiSuggestionsProvider);
      
      if (suggestionsState.error != null) {
        setState(() {
          _suggestionsErrorPerOption[currentOption] = suggestionsState.error;
          _isLoadingSuggestions = false;
        });
      } else {
        setState(() {
          _aiSuggestionsPerOption[currentOption] = suggestionsState.suggestions;
          _isLoadingSuggestions = false;
        });
      }
    } catch (e) {
      setState(() {
        _suggestionsErrorPerOption[currentOption] = e.toString();
        _isLoadingSuggestions = false;
      });
    }
  }

  Future<void> _createDecision() async {
    if (!_formKey.currentState!.validate()) return;
    
    final userId = ref.read(userIdProvider);
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Karar oluşturmak için lütfen giriş yapın')),
      );
      return;
    }

    setState(() {
      _isCreating = true;
    });

    try {
      // TODO: Replace with actual use case call
      await Future.delayed(const Duration(seconds: 1)); // Simulate creation
      
      // Create options from controllers and their factors
      final options = <Option>[];
      for (int i = 0; i < _optionControllers.length; i++) {
        final optionTitle = _optionControllers[i].text.trim();
        final factors = _selectedFactorsPerOption[optionTitle] ?? [];
        
        options.add(Option(
          id: (i + 1).toString(),
          title: optionTitle,
          factors: factors,
        ));
      }
      
      // Create decision with all options
      final now = DateTime.now();
      final decision = Decision(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        userId: userId,
        options: options,
        createdAt: now,
        updatedAt: now,
      );
      
      if (mounted) {
        // Navigate to decision detail screen
        context.go('/decisions/${decision.id}', extra: decision);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Karar başarıyla oluşturuldu!')),
        );
      }
    } catch (e) {
      setState(() {
        _isCreating = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Karar oluşturulamadı: $e')),
        );
      }
    }
  }

  List<String> _getExampleTitles() {
    return [
      'Yeni bir araba mı almalıyım yoksa mevcut arabamı mı tutmalıyım?',
      'Hangi iş teklifini kabul etmeliyim?',
      'Yeni bir şehre taşınmalı mıyım?',
      'Hangi üniversiteye gitmeliyim?',
      'Kendi işimi kurmalı mıyım?',
      'Hangi daireyi kiralamalıyım?',
    ];
  }

  List<String> _generateMockSuggestions(String title) {
    // Generate mock suggestions based on title keywords
    final suggestions = <String>[];
    final lowerTitle = title.toLowerCase();
    
    if (lowerTitle.contains('araba') || lowerTitle.contains('car')) {
      suggestions.addAll([
        'Aylık ödeme ve sigorta maliyetleri',
        'Güvenilirlik ve bakım geçmişi',
        'Yakıt verimliliği ve çevresel etki',
        'Yeniden satış değeri ve amortisman',
        'Güvenlik özellikleri ve derecelendirmeleri',
        'Konfor ve kolaylık özellikleri',
        'Mevcut araba onarım maliyetleri',
        'Mevcut park yeri ve depolama',
      ]);
    } else if (lowerTitle.contains('iş') || lowerTitle.contains('job')) {
      suggestions.addAll([
        'Maaş ve tazminat paketi',
        'Kariyer gelişim fırsatları',
        'İş-yaşam dengesi',
        'Şirket kültürü ve değerleri',
        'Konum ve işe gidiş süresi',
        'İş güvenliği ve istikrar',
        'Öğrenme ve gelişim fırsatları',
        'Takım ve yönetim kalitesi',
      ]);
    } else if (lowerTitle.contains('taşın') || lowerTitle.contains('şehir') || lowerTitle.contains('move') || lowerTitle.contains('city')) {
      suggestions.addAll([
        'Yaşam maliyeti farklılıkları',
        'İş piyasası ve fırsatlar',
        'Yaşam kalitesi ve olanaklar',
        'Aile ve arkadaşlardan uzaklık',
        'İklim ve hava durumu tercihleri',
        'Konut piyasası ve mevcudiyeti',
        'Ulaşım ve altyapı',
        'Kültürel ve sosyal aktiviteler',
      ]);
    } else {
      // Generic suggestions
      suggestions.addAll([
        'Mali maliyet ve bütçe etkisi',
        'Gereken zaman yatırımı',
        'Uzun vadeli faydalar ve sonuçlar',
        'Risk faktörleri ve potansiyel dezavantajlar',
        'Aile ve ilişkiler üzerindeki etki',
        'Kişisel tatmin ve başarı',
        'Öğrenme ve büyüme fırsatları',
        'Kişisel değerlerle uyum',
      ]);
    }
    
    return suggestions.take(8).toList();
  }
}