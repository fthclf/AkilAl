/// Offline cache manager for local data storage and synchronization
/// 
/// This module provides offline functionality including:
/// - Local data caching using shared preferences and SQLite
/// - Automatic synchronization when connectivity returns
/// - Conflict resolution for concurrent edits
/// - Cache invalidation and cleanup
library;

import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../domain/entities/decision.dart';
import 'conflict_resolution_service.dart';

/// Manager for offline data caching and synchronization
class OfflineCacheManager {
  static const String _dbName = 'offline_cache.db';
  static const int _dbVersion = 1;
  static const String _decisionsTable = 'cached_decisions';
  static const String _syncQueueTable = 'sync_queue';
  static const String _conflictsTable = 'conflict_resolutions';
  static const String _prefsPrefix = 'offline_cache_';
  
  Database? _database;
  SharedPreferences? _prefs;
  final ConflictResolutionService _conflictResolver;
  final StreamController<CacheEvent> _eventController = StreamController.broadcast();
  
  /// Stream of cache events (updates, syncs, etc.)
  Stream<CacheEvent> get events => _eventController.stream;

  OfflineCacheManager({
    ConflictResolutionService? conflictResolver,
  }) : _conflictResolver = conflictResolver ?? ConflictResolutionService();

  /// Initializes the cache manager
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _database = await _initializeDatabase();
  }

  /// Disposes of resources
  Future<void> dispose() async {
    await _eventController.close();
    await _database?.close();
  }

  /// Caches a decision locally
  Future<void> cacheDecision(Decision decision) async {
    await _ensureInitialized();
    
    final db = _database!;
    final decisionJson = jsonEncode(decision.toJson());
    
    await db.insert(
      _decisionsTable,
      {
        'id': decision.id,
        'user_id': decision.userId,
        'data': decisionJson,
        'last_modified': DateTime.now().millisecondsSinceEpoch,
        'is_dirty': 0, // 0 = clean, 1 = needs sync
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    
    _eventController.add(CacheEvent.cached(decision.id));
  }

  /// Gets a cached decision by ID
  Future<Decision?> getCachedDecision(String decisionId) async {
    await _ensureInitialized();
    
    final db = _database!;
    final results = await db.query(
      _decisionsTable,
      where: 'id = ?',
      whereArgs: [decisionId],
      limit: 1,
    );
    
    if (results.isEmpty) {
      return null;
    }
    
    final data = results.first;
    final decisionJson = jsonDecode(data['data'] as String) as Map<String, dynamic>;
    return Decision.fromJson(decisionJson);
  }

  /// Gets all cached decisions for a user
  Future<List<Decision>> getCachedUserDecisions(String userId) async {
    await _ensureInitialized();
    
    final db = _database!;
    final results = await db.query(
      _decisionsTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'last_modified DESC',
    );
    
    return results.map((data) {
      final decisionJson = jsonDecode(data['data'] as String) as Map<String, dynamic>;
      return Decision.fromJson(decisionJson);
    }).toList();
  }

  /// Marks a decision as dirty (needs synchronization)
  Future<void> markDecisionDirty(String decisionId) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.update(
      _decisionsTable,
      {
        'is_dirty': 1,
        'last_modified': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [decisionId],
    );
    
    _eventController.add(CacheEvent.markedDirty(decisionId));
  }

  /// Gets all decisions that need synchronization
  Future<List<Decision>> getDirtyDecisions() async {
    await _ensureInitialized();
    
    final db = _database!;
    final results = await db.query(
      _decisionsTable,
      where: 'is_dirty = ?',
      whereArgs: [1],
      orderBy: 'last_modified ASC',
    );
    
    return results.map((data) {
      final decisionJson = jsonDecode(data['data'] as String) as Map<String, dynamic>;
      return Decision.fromJson(decisionJson);
    }).toList();
  }

  /// Marks a decision as clean (synchronized)
  Future<void> markDecisionClean(String decisionId) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.update(
      _decisionsTable,
      {'is_dirty': 0},
      where: 'id = ?',
      whereArgs: [decisionId],
    );
    
    _eventController.add(CacheEvent.synchronized(decisionId));
  }

  /// Removes a decision from cache
  Future<void> removeCachedDecision(String decisionId) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.delete(
      _decisionsTable,
      where: 'id = ?',
      whereArgs: [decisionId],
    );
    
    _eventController.add(CacheEvent.removed(decisionId));
  }

  /// Adds a sync operation to the queue
  Future<void> queueSyncOperation(SyncOperation operation) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.insert(
      _syncQueueTable,
      {
        'id': operation.id,
        'type': operation.type.name,
        'decision_id': operation.decisionId,
        'data': jsonEncode(operation.data),
        'created_at': DateTime.now().millisecondsSinceEpoch,
        'retry_count': 0,
      },
    );
    
    _eventController.add(CacheEvent.queuedSync(operation.id));
  }

  /// Gets all pending sync operations
  Future<List<SyncOperation>> getPendingSyncOperations() async {
    await _ensureInitialized();
    
    final db = _database!;
    final results = await db.query(
      _syncQueueTable,
      orderBy: 'created_at ASC',
    );
    
    return results.map((data) {
      return SyncOperation(
        id: data['id'] as String,
        type: SyncOperationType.values.firstWhere(
          (t) => t.name == data['type'],
        ),
        decisionId: data['decision_id'] as String,
        data: jsonDecode(data['data'] as String) as Map<String, dynamic>,
        createdAt: DateTime.fromMillisecondsSinceEpoch(data['created_at'] as int),
        retryCount: data['retry_count'] as int,
      );
    }).toList();
  }

  /// Removes a sync operation from the queue
  Future<void> removeSyncOperation(String operationId) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.delete(
      _syncQueueTable,
      where: 'id = ?',
      whereArgs: [operationId],
    );
    
    _eventController.add(CacheEvent.syncCompleted(operationId));
  }

  /// Increments retry count for a sync operation
  Future<void> incrementSyncRetryCount(String operationId) async {
    await _ensureInitialized();
    
    final db = _database!;
    await db.rawUpdate(
      'UPDATE $_syncQueueTable SET retry_count = retry_count + 1 WHERE id = ?',
      [operationId],
    );
  }

  /// Caches AI response for offline access
  Future<void> cacheAIResponse(String key, String response) async {
    await _ensureInitialized();
    
    final prefs = _prefs!;
    final cacheKey = '${_prefsPrefix}ai_$key';
    final cacheData = {
      'response': response,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    
    await prefs.setString(cacheKey, jsonEncode(cacheData));
  }

  /// Gets cached AI response if available and not expired
  Future<String?> getCachedAIResponse(String key, {Duration? maxAge}) async {
    await _ensureInitialized();
    
    final prefs = _prefs!;
    final cacheKey = '${_prefsPrefix}ai_$key';
    final cacheDataString = prefs.getString(cacheKey);
    
    if (cacheDataString == null) {
      return null;
    }
    
    try {
      final cacheData = jsonDecode(cacheDataString) as Map<String, dynamic>;
      final timestamp = DateTime.fromMillisecondsSinceEpoch(cacheData['timestamp'] as int);
      final age = DateTime.now().difference(timestamp);
      
      // Check if cache is expired
      if (maxAge != null && age > maxAge) {
        await prefs.remove(cacheKey);
        return null;
      }
      
      return cacheData['response'] as String;
    } catch (e) {
      // Invalid cache data, remove it
      await prefs.remove(cacheKey);
      return null;
    }
  }

  /// Clears all cached AI responses
  Future<void> clearAICache() async {
    await _ensureInitialized();
    
    final prefs = _prefs!;
    final keys = prefs.getKeys().where((key) => key.startsWith('${_prefsPrefix}ai_'));
    
    for (final key in keys) {
      await prefs.remove(key);
    }
  }

  /// Gets cache statistics
  Future<CacheStatistics> getCacheStatistics() async {
    await _ensureInitialized();
    
    final db = _database!;
    final prefs = _prefs!;
    
    // Count cached decisions
    final decisionCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_decisionsTable'),
    ) ?? 0;
    
    // Count dirty decisions
    final dirtyCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_decisionsTable WHERE is_dirty = 1'),
    ) ?? 0;
    
    // Count pending sync operations
    final syncQueueCount = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM $_syncQueueTable'),
    ) ?? 0;
    
    // Count cached AI responses
    final aiCacheCount = prefs.getKeys()
        .where((key) => key.startsWith('${_prefsPrefix}ai_'))
        .length;
    
    return CacheStatistics(
      cachedDecisions: decisionCount,
      dirtyDecisions: dirtyCount,
      pendingSyncOperations: syncQueueCount,
      cachedAIResponses: aiCacheCount,
    );
  }

  /// Clears all cache data
  Future<void> clearAllCache() async {
    await _ensureInitialized();
    
    final db = _database!;
    final prefs = _prefs!;
    
    // Clear database tables
    await db.delete(_decisionsTable);
    await db.delete(_syncQueueTable);
    await db.delete(_conflictsTable);
    
    // Clear shared preferences
    final keys = prefs.getKeys().where((key) => key.startsWith(_prefsPrefix));
    for (final key in keys) {
      await prefs.remove(key);
    }
    
    _eventController.add(CacheEvent.cleared());
  }

  /// Resolves conflicts between local and remote versions of a decision
  /// 
  /// [localDecision] - The locally cached version
  /// [remoteDecision] - The version from the server
  /// [strategy] - The strategy to use for conflict resolution
  /// 
  /// Returns the resolved decision and caches the resolution
  Future<ConflictResolution> resolveConflict({
    required Decision localDecision,
    required Decision remoteDecision,
    ConflictResolutionStrategy strategy = ConflictResolutionStrategy.smartMerge,
  }) async {
    await _ensureInitialized();
    
    final resolution = _conflictResolver.resolveDecisionConflict(
      localDecision: localDecision,
      remoteDecision: remoteDecision,
      strategy: strategy,
    );
    
    // Cache the resolved decision
    await cacheDecision(resolution.resolvedDecision);
    
    // Store conflict resolution details for audit/debugging
    if (resolution.hasConflicts) {
      await _storeConflictResolution(resolution);
    }
    
    _eventController.add(CacheEvent.conflictResolved(localDecision.id));
    
    return resolution;
  }
  
  /// Checks if a decision has conflicts with a remote version
  Future<bool> hasConflictsWith(Decision localDecision, Decision remoteDecision) async {
    return _conflictResolver.hasConflicts(localDecision, remoteDecision);
  }
  
  /// Gets conflict resolution history for a decision
  Future<List<ConflictResolutionRecord>> getConflictHistory(String decisionId) async {
    await _ensureInitialized();
    
    final db = _database!;
    final results = await db.query(
      _conflictsTable,
      where: 'decision_id = ?',
      whereArgs: [decisionId],
      orderBy: 'resolved_at DESC',
    );
    
    return results.map((data) {
      return ConflictResolutionRecord(
        id: data['id'] as String,
        decisionId: data['decision_id'] as String,
        strategy: ConflictResolutionStrategy.values.firstWhere(
          (s) => s.name == data['strategy'],
        ),
        conflictCount: data['conflict_count'] as int,
        conflictSummary: data['conflict_summary'] as String,
        resolvedAt: DateTime.fromMillisecondsSinceEpoch(data['resolved_at'] as int),
      );
    }).toList();
  }
  
  /// Stores conflict resolution details for audit purposes
  Future<void> _storeConflictResolution(ConflictResolution resolution) async {
    final db = _database!;
    
    await db.insert(
      _conflictsTable,
      {
        'id': _generateConflictId(),
        'decision_id': resolution.resolvedDecision.id,
        'strategy': resolution.strategy.name,
        'conflict_count': resolution.conflicts.length,
        'conflict_summary': resolution.conflictSummary,
        'conflict_details': jsonEncode(resolution.conflicts.map((c) => {
          'type': c.type.name,
          'localValue': c.localValue,
          'remoteValue': c.remoteValue,
          'resolvedValue': c.resolvedValue,
          'description': c.description,
        }).toList()),
        'resolved_at': DateTime.now().millisecondsSinceEpoch,
      },
    );
  }
  
  /// Generates a unique ID for conflict resolution records
  String _generateConflictId() {
    return 'conflict_${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000).toString().padLeft(3, '0')}';
  }

  /// Ensures the cache manager is initialized
  Future<void> _ensureInitialized() async {
    if (_database == null || _prefs == null) {
      await initialize();
    }
  }

  /// Initializes the SQLite database
  Future<Database> _initializeDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _dbName);
    
    return await openDatabase(
      path,
      version: _dbVersion,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  /// Creates database tables
  Future<void> _createDatabase(Database db, int version) async {
    // Create decisions cache table
    await db.execute('''
      CREATE TABLE $_decisionsTable (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        data TEXT NOT NULL,
        last_modified INTEGER NOT NULL,
        is_dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    
    // Create sync queue table
    await db.execute('''
      CREATE TABLE $_syncQueueTable (
        id TEXT PRIMARY KEY,
        type TEXT NOT NULL,
        decision_id TEXT NOT NULL,
        data TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0
      )
    ''');
    
    // Create conflict resolutions table
    await db.execute('''
      CREATE TABLE $_conflictsTable (
        id TEXT PRIMARY KEY,
        decision_id TEXT NOT NULL,
        strategy TEXT NOT NULL,
        conflict_count INTEGER NOT NULL,
        conflict_summary TEXT NOT NULL,
        conflict_details TEXT NOT NULL,
        resolved_at INTEGER NOT NULL
      )
    ''');
    
    // Create indexes for better performance
    await db.execute('CREATE INDEX idx_decisions_user_id ON $_decisionsTable (user_id)');
    await db.execute('CREATE INDEX idx_decisions_dirty ON $_decisionsTable (is_dirty)');
    await db.execute('CREATE INDEX idx_sync_queue_created_at ON $_syncQueueTable (created_at)');
    await db.execute('CREATE INDEX idx_conflicts_decision_id ON $_conflictsTable (decision_id)');
    await db.execute('CREATE INDEX idx_conflicts_resolved_at ON $_conflictsTable (resolved_at)');
  }

  /// Upgrades database schema
  Future<void> _upgradeDatabase(Database db, int oldVersion, int newVersion) async {
    // Handle database migrations here when needed
    // For now, just recreate tables
    await db.execute('DROP TABLE IF EXISTS $_decisionsTable');
    await db.execute('DROP TABLE IF EXISTS $_syncQueueTable');
    await db.execute('DROP TABLE IF EXISTS $_conflictsTable');
    await _createDatabase(db, newVersion);
  }
}

/// Represents a sync operation to be performed when online
class SyncOperation {
  final String id;
  final SyncOperationType type;
  final String decisionId;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final int retryCount;
  
  const SyncOperation({
    required this.id,
    required this.type,
    required this.decisionId,
    required this.data,
    required this.createdAt,
    required this.retryCount,
  });
}

/// Types of sync operations
enum SyncOperationType {
  create,
  update,
  delete,
}

/// Cache event for monitoring cache operations
class CacheEvent {
  final CacheEventType type;
  final String? itemId;
  final DateTime timestamp;
  
  CacheEvent._(this.type, this.itemId) : timestamp = DateTime.now();
  
  factory CacheEvent.cached(String itemId) => CacheEvent._(CacheEventType.cached, itemId);
  factory CacheEvent.markedDirty(String itemId) => CacheEvent._(CacheEventType.markedDirty, itemId);
  factory CacheEvent.synchronized(String itemId) => CacheEvent._(CacheEventType.synchronized, itemId);
  factory CacheEvent.removed(String itemId) => CacheEvent._(CacheEventType.removed, itemId);
  factory CacheEvent.queuedSync(String itemId) => CacheEvent._(CacheEventType.queuedSync, itemId);
  factory CacheEvent.syncCompleted(String itemId) => CacheEvent._(CacheEventType.syncCompleted, itemId);
  factory CacheEvent.conflictResolved(String itemId) => CacheEvent._(CacheEventType.conflictResolved, itemId);
  factory CacheEvent.cleared() => CacheEvent._(CacheEventType.cleared, null);
}

/// Types of cache events
enum CacheEventType {
  cached,
  markedDirty,
  synchronized,
  removed,
  queuedSync,
  syncCompleted,
  conflictResolved,
  cleared,
}

/// Cache statistics information
class CacheStatistics {
  final int cachedDecisions;
  final int dirtyDecisions;
  final int pendingSyncOperations;
  final int cachedAIResponses;
  
  const CacheStatistics({
    required this.cachedDecisions,
    required this.dirtyDecisions,
    required this.pendingSyncOperations,
    required this.cachedAIResponses,
  });
  
  @override
  String toString() {
    return 'CacheStatistics('
        'decisions: $cachedDecisions, '
        'dirty: $dirtyDecisions, '
        'pending: $pendingSyncOperations, '
        'aiCache: $cachedAIResponses'
        ')';
  }
}

/// Record of a conflict resolution for audit purposes
class ConflictResolutionRecord {
  final String id;
  final String decisionId;
  final ConflictResolutionStrategy strategy;
  final int conflictCount;
  final String conflictSummary;
  final DateTime resolvedAt;
  
  const ConflictResolutionRecord({
    required this.id,
    required this.decisionId,
    required this.strategy,
    required this.conflictCount,
    required this.conflictSummary,
    required this.resolvedAt,
  });
  
  @override
  String toString() {
    return 'ConflictResolutionRecord('
        'id: $id, '
        'decisionId: $decisionId, '
        'strategy: $strategy, '
        'conflicts: $conflictCount, '
        'resolvedAt: $resolvedAt'
        ')';
  }
}