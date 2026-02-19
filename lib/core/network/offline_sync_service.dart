/// Offline synchronization service for managing data sync between local cache and remote storage
/// 
/// This service provides high-level methods for managing offline functionality,
/// including automatic sync when connectivity is restored, background sync operations,
/// and conflict resolution management.
library;

import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../domain/repositories/decision_repository.dart';
import 'network_error_handler.dart';
import 'offline_cache_manager.dart';
import 'conflict_resolution_service.dart';

/// Service for managing offline synchronization operations
class OfflineSyncService {
  final DecisionRepository _repository;
  final OfflineCacheManager _cacheManager;
  final NetworkErrorHandler _networkHandler;
  
  StreamSubscription<ConnectivityResult>? _connectivitySubscription;
  Timer? _periodicSyncTimer;
  bool _isInitialized = false;
  bool _isSyncing = false;
  
  final StreamController<SyncEvent> _syncEventController = StreamController.broadcast();
  
  /// Stream of sync events for monitoring sync operations
  Stream<SyncEvent> get syncEvents => _syncEventController.stream;
  
  /// Whether the service is currently performing a sync operation
  bool get isSyncing => _isSyncing;

  OfflineSyncService({
    required DecisionRepository repository,
    required OfflineCacheManager cacheManager,
    NetworkErrorHandler? networkHandler,
  }) : _repository = repository,
       _cacheManager = cacheManager,
       _networkHandler = networkHandler ?? NetworkErrorHandler();

  /// Initializes the offline sync service
  /// 
  /// This sets up connectivity monitoring and periodic sync operations
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await _cacheManager.initialize();
    
    // Listen for connectivity changes
    _connectivitySubscription = _networkHandler.connectivityStream.listen(
      _onConnectivityChanged,
    );
    
    // Set up periodic sync (every 5 minutes when online)
    _periodicSyncTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _performPeriodicSync(),
    );
    
    _isInitialized = true;
    _syncEventController.add(SyncEvent.initialized());
  }

  /// Disposes of the service and cleans up resources
  Future<void> dispose() async {
    await _connectivitySubscription?.cancel();
    _periodicSyncTimer?.cancel();
    await _syncEventController.close();
    await _cacheManager.dispose();
    _isInitialized = false;
  }

  /// Manually triggers a full synchronization
  /// 
  /// [userId] - The ID of the user whose data to synchronize
  /// [strategy] - The conflict resolution strategy to use
  /// 
  /// Returns the sync result with details about operations performed
  Future<SyncResult> performManualSync({
    required String userId,
    ConflictResolutionStrategy strategy = ConflictResolutionStrategy.smartMerge,
  }) async {
    if (!_isInitialized) {
      throw StateError('OfflineSyncService must be initialized before use');
    }
    
    if (_isSyncing) {
      throw StateError('Sync operation already in progress');
    }
    
    _isSyncing = true;
    _syncEventController.add(SyncEvent.started());
    
    try {
      // Check if we have network connectivity
      final isConnected = await _networkHandler.isConnected();
      if (!isConnected) {
        throw Exception('Cannot sync while offline');
      }
      
      // Perform full sync using the repository
      final result = await (_repository as dynamic).performFullSync(
        userId: userId,
        strategy: strategy,
      );
      
      _syncEventController.add(SyncEvent.completed(result));
      return result;
    } catch (e) {
      _syncEventController.add(SyncEvent.failed(e.toString()));
      rethrow;
    } finally {
      _isSyncing = false;
    }
  }

  /// Gets the current sync status
  Future<SyncStatus> getSyncStatus(String userId) async {
    if (!_isInitialized) {
      throw StateError('OfflineSyncService must be initialized before use');
    }
    
    final isConnected = await _networkHandler.isConnected();
    final dirtyDecisions = await _cacheManager.getDirtyDecisions();
    final pendingOperations = await _cacheManager.getPendingSyncOperations();
    final cacheStats = await _cacheManager.getCacheStatistics();
    
    return SyncStatus(
      isOnline: isConnected,
      isSyncing: _isSyncing,
      hasPendingChanges: dirtyDecisions.isNotEmpty || pendingOperations.isNotEmpty,
      pendingDecisions: dirtyDecisions.length,
      pendingOperations: pendingOperations.length,
      cachedDecisions: cacheStats.cachedDecisions,
      lastSyncAttempt: null, // Could be stored in preferences
    );
  }

  /// Forces a sync of pending changes without full synchronization
  /// 
  /// This is useful for quickly uploading local changes when connectivity is restored
  Future<void> syncPendingChanges() async {
    if (!_isInitialized) {
      throw StateError('OfflineSyncService must be initialized before use');
    }
    
    if (_isSyncing) {
      return; // Already syncing
    }
    
    final isConnected = await _networkHandler.isConnected();
    if (!isConnected) {
      return; // Can't sync while offline
    }
    
    _isSyncing = true;
    _syncEventController.add(SyncEvent.pendingSyncStarted());
    
    try {
      await (_repository as dynamic).synchronizePendingChanges();
      _syncEventController.add(SyncEvent.pendingSyncCompleted());
    } catch (e) {
      _syncEventController.add(SyncEvent.failed(e.toString()));
    } finally {
      _isSyncing = false;
    }
  }

  /// Handles connectivity changes
  void _onConnectivityChanged(ConnectivityResult result) {
    if (result != ConnectivityResult.none) {
      // Connectivity restored, sync pending changes
      _syncEventController.add(SyncEvent.connectivityRestored());
      
      // Delay sync slightly to allow connection to stabilize
      Timer(const Duration(seconds: 2), () {
        syncPendingChanges();
      });
    } else {
      _syncEventController.add(SyncEvent.connectivityLost());
    }
  }

  /// Performs periodic sync operations
  void _performPeriodicSync() async {
    if (_isSyncing) {
      return; // Already syncing
    }
    
    final isConnected = await _networkHandler.isConnected();
    if (!isConnected) {
      return; // Can't sync while offline
    }
    
    // Only sync pending changes during periodic sync to avoid being too aggressive
    await syncPendingChanges();
  }

  /// Clears all cached data
  /// 
  /// This is useful for troubleshooting or when switching users
  Future<void> clearCache() async {
    if (!_isInitialized) {
      throw StateError('OfflineSyncService must be initialized before use');
    }
    
    await _cacheManager.clearAllCache();
    _syncEventController.add(SyncEvent.cacheCleared());
  }

  /// Gets conflict resolution history for a decision
  Future<List<ConflictResolutionRecord>> getConflictHistory(String decisionId) async {
    if (!_isInitialized) {
      throw StateError('OfflineSyncService must be initialized before use');
    }
    
    return await _cacheManager.getConflictHistory(decisionId);
  }
}

/// Represents the current synchronization status
class SyncStatus {
  final bool isOnline;
  final bool isSyncing;
  final bool hasPendingChanges;
  final int pendingDecisions;
  final int pendingOperations;
  final int cachedDecisions;
  final DateTime? lastSyncAttempt;
  
  const SyncStatus({
    required this.isOnline,
    required this.isSyncing,
    required this.hasPendingChanges,
    required this.pendingDecisions,
    required this.pendingOperations,
    required this.cachedDecisions,
    this.lastSyncAttempt,
  });
  
  /// Gets a user-friendly status message
  String get statusMessage {
    if (isSyncing) {
      return 'Syncing...';
    } else if (!isOnline) {
      return hasPendingChanges 
          ? 'Offline - $pendingDecisions changes pending'
          : 'Offline';
    } else if (hasPendingChanges) {
      return '$pendingDecisions changes ready to sync';
    } else {
      return 'All changes synced';
    }
  }
  
  @override
  String toString() {
    return 'SyncStatus(online: $isOnline, syncing: $isSyncing, '
           'pending: $hasPendingChanges, cached: $cachedDecisions)';
  }
}

/// Events emitted by the sync service
class SyncEvent {
  final SyncEventType type;
  final String? message;
  final dynamic data;
  final DateTime timestamp;
  
  SyncEvent._(this.type, this.message, this.data) : timestamp = DateTime.now();
  
  factory SyncEvent.initialized() => SyncEvent._(SyncEventType.initialized, null, null);
  factory SyncEvent.started() => SyncEvent._(SyncEventType.started, 'Sync started', null);
  factory SyncEvent.completed(dynamic result) => SyncEvent._(SyncEventType.completed, 'Sync completed', result);
  factory SyncEvent.failed(String error) => SyncEvent._(SyncEventType.failed, error, null);
  factory SyncEvent.pendingSyncStarted() => SyncEvent._(SyncEventType.pendingSyncStarted, 'Syncing pending changes', null);
  factory SyncEvent.pendingSyncCompleted() => SyncEvent._(SyncEventType.pendingSyncCompleted, 'Pending changes synced', null);
  factory SyncEvent.connectivityRestored() => SyncEvent._(SyncEventType.connectivityRestored, 'Connection restored', null);
  factory SyncEvent.connectivityLost() => SyncEvent._(SyncEventType.connectivityLost, 'Connection lost', null);
  factory SyncEvent.cacheCleared() => SyncEvent._(SyncEventType.cacheCleared, 'Cache cleared', null);
  
  @override
  String toString() {
    return 'SyncEvent(type: $type, message: $message, timestamp: $timestamp)';
  }
}

/// Types of sync events
enum SyncEventType {
  initialized,
  started,
  completed,
  failed,
  pendingSyncStarted,
  pendingSyncCompleted,
  connectivityRestored,
  connectivityLost,
  cacheCleared,
}

/// Import the SyncResult class from the repository
/// This is a temporary solution - in a real app, SyncResult would be in a shared location
typedef SyncResult = dynamic; // Will be replaced with actual SyncResult from repository