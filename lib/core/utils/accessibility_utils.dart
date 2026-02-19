/// Accessibility utilities and helpers
/// 
/// This file contains utilities for improving app accessibility,
/// including semantic labels, screen reader support, and keyboard navigation.

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

/// Accessibility utilities and helpers
class AccessibilityUtils {
  // Private constructor to prevent instantiation
  AccessibilityUtils._();
  
  /// Announces a message to screen readers
  static void announce(BuildContext context, String message) {
    SemanticsService.announce(message, TextDirection.ltr);
  }
  
  /// Creates a semantic widget with proper labels and hints
  static Widget createSemanticWidget({
    required Widget child,
    required String label,
    String? hint,
    String? value,
    bool? enabled,
    bool? selected,
    bool? checked,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    bool excludeSemantics = false,
  }) {
    return Semantics(
      label: label,
      hint: hint,
      value: value,
      enabled: enabled,
      selected: selected,
      checked: checked,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: excludeSemantics,
      child: child,
    );
  }
  
  /// Creates an accessible button with proper semantics
  static Widget createAccessibleButton({
    required Widget child,
    required VoidCallback? onPressed,
    required String semanticLabel,
    String? tooltip,
    String? semanticHint,
    ButtonStyle? style,
    bool isEnabled = true,
  }) {
    Widget button;
    
    if (child is Text) {
      button = ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: style,
        child: child,
      );
    } else {
      button = ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: style,
        child: child,
      );
    }
    
    if (tooltip != null) {
      button = Tooltip(
        message: tooltip,
        child: button,
      );
    }
    
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      enabled: isEnabled,
      button: true,
      child: button,
    );
  }
  
  /// Creates an accessible icon button
  static Widget createAccessibleIconButton({
    required IconData icon,
    required VoidCallback? onPressed,
    required String semanticLabel,
    String? tooltip,
    String? semanticHint,
    Color? color,
    double? size,
    bool isEnabled = true,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      enabled: isEnabled,
      button: true,
      child: IconButton(
        icon: Icon(icon, color: color, size: size),
        onPressed: isEnabled ? onPressed : null,
        tooltip: tooltip ?? semanticLabel,
      ),
    );
  }
  
  /// Creates an accessible text field with proper semantics
  static Widget createAccessibleTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? semanticLabel,
    String? semanticHint,
    TextInputType? keyboardType,
    bool obscureText = false,
    bool enabled = true,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    void Function(String)? onSubmitted,
    Widget? prefixIcon,
    Widget? suffixIcon,
    int? maxLines,
    int? maxLength,
  }) {
    return Semantics(
      label: semanticLabel ?? label,
      hint: semanticHint ?? hint,
      textField: true,
      enabled: enabled,
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
        ),
        keyboardType: keyboardType,
        obscureText: obscureText,
        enabled: enabled,
        validator: validator,
        onChanged: onChanged,
        onFieldSubmitted: onSubmitted,
        maxLines: maxLines,
        maxLength: maxLength,
      ),
    );
  }
  
  /// Creates an accessible list tile
  static Widget createAccessibleListTile({
    required Widget title,
    Widget? subtitle,
    Widget? leading,
    Widget? trailing,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    required String semanticLabel,
    String? semanticHint,
    bool enabled = true,
    bool selected = false,
  }) {
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      enabled: enabled,
      selected: selected,
      button: onTap != null,
      child: ListTile(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: trailing,
        onTap: enabled ? onTap : null,
        onLongPress: enabled ? onLongPress : null,
        enabled: enabled,
        selected: selected,
      ),
    );
  }
  
  /// Creates an accessible card with proper semantics
  static Widget createAccessibleCard({
    required Widget child,
    required String semanticLabel,
    String? semanticHint,
    VoidCallback? onTap,
    bool enabled = true,
    EdgeInsets? margin,
    EdgeInsets? padding,
  }) {
    Widget card = Card(
      margin: margin,
      child: padding != null 
          ? Padding(padding: padding, child: child)
          : child,
    );
    
    if (onTap != null) {
      card = InkWell(
        onTap: enabled ? onTap : null,
        child: card,
      );
    }
    
    return Semantics(
      label: semanticLabel,
      hint: semanticHint,
      enabled: enabled,
      button: onTap != null,
      child: card,
    );
  }
  
  /// Creates an accessible switch with proper semantics
  static Widget createAccessibleSwitch({
    required bool value,
    required void Function(bool) onChanged,
    required String label,
    String? semanticHint,
    bool enabled = true,
  }) {
    return Semantics(
      label: label,
      hint: semanticHint,
      enabled: enabled,
      toggled: value,
      child: Switch(
        value: value,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
  
  /// Creates an accessible checkbox with proper semantics
  static Widget createAccessibleCheckbox({
    required bool? value,
    required void Function(bool?) onChanged,
    required String label,
    String? semanticHint,
    bool enabled = true,
  }) {
    return Semantics(
      label: label,
      hint: semanticHint,
      enabled: enabled,
      checked: value,
      child: Checkbox(
        value: value,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
  
  /// Creates an accessible radio button with proper semantics
  static Widget createAccessibleRadio<T>({
    required T value,
    required T? groupValue,
    required void Function(T?) onChanged,
    required String label,
    String? semanticHint,
    bool enabled = true,
  }) {
    return Semantics(
      label: label,
      hint: semanticHint,
      enabled: enabled,
      selected: value == groupValue,
      inMutuallyExclusiveGroup: true,
      child: Radio<T>(
        value: value,
        groupValue: groupValue,
        onChanged: enabled ? onChanged : null,
      ),
    );
  }
  
  /// Provides haptic feedback for accessibility
  static void provideHapticFeedback() {
    HapticFeedback.vibrate();
  }
  
  /// Creates focus traversal order for keyboard navigation
  static Widget createFocusTraversalGroup({
    required Widget child,
    FocusTraversalPolicy? policy,
  }) {
    return FocusTraversalGroup(
      policy: policy ?? OrderedTraversalPolicy(),
      child: child,
    );
  }
  
  /// Creates a focus node with proper disposal
  static FocusNode createManagedFocusNode({
    String? debugLabel,
    bool skipTraversal = false,
    bool canRequestFocus = true,
  }) {
    return FocusNode(
      debugLabel: debugLabel,
      skipTraversal: skipTraversal,
      canRequestFocus: canRequestFocus,
    );
  }
  
  /// Checks if screen reader is enabled
  static bool isScreenReaderEnabled(BuildContext context) {
    return MediaQuery.of(context).accessibleNavigation;
  }
  
  /// Checks if high contrast is enabled
  static bool isHighContrastEnabled(BuildContext context) {
    return MediaQuery.of(context).highContrast;
  }
  
  /// Gets text scale factor for accessibility
  static double getTextScaleFactor(BuildContext context) {
    return MediaQuery.of(context).textScaleFactor;
  }
  
  /// Creates accessible color combinations
  static Color getAccessibleColor({
    required Color foreground,
    required Color background,
    required BuildContext context,
  }) {
    final highContrast = isHighContrastEnabled(context);
    
    if (highContrast) {
      // Return high contrast version
      final luminance = foreground.computeLuminance();
      return luminance > 0.5 ? Colors.black : Colors.white;
    }
    
    return foreground;
  }
  
  /// Validates color contrast ratio
  static bool hasGoodContrast(Color foreground, Color background) {
    final foregroundLuminance = foreground.computeLuminance();
    final backgroundLuminance = background.computeLuminance();
    
    final lighter = foregroundLuminance > backgroundLuminance 
        ? foregroundLuminance 
        : backgroundLuminance;
    final darker = foregroundLuminance > backgroundLuminance 
        ? backgroundLuminance 
        : foregroundLuminance;
    
    final contrastRatio = (lighter + 0.05) / (darker + 0.05);
    
    // WCAG AA standard requires 4.5:1 for normal text
    return contrastRatio >= 4.5;
  }
}

/// Mixin for widgets that need accessibility features
mixin AccessibilityMixin<T extends StatefulWidget> on State<T> {
  final List<FocusNode> _focusNodes = [];
  
  /// Creates and manages a focus node
  FocusNode createFocusNode({
    String? debugLabel,
    bool skipTraversal = false,
    bool canRequestFocus = true,
  }) {
    final focusNode = FocusNode(
      debugLabel: debugLabel,
      skipTraversal: skipTraversal,
      canRequestFocus: canRequestFocus,
    );
    _focusNodes.add(focusNode);
    return focusNode;
  }
  
  /// Announces a message to screen readers
  void announceMessage(String message) {
    AccessibilityUtils.announce(context, message);
  }
  
  /// Provides haptic feedback
  void provideHapticFeedback() {
    HapticFeedback.vibrate();
  }
  
  @override
  void dispose() {
    for (final focusNode in _focusNodes) {
      focusNode.dispose();
    }
    _focusNodes.clear();
    super.dispose();
  }
}

