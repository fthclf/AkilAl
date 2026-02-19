/// Debug panel for viewing logs and performance metrics
/// 
/// This widget provides a debug interface for developers to view
/// application logs, performance metrics, and system information.

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_logger.dart';
import '../theme/app_theme.dart';

/// Debug panel widget for viewing logs and metrics
class DebugPanel extends StatefulWidget {
  const DebugPanel({super.key});

  @override
  State<DebugPanel> createState() => _DebugPanelState();
}

class _DebugPanelState extends State<DebugPanel>
    with TickerProviderStateMixin {
  late TabController _tabController;
  LogLevel? _selectedLogLevel;
  LogCategory? _selectedLogCategory;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }

    final theme = Theme.of(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Debug Panel'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Logs', icon: Icon(Icons.list_alt)),
            Tab(text: 'Performance', icon: Icon(Icons.speed)),
            Tab(text: 'System', icon: Icon(Icons.info)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _clearLogs,
            tooltip: 'Clear all logs',
          ),
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: _exportLogs,
            tooltip: 'Export logs',
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLogsTab(),
          _buildPerformanceTab(),
          _buildSystemTab(),
        ],
      ),
    );
  }

  Widget _buildLogsTab() {
    return Column(
      children: [
        // Filters and search
        _buildLogFilters(),
        
        // Logs list
        Expanded(
          child: _buildLogsList(),
        ),
      ],
    );
  }

  Widget _buildLogFilters() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
          ),
        ),
      ),
      child: Column(
        children: [
          // Search bar
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Search logs...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value.toLowerCase();
              });
            },
          ),
          
          const SizedBox(height: AppSpacing.sm),
          
          // Filter chips
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              // Level filter
              DropdownButton<LogLevel?>(
                value: _selectedLogLevel,
                hint: const Text('All Levels'),
                items: [
                  const DropdownMenuItem<LogLevel?>(
                    value: null,
                    child: Text('All Levels'),
                  ),
                  ...LogLevel.values.map((level) => DropdownMenuItem(
                    value: level,
                    child: Text(level.name.toUpperCase()),
                  )),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedLogLevel = value;
                  });
                },
              ),
              
              const SizedBox(width: AppSpacing.md),
              
              // Category filter
              DropdownButton<LogCategory?>(
                value: _selectedLogCategory,
                hint: const Text('All Categories'),
                items: [
                  const DropdownMenuItem<LogCategory?>(
                    value: null,
                    child: Text('All Categories'),
                  ),
                  ...LogCategory.values.map((category) => DropdownMenuItem(
                    value: category,
                    child: Text(category.name.toUpperCase()),
                  )),
                ],
                onChanged: (value) {
                  setState(() {
                    _selectedLogCategory = value;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogsList() {
    final logs = _getFilteredLogs();
    
    if (logs.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox, size: 64, color: Colors.grey),
            SizedBox(height: AppSpacing.md),
            Text('No logs found'),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[logs.length - 1 - index]; // Reverse order (newest first)
        return _buildLogItem(log);
      },
    );
  }

  Widget _buildLogItem(LogEntry log) {
    final theme = Theme.of(context);
    final levelColor = _getLogLevelColor(log.level);
    
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: ExpansionTile(
        leading: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: levelColor,
            shape: BoxShape.circle,
          ),
        ),
        title: Text(
          log.message,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${log.timestamp.toLocal().toString().substring(0, 19)} • ${log.level.name.toUpperCase()} • ${log.category.name.toUpperCase()}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Full message
                SelectableText(
                  log.message,
                  style: theme.textTheme.bodyMedium,
                ),
                
                // Data
                if (log.data != null && log.data!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Data:',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppBorderRadius.sm),
                    ),
                    child: SelectableText(
                      _formatJson(log.data!),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
                
                // Stack trace
                if (log.stackTrace != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Stack Trace:',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppBorderRadius.sm),
                    ),
                    child: SelectableText(
                      log.stackTrace.toString(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
                
                // Actions
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy'),
                      onPressed: () => _copyLogEntry(log),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    final stats = PerformanceMonitor.getAllPerformanceStats();
    
    if (stats.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.speed, size: 64, color: Colors.grey),
            SizedBox(height: AppSpacing.md),
            Text('No performance data available'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final entry = stats.entries.elementAt(index);
        return _buildPerformanceItem(entry.key, entry.value);
      },
    );
  }

  Widget _buildPerformanceItem(String operation, Map<String, dynamic> stats) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              operation,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                _buildStatItem('Count', '${stats['count']}'),
                _buildStatItem('Avg', '${stats['avg_ms'].toStringAsFixed(1)}ms'),
                _buildStatItem('Min', '${stats['min_ms']}ms'),
                _buildStatItem('Max', '${stats['max_ms']}ms'),
                _buildStatItem('Median', '${stats['median_ms']}ms'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildSystemTab() {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _buildSystemInfoCard('Flutter', {
          'Debug Mode': kDebugMode.toString(),
          'Profile Mode': kProfileMode.toString(),
          'Release Mode': kReleaseMode.toString(),
          'Web': kIsWeb.toString(),
        }),
        
        _buildSystemInfoCard('Platform', {
          'Operating System': Theme.of(context).platform.name,
        }),
        
        _buildSystemInfoCard('App Info', {
          'Version': '1.0.0',
          'Build Number': '1',
        }),
        
        _buildSystemInfoCard('Logs', {
          'Total Entries': AppLogger().logs.length.toString(),
          'Debug': AppLogger.getLogsByLevel(LogLevel.debug).length.toString(),
          'Info': AppLogger.getLogsByLevel(LogLevel.info).length.toString(),
          'Warning': AppLogger.getLogsByLevel(LogLevel.warning).length.toString(),
          'Error': AppLogger.getLogsByLevel(LogLevel.error).length.toString(),
          'Critical': AppLogger.getLogsByLevel(LogLevel.critical).length.toString(),
        }),
      ],
    );
  }

  Widget _buildSystemInfoCard(String title, Map<String, String> info) {
    final theme = Theme.of(context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: AppSpacing.md),
            
            ...info.entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key,
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    entry.value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  List<LogEntry> _getFilteredLogs() {
    var logs = AppLogger().logs;
    
    // Filter by level
    if (_selectedLogLevel != null) {
      logs = logs.where((log) => log.level == _selectedLogLevel).toList();
    }
    
    // Filter by category
    if (_selectedLogCategory != null) {
      logs = logs.where((log) => log.category == _selectedLogCategory).toList();
    }
    
    // Filter by search query
    if (_searchQuery.isNotEmpty) {
      logs = logs.where((log) => 
          log.message.toLowerCase().contains(_searchQuery) ||
          log.category.name.toLowerCase().contains(_searchQuery) ||
          log.level.name.toLowerCase().contains(_searchQuery)
      ).toList();
    }
    
    return logs;
  }

  Color _getLogLevelColor(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return Colors.grey;
      case LogLevel.info:
        return Colors.blue;
      case LogLevel.warning:
        return Colors.orange;
      case LogLevel.error:
        return Colors.red;
      case LogLevel.critical:
        return Colors.purple;
    }
  }

  String _formatJson(Map<String, dynamic> data) {
    try {
      final encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(data);
    } catch (e) {
      return data.toString();
    }
  }

  void _clearLogs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Logs'),
        content: const Text('Are you sure you want to clear all logs?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              AppLogger.clearLogs();
              PerformanceMonitor.clearMeasurements();
              Navigator.of(context).pop();
              setState(() {});
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _exportLogs() {
    final logsJson = AppLogger.exportLogsAsJson();
    Clipboard.setData(ClipboardData(text: logsJson));
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logs exported to clipboard'),
      ),
    );
  }

  void _copyLogEntry(LogEntry log) {
    final logText = '''
Timestamp: ${log.timestamp.toLocal()}
Level: ${log.level.name.toUpperCase()}
Category: ${log.category.name.toUpperCase()}
Message: ${log.message}
${log.data != null ? 'Data: ${_formatJson(log.data!)}' : ''}
${log.stackTrace != null ? 'Stack Trace: ${log.stackTrace}' : ''}
''';
    
    Clipboard.setData(ClipboardData(text: logText));
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Log entry copied to clipboard'),
      ),
    );
  }
}

/// Debug floating action button for quick access to debug panel
class DebugFAB extends StatelessWidget {
  const DebugFAB({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: 100,
      right: 16,
      child: FloatingActionButton.small(
        heroTag: 'debug_fab',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const DebugPanel(),
            ),
          );
        },
        backgroundColor: Colors.red.withOpacity(0.8),
        child: const Icon(Icons.bug_report, color: Colors.white),
      ),
    );
  }
}