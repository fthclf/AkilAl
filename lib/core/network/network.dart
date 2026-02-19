/// Network utilities and services for the AI Decision Assistant
/// 
/// This file exports all network-related services including:
/// - Network error handling with exponential backoff
/// - Offline data caching and synchronization
/// - Conflict resolution for concurrent edits
/// - High-level offline sync management
library;

export 'network_error_handler.dart';
export 'offline_cache_manager.dart';
export 'conflict_resolution_service.dart';
export 'offline_sync_service.dart';