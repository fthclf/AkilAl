import 'package:flutter/material.dart';

/// A responsive container for charts that adapts to different screen sizes.
/// 
/// Provides consistent spacing, sizing, and layout for chart widgets across
/// different device form factors.
class ResponsiveChartContainer extends StatelessWidget {
  /// The chart widget to display
  final Widget child;
  
  /// Optional title for the chart
  final String? title;
  
  /// Optional subtitle for the chart
  final String? subtitle;
  
  /// Whether to show a border around the chart
  final bool showBorder;
  
  /// Custom padding for the chart
  final EdgeInsets? padding;
  
  /// Minimum height for the chart
  final double minHeight;
  
  /// Maximum height for the chart
  final double? maxHeight;
  
  /// Aspect ratio for the chart (width/height)
  final double? aspectRatio;

  const ResponsiveChartContainer({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.showBorder = true,
    this.padding,
    this.minHeight = 200,
    this.maxHeight,
    this.aspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final isDesktop = screenWidth > 1200;
    
    // Calculate responsive dimensions
    final responsivePadding = padding ?? EdgeInsets.all(
      isDesktop ? 24 : isTablet ? 20 : 16,
    );
    
    final responsiveHeight = _calculateHeight(screenWidth);
    
    Widget chartContent = Container(
      constraints: BoxConstraints(
        minHeight: minHeight,
        maxHeight: maxHeight ?? double.infinity,
      ),
      height: aspectRatio != null 
          ? null 
          : responsiveHeight,
      child: aspectRatio != null
          ? AspectRatio(
              aspectRatio: aspectRatio!,
              child: child,
            )
          : child,
    );

    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(
        horizontal: isDesktop ? 16 : isTablet ? 12 : 8,
        vertical: 8,
      ),
      decoration: showBorder
          ? BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outline.withOpacity(0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            )
          : null,
      child: Padding(
        padding: responsivePadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null || subtitle != null) ...[
              _buildHeader(theme, isDesktop, isTablet),
              SizedBox(height: isDesktop ? 20 : isTablet ? 16 : 12),
            ],
            chartContent,
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, bool isDesktop, bool isTablet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Text(
            title!,
            style: (isDesktop 
                ? theme.textTheme.headlineSmall 
                : isTablet 
                    ? theme.textTheme.titleLarge 
                    : theme.textTheme.titleMedium)?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        if (subtitle != null) ...[
          SizedBox(height: isDesktop ? 8 : 4),
          Text(
            subtitle!,
            style: (isDesktop 
                ? theme.textTheme.bodyLarge 
                : theme.textTheme.bodyMedium)?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  double _calculateHeight(double screenWidth) {
    if (screenWidth > 1200) {
      // Desktop
      return 400;
    } else if (screenWidth > 600) {
      // Tablet
      return 350;
    } else {
      // Mobile
      return 300;
    }
  }
}

/// A specialized responsive container for comparison charts
class ComparisonChartContainer extends StatelessWidget {
  /// The chart widget to display
  final Widget child;
  
  /// Title for the comparison
  final String title;
  
  /// Number of items being compared
  final int itemCount;
  
  /// Whether to use horizontal layout on larger screens
  final bool allowHorizontalLayout;

  const ComparisonChartContainer({
    super.key,
    required this.child,
    required this.title,
    required this.itemCount,
    this.allowHorizontalLayout = true,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 800 && allowHorizontalLayout;
    
    return ResponsiveChartContainer(
      title: title,
      subtitle: '$itemCount ${itemCount == 1 ? 'option' : 'options'} compared',
      aspectRatio: isWideScreen ? 2.0 : 1.2,
      child: child,
    );
  }
}

/// A grid layout for multiple charts
class ChartGrid extends StatelessWidget {
  /// List of chart widgets to display
  final List<Widget> charts;
  
  /// Number of columns in the grid
  final int? crossAxisCount;
  
  /// Spacing between charts
  final double spacing;
  
  /// Aspect ratio for each chart
  final double childAspectRatio;

  const ChartGrid({
    super.key,
    required this.charts,
    this.crossAxisCount,
    this.spacing = 16,
    this.childAspectRatio = 1.2,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    
    // Calculate responsive column count
    final responsiveColumnCount = crossAxisCount ?? _getColumnCount(screenWidth);
    
    if (charts.isEmpty) {
      return const SizedBox.shrink();
    }
    
    if (charts.length == 1) {
      return charts.first;
    }
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(spacing / 2),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: responsiveColumnCount,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        childAspectRatio: childAspectRatio,
      ),
      itemCount: charts.length,
      itemBuilder: (context, index) => charts[index],
    );
  }

  int _getColumnCount(double screenWidth) {
    if (screenWidth > 1200) {
      return 3; // Desktop: 3 columns
    } else if (screenWidth > 800) {
      return 2; // Tablet landscape: 2 columns
    } else if (screenWidth > 600) {
      return 2; // Tablet portrait: 2 columns
    } else {
      return 1; // Mobile: 1 column
    }
  }
}