/// Application logging system
/// 
/// This file provides a comprehensive logging system with privacy protection,
/// performance monitoring, and debug utilities for development.

import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Log levels for different types of messages
enum LogLevel {
  debug,
  info,
  warning,
  error,
  critical,
}

/// Log categories for organizing log messages
enum LogCategory {
  auth,
  decision,
  ai,
  network,
  database,
  ui,
  performance,
  error,
  security,
}

/// Main application logger
class AppLogger {
  static final AppLogger _instance = AppLogger._internal();
  factory AppLogger() => _instance;
  AppLogger._internal();
  
  final List<LogEntry> _logs = [];
  final StreamController<LogEntry> _logStreamController = StreamController.broadcast();
  
  /// Maximum number of logs to keep in memory
  static const int maxLogEntries = 1000;
  
  /// Stream of log entries for real-time monitoring
  Stream<LogEntry> get logStream => _logStreamController.stream;
  
  /// Gets all log entries
  List<LogEntry> get logs => List.unmodifiable(_logs);
  
  /// Logs a debug message
  static void debug(
    String message, {
    LogCategory category = LogCategory.ui,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
  }) {
    _instance._log(LogLevel.debug, message, category, data, stackTrace);
  }
  
  /// Logs an info message
  static void info(
    String message, {
    LogCategory category = LogCategory.ui,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
  }) {
    _instance._log(LogLevel.info, message, category, data, stackTrace);
  }
  
  /// Logs a warning message
  static void warning(
    String message, {
    LogCategory category = LogCategory.ui,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
  }) {
    _instance._log(LogLevel.warning, message, category, data, stackTrace);
  }
  
  /// Logs an error message
  static void error(
    String message, {
    LogCategory category = LogCategory.error,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
    Object? exception,
  }) {
    final errorData = <String, dynamic>{
      if (data != null) ...data,
      if (exception != null) 'exception': exception.toString(),
    };
    _instance._log(LogLevel.error, message, category, errorData, stackTrace);
  }
  
  /// Logs a critical error message
  static void critical(
    String message, {
    LogCategory category = LogCategory.error,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
    Object? exception,
  }) {
    final errorData = <String, dynamic>{
      if (data != null) ...data,
      if (exception != null) 'exception': exception.toString(),
    };
    _instance._log(LogLevel.critical, message, category, errorData, stackTrace);
  }
  
  /// Logs authentication events
  static void auth(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, dynamic>? data,
  }) {
    // Remove sensitive data for privacy
    final sanitizedData = _sanitizeAuthData(data);
    _instance._log(level, message, LogCategory.auth, sanitizedData, null);
  }
  
  /// Logs decision-related events
  static void decision(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, dynamic>? data,
  }) {
    _instance._log(level, message, LogCategory.decision, data, null);
  }
  
  /// Logs AI service events
  static void ai(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, dynamic>? data,
  }) {
    // Remove sensitive AI data for privacy
    final sanitizedData = _sanitizeAIData(data);
    _instance._log(level, message, LogCategory.ai, sanitizedData, null);
  }
  
  /// Logs network events
  static void network(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, dynamic>? data,
  }) {
    // Remove sensitive network data for privacy
    final sanitizedData = _sanitizeNetworkData(data);
    _instance._log(level, message, LogCategory.network, sanitizedData, null);
  }
  
  /// Logs performance metrics
  static void performance(
    String message, {
    Map<String, dynamic>? metrics,
  }) {
    _instance._log(LogLevel.info, message, LogCategory.performance, metrics, null);
  }
  
  /// Logs database events
  static void database(
    String message, {
    LogLevel level = LogLevel.info,
    Map<String, dynamic>? data,
  }) {
    // Remove sensitive database data for privacy
    final sanitizedData = _sanitizeDatabaseData(data);
    _instance._log(level, message, LogCategory.database, sanitizedData, null);
  }
  
  /// Internal logging method
  void _log(
    LogLevel level,
    String message,
    LogCategory category,
    Map<String, dynamic>? data,
    StackTrace? stackTrace,
  ) {
    final entry = LogEntry(
      timestamp: DateTime.now(),
      level: level,
      category: category,
      message: message,
      data: data,
      stackTrace: stackTrace,
    );
    
    // Add to memory logs
    _logs.add(entry);
    
    // Maintain max log entries
    if (_logs.length > maxLogEntries) {
      _logs.removeAt(0);
    }
    
    // Emit to stream
    _logStreamController.add(entry);
    
    // Print to console in debug mode
    if (kDebugMode) {
      _printToConsole(entry);
    }
    
    // Write to file in release mode (if needed)
    if (kReleaseMode && (level == LogLevel.error || level == LogLevel.critical)) {
      _writeToFile(entry);
    }
  }
  
  /// Prints log entry to console
  void _printToConsole(LogEntry entry) {
    final timestamp = entry.timestamp.toIso8601String();
    final level = entry.level.name.toUpperCase();
    final category = entry.category.name.toUpperCase();
    
    String output = '[$timestamp] [$level] [$category] ${entry.message}';
    
    if (entry.data != null && entry.data!.isNotEmpty) {
      output += '\n  Data: ${jsonEncode(entry.data)}';
    }
    
    if (entry.stackTrace != null) {
      output += '\n  Stack: ${entry.stackTrace.toString()}';
    }
    
    // Use different print methods based on level
    switch (entry.level) {
      case LogLevel.debug:
        debugPrint(output);
        break;
      case LogLevel.info:
        debugPrint(output);
        break;
      case LogLevel.warning:
        debugPrint('⚠️ $output');
        break;
      case LogLevel.error:
        debugPrint('❌ $output');
        break;
      case LogLevel.critical:
        debugPrint('🚨 $output');
        break;
    }
  }
  
  /// Writes log entry to file (for critical errors in release mode)
  Future<void> _writeToFile(LogEntry entry) async {
    try {
      // This would typically write to a secure log file
      // Implementation depends on platform and requirements
      debugPrint('Would write to log file: ${entry.message}');
    } catch (e) {
      // Fail silently to avoid recursive logging
    }
  }
  
  /// Sanitizes authentication data to remove sensitive information
  static Map<String, dynamic>? _sanitizeAuthData(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    final sanitized = Map<String, dynamic>.from(data);
    
    // Remove sensitive fields
    sanitized.remove('password');
    sanitized.remove('token');
    sanitized.remove('refreshToken');
    sanitized.remove('apiKey');
    
    // Mask email addresses
    if (sanitized.containsKey('email')) {
      final email = sanitized['email'] as String?;
      if (email != null && email.contains('@')) {
        final parts = email.split('@');
        sanitized['email'] = '${parts[0].substring(0, 1)}***@${parts[1]}';
      }
    }
    
    return sanitized;
  }
  
  /// Sanitizes AI data to remove sensitive information
  static Map<String, dynamic>? _sanitizeAIData(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    final sanitized = Map<String, dynamic>.from(data);
    
    // Remove API keys and tokens
    sanitized.remove('apiKey');
    sanitized.remove('token');
    sanitized.remove('authorization');
    
    // Truncate long prompts for privacy
    if (sanitized.containsKey('prompt')) {
      final prompt = sanitized['prompt'] as String?;
      if (prompt != null && prompt.length > 100) {
        sanitized['prompt'] = '${prompt.substring(0, 100)}... [truncated]';
      }
    }
    
    return sanitized;
  }
  
  /// Sanitizes network data to remove sensitive information
  static Map<String, dynamic>? _sanitizeNetworkData(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    final sanitized = Map<String, dynamic>.from(data);
    
    // Remove sensitive headers
    if (sanitized.containsKey('headers')) {
      final headers = sanitized['headers'] as Map<String, dynamic>?;
      if (headers != null) {
        final sanitizedHeaders = Map<String, dynamic>.from(headers);
        sanitizedHeaders.remove('Authorization');
        sanitizedHeaders.remove('Cookie');
        sanitizedHeaders.remove('X-API-Key');
        sanitized['headers'] = sanitizedHeaders;
      }
    }
    
    // Remove request/response bodies if they're large
    if (sanitized.containsKey('body')) {
      final body = sanitized['body'];
      if (body is String && body.length > 500) {
        sanitized['body'] = '[body truncated - ${body.length} characters]';
      }
    }
    
    return sanitized;
  }
  
  /// Sanitizes database data to remove sensitive information
  static Map<String, dynamic>? _sanitizeDatabaseData(Map<String, dynamic>? data) {
    if (data == null) return null;
    
    final sanitized = Map<String, dynamic>.from(data);
    
    // Remove connection strings and credentials
    sanitized.remove('connectionString');
    sanitized.remove('password');
    sanitized.remove('credentials');
    
    return sanitized;
  }
  
  /// Clears all logs
  static void clearLogs() {
    _instance._logs.clear();
  }
  
  /// Gets logs by level
  static List<LogEntry> getLogsByLevel(LogLevel level) {
    return _instance._logs.where((log) => log.level == level).toList();
  }
  
  /// Gets logs by category
  static List<LogEntry> getLogsByCategory(LogCategory category) {
    return _instance._logs.where((log) => log.category == category).toList();
  }
  
  /// Gets logs within a time range
  static List<LogEntry> getLogsByTimeRange(DateTime start, DateTime end) {
    return _instance._logs.where((log) => 
        log.timestamp.isAfter(start) && log.timestamp.isBefore(end)).toList();
  }
  
  /// Exports logs as JSON string
  static String exportLogsAsJson() {
    final logsData = _instance._logs.map((log) => log.toJson()).toList();
    return jsonEncode(logsData);
  }
  
  /// Disposes the logger
  static void dispose() {
    _instance._logStreamController.close();
  }
}

/// Represents a single log entry
class LogEntry {
  final DateTime timestamp;
  final LogLevel level;
  final LogCategory category;
  final String message;
  final Map<String, dynamic>? data;
  final StackTrace? stackTrace;
  
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.category,
    required this.message,
    this.data,
    this.stackTrace,
  });
  
  /// Converts log entry to JSON
  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp.toIso8601String(),
      'level': level.name,
      'category': category.name,
      'message': message,
      if (data != null) 'data': data,
      if (stackTrace != null) 'stackTrace': stackTrace.toString(),
    };
  }
  
  /// Creates log entry from JSON
  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      timestamp: DateTime.parse(json['timestamp']),
      level: LogLevel.values.firstWhere((e) => e.name == json['level']),
      category: LogCategory.values.firstWhere((e) => e.name == json['category']),
      message: json['message'],
      data: json['data'],
      stackTrace: json['stackTrace'] != null 
          ? StackTrace.fromString(json['stackTrace'])
          : null,
    );
  }
  
  @override
  String toString() {
    return 'LogEntry(${timestamp.toIso8601String()}, ${level.name}, ${category.name}, $message)';
  }
}

/// Performance monitoring utilities
class PerformanceMonitor {
  static final Map<String, DateTime> _startTimes = {};
  static final Map<String, List<Duration>> _measurements = {};
  
  /// Starts timing an operation
  static void startTiming(String operationName) {
    _startTimes[operationName] = DateTime.now();
  }
  
  /// Ends timing an operation and logs the result
  static void endTiming(String operationName) {
    final startTime = _startTimes[operationName];
    if (startTime == null) {
      AppLogger.warning('No start time found for operation: $operationName');
      return;
    }
    
    final duration = DateTime.now().difference(startTime);
    _startTimes.remove(operationName);
    
    // Store measurement
    _measurements.putIfAbsent(operationName, () => []).add(duration);
    
    // Log performance
    AppLogger.performance(
      'Operation completed: $operationName',
      metrics: {
        'duration_ms': duration.inMilliseconds,
        'operation': operationName,
      },
    );
  }
  
  /// Times a function execution
  static T timeFunction<T>(String operationName, T Function() function) {
    startTiming(operationName);
    try {
      return function();
    } finally {
      endTiming(operationName);
    }
  }
  
  /// Times an async function execution
  static Future<T> timeAsyncFunction<T>(
    String operationName, 
    Future<T> Function() function,
  ) async {
    startTiming(operationName);
    try {
      return await function();
    } finally {
      endTiming(operationName);
    }
  }
  
  /// Gets performance statistics for an operation
  static Map<String, dynamic>? getPerformanceStats(String operationName) {
    final measurements = _measurements[operationName];
    if (measurements == null || measurements.isEmpty) return null;
    
    final durations = measurements.map((d) => d.inMilliseconds).toList();
    durations.sort();
    
    return {
      'operation': operationName,
      'count': durations.length,
      'min_ms': durations.first,
      'max_ms': durations.last,
      'avg_ms': durations.reduce((a, b) => a + b) / durations.length,
      'median_ms': durations[durations.length ~/ 2],
    };
  }
  
  /// Gets all performance statistics
  static Map<String, Map<String, dynamic>> getAllPerformanceStats() {
    final stats = <String, Map<String, dynamic>>{};
    for (final operation in _measurements.keys) {
      final operationStats = getPerformanceStats(operation);
      if (operationStats != null) {
        stats[operation] = operationStats;
      }
    }
    return stats;
  }
  
  /// Clears all performance measurements
  static void clearMeasurements() {
    _startTimes.clear();
    _measurements.clear();
  }
}

/// Debug utilities for development
class DebugUtils {
  /// Logs widget build information
  static void logWidgetBuild(String widgetName, [Map<String, dynamic>? data]) {
    if (kDebugMode) {
      AppLogger.debug(
        'Widget built: $widgetName',
        category: LogCategory.ui,
        data: data,
      );
    }
  }
  
  /// Logs navigation events
  static void logNavigation(String from, String to, [Map<String, dynamic>? data]) {
    AppLogger.info(
      'Navigation: $from -> $to',
      category: LogCategory.ui,
      data: data,
    );
  }
  
  /// Logs user interactions
  static void logUserInteraction(String interaction, [Map<String, dynamic>? data]) {
    AppLogger.info(
      'User interaction: $interaction',
      category: LogCategory.ui,
      data: data,
    );
  }
  
  /// Logs state changes
  static void logStateChange(String stateName, dynamic oldValue, dynamic newValue) {
    AppLogger.debug(
      'State change: $stateName',
      category: LogCategory.ui,
      data: {
        'old_value': oldValue?.toString(),
        'new_value': newValue?.toString(),
      },
    );
  }
  
  /// Creates a debug overlay for showing logs
  static Widget createDebugOverlay(Widget child) {
    if (!kDebugMode) return child;
    
    return Stack(
      children: [
        child,
        Positioned(
          top: 50,
          right: 10,
          child: FloatingActionButton.small(
            onPressed: () {
              // Show debug panel
            },
            child: const Icon(Icons.bug_report),
          ),
        ),
      ],
    );
  }
}