import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/network/network_error_handler.dart';
import '../../core/network/offline_cache_manager.dart';
import '../../core/network/conflict_resolution_service.dart';
import '../../domain/entities/decision.dart';
import '../../domain/repositories/decision_repository.dart';
import '../models/decision_dto.dart';

/// Firestore implementation of the DecisionRepository interface.
/// 
/// This class handles all decision data operations using Cloud Firestore,
/// including CRUD operations, real-time streaming, user data isolation,
/// and offline caching with automatic synchronization.
/// 
/// Data Structure:
/// - Collection: users/{userId}/decisions/{decisionId}
/// - This ensures complete data isolation between users
class FirestoreDecisionRepository implements DecisionRepository {
  final FirebaseFirestore _firestore;
  final NetworkErrorHandler _networkHandler;
  final OfflineCacheManager _cacheManager;

  /// Creates a new FirestoreDecisionRepository instance
  /// 
  /// [firestore] - The FirebaseFirestore instance to use. If null, uses the default instance.
  /// [networkHandler] - Network error handler for retry logic
  /// [cacheManager] - Offline cache manager for local storage
  FirestoreDecisionRepository({
    FirebaseFirestore? firestore,
    NetworkErrorHandler? networkHandler,
    OfflineCacheManager? cacheManager,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _networkHandler = networkHandler ?? NetworkErrorHandler(),
        _cacheManager = cacheManager ?? OfflineCacheManager();

  /// Gets the decisions collection reference for a specific user
  CollectionReference<Map<String, dynamic>> _getUserDecisionsCollection(String userId) {
    return _firestore.collection('users').doc(userId).collection('decisions');
  }

  @override
  Future<List<Decision>> getUserDecisions(String userId) async {
    try {
      if (userId.trim().isEmpty) {
        throw ArgumentError('User ID cannot be empty');
      }

      // Try to get from cache first if offline
      final isConnected = await _networkHandler.isConnected();
      if (!isConnected) {
        return await _cacheManager.getCachedUserDecisions(userId);
      }

      // Execute with retry logic
      final decisions = await _networkHandler.executeWithRetry(
        request: () async {
          final querySnapshot = await _getUserDecisionsCollection(userId)
              .orderBy('updatedAt', descending: true)
              .get();

          return querySnapshot.docs
              .map((doc) => DecisionDTO.fromFirestore(doc).toEntity())
              .toList();
        },
      );

      // Cache the results for offline access
      for (final decision in decisions) {
        await _cacheManager.cacheDecision(decision);
      }

      return decisions;
    } on NetworkException catch (e) {
      // If network fails, try to return cached data
      final cachedDecisions = await _cacheManager.getCachedUserDecisions(userId);
      if (cachedDecisions.isNotEmpty) {
        return cachedDecisions;
      }
      throw Exception('Failed to retrieve user decisions: ${e.userFriendlyMessage}');
    } on FirebaseException catch (e) {
      throw NetworkException(
        'Failed to retrieve user decisions: ${e.message}',
        type: NetworkErrorType.serverError,
      );
    } catch (e) {
      throw Exception('Failed to retrieve user decisions: $e');
    }
  }

  @override
  Future<Decision> createDecision(Decision decision) async {
    try {
      // Validate the decision
      final validationError = decision.validate();
      if (validationError != null) {
        throw ArgumentError('Invalid decision: $validationError');
      }

      if (decision.userId.trim().isEmpty) {
        throw ArgumentError('Decision must have a valid user ID');
      }

      // Create DTO with current timestamps
      final now = Timestamp.now();
      final decisionDto = DecisionDTO.fromEntity(decision).copyWith(
        createdAt: now,
        updatedAt: now,
      );

      // Check if we're online
      final isConnected = await _networkHandler.isConnected();
      
      if (!isConnected) {
        // Store locally and queue for sync
        final localDecision = decisionDto.copyWith(id: _generateLocalId()).toEntity();
        await _cacheManager.cacheDecision(localDecision);
        await _cacheManager.markDecisionDirty(localDecision.id);
        await _cacheManager.queueSyncOperation(SyncOperation(
          id: _generateLocalId(),
          type: SyncOperationType.create,
          decisionId: localDecision.id,
          data: localDecision.toJson(),
          createdAt: DateTime.now(),
          retryCount: 0,
        ));
        return localDecision;
      }

      // Execute with retry logic
      final createdDecision = await _networkHandler.executeWithRetry(
        request: () async {
          final docRef = await _getUserDecisionsCollection(decision.userId)
              .add(decisionDto.toFirestore());

          return decisionDto.copyWith(id: docRef.id).toEntity();
        },
      );

      // Cache the created decision
      await _cacheManager.cacheDecision(createdDecision);

      return createdDecision;
    } on NetworkException catch (e) {
      throw Exception('Failed to create decision: ${e.userFriendlyMessage}');
    } on FirebaseException catch (e) {
      throw NetworkException(
        'Failed to create decision: ${e.message}',
        type: NetworkErrorType.serverError,
      );
    } catch (e) {
      if (e is ArgumentError) rethrow;
      throw Exception('Failed to create decision: $e');
    }
  }

  @override
  Future<Decision> updateDecision(Decision decision) async {
    try {
      // Validate the decision
      final validationError = decision.validate();
      if (validationError != null) {
        throw ArgumentError('Invalid decision: $validationError');
      }

      if (decision.id.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty for updates');
      }

      if (decision.userId.trim().isEmpty) {
        throw ArgumentError('Decision must have a valid user ID');
      }

      // Create DTO with updated timestamp
      final decisionDto = DecisionDTO.fromEntity(decision).copyWith(
        updatedAt: Timestamp.now(),
      );

      // Check if we're online
      final isConnected = await _networkHandler.isConnected();
      
      if (!isConnected) {
        // Store locally and queue for sync
        await _cacheManager.cacheDecision(decision);
        await _cacheManager.markDecisionDirty(decision.id);
        await _cacheManager.queueSyncOperation(SyncOperation(
          id: _generateLocalId(),
          type: SyncOperationType.update,
          decisionId: decision.id,
          data: decision.toJson(),
          createdAt: DateTime.now(),
          retryCount: 0,
        ));
        return decision;
      }

      // Execute with retry logic
      final updatedDecision = await _networkHandler.executeWithRetry(
        request: () async {
          final docRef = _getUserDecisionsCollection(decision.userId).doc(decision.id);
          final docSnapshot = await docRef.get();
          
          if (!docSnapshot.exists) {
            throw StateError('Decision with ID ${decision.id} does not exist');
          }

          await docRef.update(decisionDto.toFirestore());
          return decisionDto.toEntity();
        },
      );

      // Cache the updated decision
      await _cacheManager.cacheDecision(updatedDecision);

      return updatedDecision;
    } on NetworkException catch (e) {
      throw Exception('Failed to update decision: ${e.userFriendlyMessage}');
    } on FirebaseException catch (e) {
      throw NetworkException(
        'Failed to update decision: ${e.message}',
        type: NetworkErrorType.serverError,
      );
    } catch (e) {
      if (e is ArgumentError || e is StateError) rethrow;
      throw Exception('Failed to update decision: $e');
    }
  }

  @override
  Future<void> deleteDecision(String decisionId) async {
    try {
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      // We need to find the decision across all users since we don't have userId
      // This is a limitation of the current interface design
      // In a real implementation, we'd want to pass userId or get it from auth context
      
      // For now, we'll search through users collection
      // This is not efficient but works for the interface requirement
      final usersSnapshot = await _firestore.collection('users').get();
      
      bool found = false;
      for (final userDoc in usersSnapshot.docs) {
        final decisionDoc = await userDoc.reference
            .collection('decisions')
            .doc(decisionId)
            .get();
            
        if (decisionDoc.exists) {
          await decisionDoc.reference.delete();
          found = true;
          break;
        }
      }

      // Note: We don't throw an error if not found, as per the interface contract
      // "Completes successfully if the decision was deleted or didn't exist"
    } on FirebaseException catch (e) {
      throw Exception('Failed to delete decision: ${e.message}');
    } catch (e) {
      if (e is ArgumentError) rethrow;
      throw Exception('Failed to delete decision: $e');
    }
  }

  @override
  Future<Decision> getDecision(String decisionId) async {
    try {
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      // Similar limitation as deleteDecision - we need to search across users
      final usersSnapshot = await _firestore.collection('users').get();
      
      for (final userDoc in usersSnapshot.docs) {
        final decisionDoc = await userDoc.reference
            .collection('decisions')
            .doc(decisionId)
            .get();
            
        if (decisionDoc.exists) {
          return DecisionDTO.fromFirestore(decisionDoc).toEntity();
        }
      }

      throw StateError('Decision with ID $decisionId does not exist');
    } on FirebaseException catch (e) {
      throw Exception('Failed to retrieve decision: ${e.message}');
    } catch (e) {
      if (e is ArgumentError || e is StateError) rethrow;
      throw Exception('Failed to retrieve decision: $e');
    }
  }

  @override
  Stream<Decision> watchDecision(String decisionId) {
    try {
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      // This is a complex implementation due to the interface limitation
      // We need to find which user owns this decision first
      return _findAndWatchDecision(decisionId);
    } catch (e) {
      throw Exception('Failed to watch decision: $e');
    }
  }

  /// Helper method to find and watch a decision across all users
  Stream<Decision> _findAndWatchDecision(String decisionId) async* {
    // First, find which user owns this decision
    final usersSnapshot = await _firestore.collection('users').get();
    
    String? ownerUserId;
    for (final userDoc in usersSnapshot.docs) {
      final decisionDoc = await userDoc.reference
          .collection('decisions')
          .doc(decisionId)
          .get();
          
      if (decisionDoc.exists) {
        ownerUserId = userDoc.id;
        break;
      }
    }

    if (ownerUserId == null) {
      throw StateError('Decision with ID $decisionId does not exist');
    }

    // Now watch the specific decision
    yield* _getUserDecisionsCollection(ownerUserId)
        .doc(decisionId)
        .snapshots()
        .map((docSnapshot) {
          if (!docSnapshot.exists) {
            throw StateError('Decision was deleted');
          }
          return DecisionDTO.fromFirestore(docSnapshot).toEntity();
        });
  }

  @override
  Future<bool> decisionExists(String decisionId) async {
    try {
      if (decisionId.trim().isEmpty) {
        return false;
      }

      // Search across all users
      final usersSnapshot = await _firestore.collection('users').get();
      
      for (final userDoc in usersSnapshot.docs) {
        final decisionDoc = await userDoc.reference
            .collection('decisions')
            .doc(decisionId)
            .get();
            
        if (decisionDoc.exists) {
          return true;
        }
      }

      return false;
    } on FirebaseException catch (e) {
      throw Exception('Failed to check decision existence: ${e.message}');
    } catch (e) {
      throw Exception('Failed to check decision existence: $e');
    }
  }

  /// Helper method to generate local IDs for offline operations
  String _generateLocalId() {
    return 'local_${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000).toString().padLeft(3, '0')}';
  }

  /// Synchronizes pending offline changes with Firestore
  Future<void> synchronizePendingChanges() async {
    final isConnected = await _networkHandler.isConnected();
    if (!isConnected) {
      return; // Can't sync while offline
    }

    final pendingOperations = await _cacheManager.getPendingSyncOperations();
    
    for (final operation in pendingOperations) {
      try {
        await _executeSyncOperation(operation);
        await _cacheManager.removeSyncOperation(operation.id);
      } catch (e) {
        // Increment retry count and continue with next operation
        await _cacheManager.incrementSyncRetryCount(operation.id);
        
        // Remove operations that have failed too many times
        if (operation.retryCount >= 5) {
          await _cacheManager.removeSyncOperation(operation.id);
        }
      }
    }
  }

  /// Executes a single sync operation
  Future<void> _executeSyncOperation(SyncOperation operation) async {
    final decision = Decision.fromJson(operation.data);
    
    switch (operation.type) {
      case SyncOperationType.create:
        await _networkHandler.executeWithRetry(
          request: () async {
            final docRef = await _getUserDecisionsCollection(decision.userId)
                .add(DecisionDTO.fromEntity(decision).toFirestore());
            
            // Update local cache with server ID
            final updatedDecision = decision.copyWith(id: docRef.id);
            await _cacheManager.cacheDecision(updatedDecision);
            await _cacheManager.markDecisionClean(updatedDecision.id);
          },
        );
        break;
        
      case SyncOperationType.update:
        await _networkHandler.executeWithRetry(
          request: () async {
            final docRef = _getUserDecisionsCollection(decision.userId).doc(decision.id);
            final docSnapshot = await docRef.get();
            
            if (docSnapshot.exists) {
              // Check for conflicts with remote version
              final remoteDecision = DecisionDTO.fromFirestore(docSnapshot).toEntity();
              final hasConflicts = await _cacheManager.hasConflictsWith(decision, remoteDecision);
              
              if (hasConflicts) {
                // Resolve conflicts using smart merge strategy
                final resolution = await _cacheManager.resolveConflict(
                  localDecision: decision,
                  remoteDecision: remoteDecision,
                  strategy: ConflictResolutionStrategy.smartMerge,
                );
                
                // Update with resolved decision
                await docRef.update(DecisionDTO.fromEntity(resolution.resolvedDecision).toFirestore());
                await _cacheManager.markDecisionClean(resolution.resolvedDecision.id);
              } else {
                // No conflicts, proceed with normal update
                await docRef.update(DecisionDTO.fromEntity(decision).toFirestore());
                await _cacheManager.markDecisionClean(decision.id);
              }
            } else {
              // Document doesn't exist remotely, treat as create
              await docRef.set(DecisionDTO.fromEntity(decision).toFirestore());
              await _cacheManager.markDecisionClean(decision.id);
            }
          },
        );
        break;
        
      case SyncOperationType.delete:
        await _networkHandler.executeWithRetry(
          request: () async {
            final docRef = _getUserDecisionsCollection(decision.userId).doc(decision.id);
            await docRef.delete();
            await _cacheManager.removeCachedDecision(decision.id);
          },
        );
        break;
    }
  }

  /// Helper method to delete a decision for a specific user
  /// This is more efficient than the interface method when userId is known
  Future<void> deleteUserDecision(String userId, String decisionId) async {
    try {
      if (userId.trim().isEmpty) {
        throw ArgumentError('User ID cannot be empty');
      }
      
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      await _getUserDecisionsCollection(userId).doc(decisionId).delete();
    } on FirebaseException catch (e) {
      throw Exception('Failed to delete user decision: ${e.message}');
    } catch (e) {
      if (e is ArgumentError) rethrow;
      throw Exception('Failed to delete user decision: $e');
    }
  }

  /// Helper method to get a decision for a specific user
  /// This is more efficient than the interface method when userId is known
  Future<Decision> getUserDecision(String userId, String decisionId) async {
    try {
      if (userId.trim().isEmpty) {
        throw ArgumentError('User ID cannot be empty');
      }
      
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      final docSnapshot = await _getUserDecisionsCollection(userId)
          .doc(decisionId)
          .get();

      if (!docSnapshot.exists) {
        throw StateError('Decision with ID $decisionId does not exist for user $userId');
      }

      return DecisionDTO.fromFirestore(docSnapshot).toEntity();
    } on FirebaseException catch (e) {
      throw Exception('Failed to retrieve user decision: ${e.message}');
    } catch (e) {
      if (e is ArgumentError || e is StateError) rethrow;
      throw Exception('Failed to retrieve user decision: $e');
    }
  }

  /// Helper method to watch a decision for a specific user
  /// This is more efficient than the interface method when userId is known
  Stream<Decision> watchUserDecision(String userId, String decisionId) {
    try {
      if (userId.trim().isEmpty) {
        throw ArgumentError('User ID cannot be empty');
      }
      
      if (decisionId.trim().isEmpty) {
        throw ArgumentError('Decision ID cannot be empty');
      }

      return _getUserDecisionsCollection(userId)
          .doc(decisionId)
          .snapshots()
          .map((docSnapshot) {
            if (!docSnapshot.exists) {
              throw StateError('Decision was deleted or does not exist');
            }
            return DecisionDTO.fromFirestore(docSnapshot).toEntity();
          });
    } catch (e) {
      throw Exception('Failed to watch user decision: $e');
    }
  }

  /// Performs a full synchronization of all cached decisions with conflict resolution
  /// 
  /// This method compares all locally cached decisions with their remote versions
  /// and resolves any conflicts that may have occurred during offline usage.
  /// 
  /// [userId] - The ID of the user whose decisions to synchronize
  /// [strategy] - The conflict resolution strategy to use
  /// 
  /// Returns a summary of the synchronization results
  Future<SyncResult> performFullSync({
    required String userId,
    ConflictResolutionStrategy strategy = ConflictResolutionStrategy.smartMerge,
  }) async {
    try {
      if (userId.trim().isEmpty) {
        throw ArgumentError('User ID cannot be empty');
      }

      final isConnected = await _networkHandler.isConnected();
      if (!isConnected) {
        throw NetworkException(
          'Cannot perform full sync while offline',
          type: NetworkErrorType.noConnection,
        );
      }

      // Get all locally cached decisions for the user
      final cachedDecisions = await _cacheManager.getCachedUserDecisions(userId);
      
      // Get all remote decisions for the user
      final remoteDecisions = await _networkHandler.executeWithRetry(
        request: () async {
          final querySnapshot = await _getUserDecisionsCollection(userId)
              .orderBy('updatedAt', descending: true)
              .get();

          return querySnapshot.docs
              .map((doc) => DecisionDTO.fromFirestore(doc).toEntity())
              .toList();
        },
      );

      final syncResult = SyncResult();
      
      // Create maps for easier lookup
      final cachedMap = {for (final decision in cachedDecisions) decision.id: decision};
      final remoteMap = {for (final decision in remoteDecisions) decision.id: decision};
      
      // Get all unique decision IDs
      final allDecisionIds = {...cachedMap.keys, ...remoteMap.keys};
      
      for (final decisionId in allDecisionIds) {
        final cachedDecision = cachedMap[decisionId];
        final remoteDecision = remoteMap[decisionId];
        
        if (cachedDecision != null && remoteDecision != null) {
          // Decision exists in both versions - check for conflicts
          final hasConflicts = await _cacheManager.hasConflictsWith(cachedDecision, remoteDecision);
          
          if (hasConflicts) {
            // Resolve conflicts
            final resolution = await _cacheManager.resolveConflict(
              localDecision: cachedDecision,
              remoteDecision: remoteDecision,
              strategy: strategy,
            );
            
            // Update remote with resolved version
            await _networkHandler.executeWithRetry(
              request: () async {
                final docRef = _getUserDecisionsCollection(userId).doc(decisionId);
                await docRef.update(DecisionDTO.fromEntity(resolution.resolvedDecision).toFirestore());
              },
            );
            
            await _cacheManager.markDecisionClean(decisionId);
            syncResult.conflictsResolved++;
            syncResult.resolvedConflicts.add(resolution);
          } else {
            // No conflicts, but check if local is newer
            if (cachedDecision.updatedAt.isAfter(remoteDecision.updatedAt)) {
              // Local is newer, update remote
              await _networkHandler.executeWithRetry(
                request: () async {
                  final docRef = _getUserDecisionsCollection(userId).doc(decisionId);
                  await docRef.update(DecisionDTO.fromEntity(cachedDecision).toFirestore());
                },
              );
              await _cacheManager.markDecisionClean(decisionId);
              syncResult.localUpdatesApplied++;
            } else if (remoteDecision.updatedAt.isAfter(cachedDecision.updatedAt)) {
              // Remote is newer, update local
              await _cacheManager.cacheDecision(remoteDecision);
              syncResult.remoteUpdatesReceived++;
            }
            // If timestamps are equal, no action needed
          }
        } else if (cachedDecision != null) {
          // Decision only exists locally (created offline)
          await _networkHandler.executeWithRetry(
            request: () async {
              final docRef = await _getUserDecisionsCollection(userId)
                  .add(DecisionDTO.fromEntity(cachedDecision).toFirestore());
              
              // Update local cache with server ID
              final updatedDecision = cachedDecision.copyWith(id: docRef.id);
              await _cacheManager.cacheDecision(updatedDecision);
              await _cacheManager.markDecisionClean(updatedDecision.id);
            },
          );
          syncResult.localCreationsUploaded++;
        } else if (remoteDecision != null) {
          // Decision only exists remotely (created by another client)
          await _cacheManager.cacheDecision(remoteDecision);
          syncResult.remoteCreationsDownloaded++;
        }
      }
      
      // Process any remaining sync queue operations
      await synchronizePendingChanges();
      
      syncResult.completed = true;
      syncResult.completedAt = DateTime.now();
      
      return syncResult;
    } on NetworkException catch (e) {
      throw Exception('Failed to perform full sync: ${e.userFriendlyMessage}');
    } catch (e) {
      if (e is ArgumentError) rethrow;
      throw Exception('Failed to perform full sync: $e');
    }
  }
}

/// Result of a full synchronization operation
class SyncResult {
  int conflictsResolved = 0;
  int localUpdatesApplied = 0;
  int remoteUpdatesReceived = 0;
  int localCreationsUploaded = 0;
  int remoteCreationsDownloaded = 0;
  bool completed = false;
  DateTime? completedAt;
  final List<ConflictResolution> resolvedConflicts = [];
  
  /// Gets a summary of the sync operation
  String get summary {
    final parts = <String>[];
    
    if (conflictsResolved > 0) {
      parts.add('$conflictsResolved conflicts resolved');
    }
    if (localUpdatesApplied > 0) {
      parts.add('$localUpdatesApplied local updates applied');
    }
    if (remoteUpdatesReceived > 0) {
      parts.add('$remoteUpdatesReceived remote updates received');
    }
    if (localCreationsUploaded > 0) {
      parts.add('$localCreationsUploaded local creations uploaded');
    }
    if (remoteCreationsDownloaded > 0) {
      parts.add('$remoteCreationsDownloaded remote creations downloaded');
    }
    
    if (parts.isEmpty) {
      return 'No changes to synchronize';
    }
    
    return parts.join(', ');
  }
  
  /// Total number of operations performed
  int get totalOperations {
    return conflictsResolved + localUpdatesApplied + remoteUpdatesReceived + 
           localCreationsUploaded + remoteCreationsDownloaded;
  }
  
  @override
  String toString() {
    return 'SyncResult(completed: $completed, operations: $totalOperations, summary: $summary)';
  }
}