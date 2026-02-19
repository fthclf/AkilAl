/// Performance optimization utilities
/// 
/// This file contains utilities for optimizing app performance,
/// including memory management, widget optimization, and caching.

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Performance monitoring and optimization utilities
class PerformanceUtils {
  // Private constructor to prevent instantiation
  PerformanceUtils._();
  
  /// Debounces function calls to prevent excessive executions
  /// 
  /// Useful for search inputs, API calls, and other operations
  /// that should not be triggered on every keystroke.
  static Timer? _debounceTimer;
  
  static void debounce(Duration delay, VoidCallback callback) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, callback);
  }
  
  /// Throttles function calls to limit execution frequency
  /// 
  /// Useful for scroll listeners, resize handlers, and other
  /// high-frequency events.
  static DateTime? _lastThrottleTime;
  
  static void throttle(Duration interval, VoidCallback callback) {
    final now = DateTime.now();
    if (_lastThrottleTime == null || 
        now.difference(_lastThrottleTime!) >= interval) {
      _lastThrottleTime = now;
      callback();
    }
  }
  
  /// Disposes of debounce timer to prevent memory leaks
  static void disposeDebounce() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
  
  /// Optimized list builder for large datasets
  /// 
  /// Uses ListView.builder with proper itemExtent for better performance
  static Widget buildOptimizedList<T>({
    required List<T> items,
    required Widget Function(BuildContext, T, int) itemBuilder,
    double? itemExtent,
    ScrollController? controller,
    EdgeInsets? padding,
    bool shrinkWrap = false,
  }) {
    return ListView.builder(
      controller: controller,
      padding: padding,
      shrinkWrap: shrinkWrap,
      itemExtent: itemExtent,
      itemCount: items.length,
      itemBuilder: (context, index) => itemBuilder(context, items[index], index),
    );
  }
  
  /// Memory-efficient image loading with caching
  static Widget buildOptimizedImage({
    required String imageUrl,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget? placeholder,
    Widget? errorWidget,
  }) {
    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: width?.round(),
      cacheHeight: height?.round(),
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return placeholder ?? 
               Center(
                 child: CircularProgressIndicator(
                   value: loadingProgress.expectedTotalBytes != null
                       ? loadingProgress.cumulativeBytesLoaded /
                         loadingProgress.expectedTotalBytes!
                       : null,
                 ),
               );
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? 
               const Icon(Icons.error, color: Colors.red);
      },
    );
  }
  
  /// Preloads images for better user experience
  static Future<void> preloadImages(
    BuildContext context, 
    List<String> imageUrls,
  ) async {
    final futures = imageUrls.map((url) => 
        precacheImage(NetworkImage(url), context));
    await Future.wait(futures);
  }
  
  /// Optimized text rendering for large text blocks
  static Widget buildOptimizedText(
    String text, {
    TextStyle? style,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) {
    return Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.ellipsis,
      textAlign: textAlign,
      // Optimize text rendering
      textWidthBasis: TextWidthBasis.longestLine,
      textHeightBehavior: const TextHeightBehavior(
        applyHeightToFirstAscent: false,
        applyHeightToLastDescent: false,
      ),
    );
  }
  
  /// Memory usage monitoring (debug mode only)
  static void logMemoryUsage(String context) {
    if (kDebugMode) {
      debugPrint('Memory usage at $context: ${_getMemoryUsage()}');
    }
  }
  
  static String _getMemoryUsage() {
    // This is a simplified memory usage indicator
    // In a real app, you might use more sophisticated monitoring
    return 'Memory monitoring not available in Flutter';
  }
  
  /// Widget tree optimization helpers
  static Widget buildConditionalWidget({
    required bool condition,
    required Widget child,
    Widget? fallback,
  }) {
    return condition ? child : (fallback ?? const SizedBox.shrink());
  }
  
  /// Lazy loading wrapper for expensive widgets
  static Widget buildLazyWidget({
    required Widget Function() builder,
    Widget? placeholder,
  }) {
    return FutureBuilder<Widget>(
      future: Future.microtask(builder),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          return snapshot.data!;
        }
        return placeholder ?? const SizedBox.shrink();
      },
    );
  }
}

/// Mixin for widgets that need performance optimizations
mixin PerformanceOptimizedWidget<T extends StatefulWidget> on State<T> {
  Timer? _debounceTimer;
  
  /// Debounced setState to prevent excessive rebuilds
  void debouncedSetState(VoidCallback fn, [Duration delay = const Duration(milliseconds: 300)]) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, () {
      if (mounted) {
        setState(fn);
      }
    });
  }
  
  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

/// Custom scroll physics for better performance
class OptimizedScrollPhysics extends BouncingScrollPhysics {
  const OptimizedScrollPhysics({super.parent});
  
  @override
  OptimizedScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return OptimizedScrollPhysics(parent: buildParent(ancestor));
  }
  
  @override
  double get minFlingVelocity => 100.0; // Reduced for better control
  
  @override
  double get maxFlingVelocity => 2000.0; // Reduced for better performance
}

/// Cache manager for expensive computations
class ComputationCache<K, V> {
  final Map<K, V> _cache = {};
  final int maxSize;
  
  ComputationCache({this.maxSize = 100});
  
  V? get(K key) => _cache[key];
  
  void put(K key, V value) {
    if (_cache.length >= maxSize) {
      // Remove oldest entry (simple LRU)
      final firstKey = _cache.keys.first;
      _cache.remove(firstKey);
    }
    _cache[key] = value;
  }
  
  void clear() => _cache.clear();
  
  bool containsKey(K key) => _cache.containsKey(key);
  
  int get size => _cache.length;
}