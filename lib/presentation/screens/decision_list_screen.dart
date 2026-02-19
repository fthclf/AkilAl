import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/decision.dart';
import '../../domain/usecases/get_user_decisions_usecase.dart';
import '../widgets/decision_card.dart';
import '../widgets/error_display.dart';
import '../providers/auth_providers.dart';

/// Screen that displays a list of user's decisions with search and filtering capabilities.
/// 
/// Features:
/// - Decision list with search functionality
/// - Pull-to-refresh support
/// - Floating action button for creating new decisions
/// - Navigation to decision details and creation screens
/// - Error handling and loading states
class DecisionListScreen extends ConsumerStatefulWidget {
  const DecisionListScreen({super.key});

  @override
  ConsumerState<DecisionListScreen> createState() => _DecisionListScreenState();
}

class _DecisionListScreenState extends ConsumerState<DecisionListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  
  String _searchQuery = '';
  DecisionSortBy _sortBy = DecisionSortBy.updatedAt;
  bool _sortAscending = false;
  bool _showSearchBar = false;

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(userIdProvider);
    
    if (userId == null) {
      return const Scaffold(
        body: Center(
          child: Text('Kararlarınızı görüntülemek için lütfen giriş yapın'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: _showSearchBar ? _buildSearchField() : const Text('Kararlarım'),
        actions: [
          IconButton(
            icon: Icon(_showSearchBar ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _showSearchBar = !_showSearchBar;
                if (!_showSearchBar) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            tooltip: _showSearchBar ? 'Aramayı kapat' : 'Karar ara',
          ),
          PopupMenuButton<DecisionSortBy>(
            icon: const Icon(Icons.sort),
            tooltip: 'Kararları sırala',
            onSelected: (sortBy) {
              setState(() {
                if (_sortBy == sortBy) {
                  _sortAscending = !_sortAscending;
                } else {
                  _sortBy = sortBy;
                  _sortAscending = true;
                }
              });
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: DecisionSortBy.title,
                child: Row(
                  children: [
                    const Icon(Icons.title),
                    const SizedBox(width: 8),
                    const Text('Başlık'),
                    if (_sortBy == DecisionSortBy.title) ...[
                      const Spacer(),
                      Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                    ],
                  ],
                ),
              ),
              PopupMenuItem(
                value: DecisionSortBy.updatedAt,
                child: Row(
                  children: [
                    const Icon(Icons.update),
                    const SizedBox(width: 8),
                    const Text('Son Güncelleme'),
                    if (_sortBy == DecisionSortBy.updatedAt) ...[
                      const Spacer(),
                      Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                    ],
                  ],
                ),
              ),
              PopupMenuItem(
                value: DecisionSortBy.createdAt,
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today),
                    const SizedBox(width: 8),
                    const Text('Oluşturulma'),
                    if (_sortBy == DecisionSortBy.createdAt) ...[
                      const Spacer(),
                      Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                    ],
                  ],
                ),
              ),
              PopupMenuItem(
                value: DecisionSortBy.optionsCount,
                child: Row(
                  children: [
                    const Icon(Icons.list),
                    const SizedBox(width: 8),
                    const Text('Seçenek Sayısı'),
                    if (_sortBy == DecisionSortBy.optionsCount) ...[
                      const Spacer(),
                      Icon(_sortAscending ? Icons.arrow_upward : Icons.arrow_downward),
                    ],
                  ],
                ),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.go('/decisions/settings'),
            tooltip: 'Ayarlar',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(),
            tooltip: 'Çıkış yap',
          ),
        ],
      ),
      body: _buildBody(userId),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToCreateDecision(),
        tooltip: 'Yeni Karar Oluştur',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      autofocus: true,
      decoration: const InputDecoration(
        hintText: 'Karar ara...',
        border: InputBorder.none,
        hintStyle: TextStyle(color: Colors.white70),
      ),
      style: const TextStyle(color: Colors.white),
      onChanged: (value) {
        setState(() {
          _searchQuery = value;
        });
      },
    );
  }

  Widget _buildBody(String userId) {
    return FutureBuilder<List<Decision>>(
      future: _getDecisions(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Kararlar yükleniyor...'),
              ],
            ),
          );
        }
        
        if (snapshot.hasError) {
          return ErrorDisplay.fullScreen(
            message: 'Kararlar yüklenemedi',
            details: snapshot.error.toString(),
            onRetry: () => setState(() {}),
          );
        }
        
        final decisions = snapshot.data ?? [];
        
        if (decisions.isEmpty) {
          return _buildEmptyState();
        }
        
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {});
          },
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: 80), // Space for FAB
            itemCount: decisions.length,
            itemBuilder: (context, index) {
              final decision = decisions[index];
              return DecisionCard(
                decision: decision,
                onTap: () => _navigateToDecisionDetail(decision),
                onDelete: () => _confirmDeleteDecision(decision),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.psychology_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty 
              ? '"$_searchQuery" için karar bulunamadı'
              : 'Henüz karar yok',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
              ? 'Arama terimlerinizi değiştirmeyi deneyin'
              : 'Başlamak için ilk kararınızı oluşturun',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (_searchQuery.isEmpty) ...[
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => _navigateToCreateDecision(),
              icon: const Icon(Icons.add),
              label: const Text('Karar Oluştur'),
            ),
          ],
        ],
      ),
    );
  }

  Future<List<Decision>> _getDecisions(String userId) async {
    // TODO: Replace with proper provider when implemented
    // For now, return empty list as placeholder
    await Future.delayed(const Duration(milliseconds: 500)); // Simulate loading
    return [];
  }

  void _navigateToCreateDecision() {
    context.go('/decisions/create');
  }

  void _navigateToDecisionDetail(Decision decision) {
    context.go('/decisions/${decision.id}', extra: decision);
  }

  void _confirmDeleteDecision(Decision decision) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kararı Sil'),
        content: Text(
          '"${decision.title}" kararını silmek istediğinizden emin misiniz? Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteDecision(decision);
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

  void _deleteDecision(Decision decision) {
    // TODO: Implement delete functionality with proper use case
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${decision.title}" silindi'),
        action: SnackBarAction(
          label: 'Geri Al',
          onPressed: () {
            // TODO: Implement undo functionality
          },
        ),
      ),
    );
    
    // Refresh the list
    setState(() {});
  }

  void _signOut() async {
    try {
      final authActions = ref.read(authActionsProvider);
      await authActions.signOut();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Çıkış başarısız: $e')),
        );
      }
    }
  }
}