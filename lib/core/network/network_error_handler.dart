/// Network error handling utilities with exponential backoff and offline mode support
/// 
/// This module provides comprehensive network error handling including:
/// - Exponential backoff for API requests
/// - Offline mode detection and caching
/// - User-friendly error messages
/// - Retry mechanisms with configurable limits
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;

/// Network error handler with exponential backoff and offline support
class NetworkErrorHandler {
  static const int _defaultMaxRetries = 3;
  static const int _defaultBaseDelayMs = 500;
  static const double _defaultBackoffMultiplier = 2.0;
  static const int _defaultMaxDelayMs = 30000; // 30 seconds
  
  final Connectivity _connectivity;
  final Random _random;
  
  NetworkErrorHandler({
    Connectivity? connectivity,
    Random? random,
  }) : _connectivity = connectivity ?? Connectivity(),
       _random = random ?? Random();

  /// Executes a network request with exponential backoff retry logic
  /// 
  /// [request] - Function that performs the network request
  /// [maxRetries] - Maximum number of retry attempts
  /// [baseDelayMs] - Base delay in milliseconds for exponential backoff
  /// [backoffMultiplier] - Multiplier for exponential backoff
  /// [maxDelayMs] - Maximum delay between retries
  /// [retryCondition] - Optional condition to determine if retry should occur
  /// 
  /// Returns the result of the successful request
  /// Throws [NetworkException] if all retries fail
  Future<T> executeWithRetry<T>({
    required Future<T> Function() request,
    int maxRetries = _defaultMaxRetries,
    int baseDelayMs = _defaultBaseDelayMs,
    double backoffMultiplier = _defaultBackoffMultiplier,
    int maxDelayMs = _defaultMaxDelayMs,
    bool Function(Exception)? retryCondition,
  }) async {
    if (maxRetries < 0) {
      throw ArgumentError('maxRetries must be non-negative');
    }

    Exception? lastException;
    
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        // Check connectivity before making request
        if (attempt > 0) {
          final connected = await isConnected();
          if (!connected) {
            throw NetworkException(
              'No internet connection available',
              type: NetworkErrorType.noConnection,
            );
          }
        }
        
        return await request();
      } catch (e) {
        final exception = e is Exception ? e : Exception(e.toString());
        lastException = exception;
        
        // Don't retry if this is the last attempt
        if (attempt == maxRetries) {
          break;
        }
        
        // Check if we should retry this exception
        if (retryCondition != null && !retryCondition(exception)) {
          break;
        }
        
        // Don't retry certain types of errors
        if (!_shouldRetry(exception)) {
          break;
        }
        
        // Calculate delay with exponential backoff and jitter
        final delay = _calculateDelay(
          attempt: attempt,
          baseDelayMs: baseDelayMs,
          backoffMultiplier: backoffMultiplier,
          maxDelayMs: maxDelayMs,
        );
        
        await Future.delayed(Duration(milliseconds: delay));
      }
    }
    
    // All retries failed, throw the last exception wrapped in NetworkException
    throw _wrapException(lastException!, maxRetries);
  }

  /// Checks if the device has an active internet connection
  Future<bool> isConnected() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      
      // If no connectivity, return false immediately
      if (connectivityResult.contains(ConnectivityResult.none)) {
        return false;
      }
      
      // Test actual internet connectivity with a quick HTTP request
      return await _testInternetConnection();
    } catch (e) {
      return false;
    }
  }

  /// Gets the current connectivity status
  Future<ConnectivityResult> getConnectivityStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.isNotEmpty ? results.first : ConnectivityResult.none;
    } catch (e) {
      return ConnectivityResult.none;
    }
  }

  /// Stream of connectivity changes
  Stream<ConnectivityResult> get connectivityStream => 
      _connectivity.onConnectivityChanged.map((results) => 
          results.isNotEmpty ? results.first : ConnectivityResult.none);

  /// Determines if an exception should trigger a retry
  bool _shouldRetry(Exception exception) {
    // Don't retry validation errors or client errors
    if (exception is ArgumentError || 
        exception is FormatException ||
        exception is StateError) {
      return false;
    }
    
    // Don't retry HTTP 4xx client errors (except 408, 429)
    if (exception is http.ClientException) {
      // Parse status code if available in message
      final message = exception.message.toLowerCase();
      if (message.contains('400') || message.contains('401') || 
          message.contains('403') || message.contains('404')) {
        return false;
      }
    }
    
    // Retry network errors, timeouts, and server errors
    if (exception is SocketException ||
        exception is TimeoutException ||
        exception is http.ClientException) {
      return true;
    }
    
    // Check for specific error messages that indicate retryable conditions
    final message = exception.toString().toLowerCase();
    if (message.contains('timeout') ||
        message.contains('connection') ||
        message.contains('network') ||
        message.contains('500') ||
        message.contains('502') ||
        message.contains('503') ||
        message.contains('504')) {
      return true;
    }
    
    return false;
  }

  /// Calculates delay for exponential backoff with jitter
  int _calculateDelay({
    required int attempt,
    required int baseDelayMs,
    required double backoffMultiplier,
    required int maxDelayMs,
  }) {
    // Calculate exponential backoff delay
    final exponentialDelay = (baseDelayMs * pow(backoffMultiplier, attempt)).round();
    
    // Apply maximum delay limit
    final cappedDelay = min(exponentialDelay, maxDelayMs);
    
    // Add jitter (±25% of the delay) to avoid thundering herd
    final jitterRange = (cappedDelay * 0.25).round();
    final jitter = _random.nextInt(jitterRange * 2 + 1) - jitterRange;
    
    return max(0, cappedDelay + jitter);
  }

  /// Tests actual internet connectivity with a lightweight HTTP request
  Future<bool> _testInternetConnection() async {
    try {
      final client = http.Client();
      try {
        final response = await client
            .head(Uri.parse('https://www.google.com'))
            .timeout(const Duration(seconds: 5));
        return response.statusCode == 200;
      } finally {
        client.close();
      }
    } catch (e) {
      return false;
    }
  }

  /// Wraps an exception in a NetworkException with appropriate error type
  NetworkException _wrapException(Exception originalException, int maxRetries) {
    if (originalException is NetworkException) {
      return originalException;
    }
    
    // Determine error type based on exception
    NetworkErrorType errorType;
    String message;
    
    if (originalException is SocketException) {
      errorType = NetworkErrorType.noConnection;
      message = 'Unable to connect to the server. Please check your internet connection.';
    } else if (originalException is TimeoutException) {
      errorType = NetworkErrorType.timeout;
      message = 'Request timed out. Please try again.';
    } else if (originalException is http.ClientException) {
      final exceptionMessage = originalException.message.toLowerCase();
      if (exceptionMessage.contains('500') || exceptionMessage.contains('502') ||
          exceptionMessage.contains('503') || exceptionMessage.contains('504')) {
        errorType = NetworkErrorType.serverError;
        message = 'Server is temporarily unavailable. Please try again later.';
      } else {
        errorType = NetworkErrorType.requestFailed;
        message = 'Request failed. Please try again.';
      }
    } else {
      errorType = NetworkErrorType.unknown;
      message = 'An unexpected network error occurred.';
    }
    
    return NetworkException(
      message,
      type: errorType,
      originalException: originalException,
      retryCount: maxRetries,
    );
  }
}

/// Custom exception for network-related errors
class NetworkException implements Exception {
  final String message;
  final NetworkErrorType type;
  final Exception? originalException;
  final int? retryCount;
  
  const NetworkException(
    this.message, {
    required this.type,
    this.originalException,
    this.retryCount,
  });
  
  @override
  String toString() {
    final buffer = StringBuffer('NetworkException: $message');
    if (retryCount != null) {
      buffer.write(' (after $retryCount retries)');
    }
    if (originalException != null) {
      buffer.write('\nCaused by: $originalException');
    }
    return buffer.toString();
  }
  
  /// Gets a user-friendly error message
  String get userFriendlyMessage {
    switch (type) {
      case NetworkErrorType.noConnection:
        return 'No internet connection. Please check your network settings and try again.';
      case NetworkErrorType.timeout:
        return 'The request took too long to complete. Please try again.';
      case NetworkErrorType.serverError:
        return 'The server is temporarily unavailable. Please try again in a few minutes.';
      case NetworkErrorType.requestFailed:
        return 'The request failed. Please check your input and try again.';
      case NetworkErrorType.rateLimited:
        return 'Too many requests. Please wait a moment before trying again.';
      case NetworkErrorType.unknown:
        return 'An unexpected error occurred. Please try again.';
    }
  }
  
  /// Gets suggested actions for the user
  List<String> get suggestedActions {
    switch (type) {
      case NetworkErrorType.noConnection:
        return [
          'Check your internet connection',
          'Try switching between WiFi and mobile data',
          'Restart your network connection',
        ];
      case NetworkErrorType.timeout:
        return [
          'Try again with a better connection',
          'Check if the server is responding',
        ];
      case NetworkErrorType.serverError:
        return [
          'Wait a few minutes and try again',
          'Check if the service is experiencing issues',
        ];
      case NetworkErrorType.requestFailed:
        return [
          'Check your input data',
          'Try again in a moment',
        ];
      case NetworkErrorType.rateLimited:
        return [
          'Wait before making another request',
          'Reduce the frequency of requests',
        ];
      case NetworkErrorType.unknown:
        return [
          'Try again',
          'Restart the app if the problem persists',
        ];
    }
  }
  
  /// Whether this error suggests the user should retry
  bool get canRetry {
    switch (type) {
      case NetworkErrorType.noConnection:
      case NetworkErrorType.timeout:
      case NetworkErrorType.serverError:
      case NetworkErrorType.rateLimited:
      case NetworkErrorType.unknown:
        return true;
      case NetworkErrorType.requestFailed:
        return false;
    }
  }
}

/// Types of network errors
enum NetworkErrorType {
  noConnection,
  timeout,
  serverError,
  requestFailed,
  rateLimited,
  unknown,
}

/// Network status information
class NetworkStatus {
  final bool isConnected;
  final ConnectivityResult connectivityType;
  final DateTime lastChecked;
  
  const NetworkStatus({
    required this.isConnected,
    required this.connectivityType,
    required this.lastChecked,
  });
  
  /// Whether the connection is via WiFi
  bool get isWiFi => connectivityType == ConnectivityResult.wifi;
  
  /// Whether the connection is via mobile data
  bool get isMobile => connectivityType == ConnectivityResult.mobile;
  
  /// Whether there's no connection
  bool get isOffline => connectivityType == ConnectivityResult.none || !isConnected;
  
  @override
  String toString() {
    return 'NetworkStatus(isConnected: $isConnected, type: $connectivityType, lastChecked: $lastChecked)';
  }
}