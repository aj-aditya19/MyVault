// Layout helpers for different screen sizes.
import 'package:flutter/material.dart';

// This lists the device types.
enum DeviceType { mobile, tablet, desktop }

// This class adapts the layout to the screen size.
class Responsive {
  // This private constructor stops the class from being created.
  Responsive._();

  static const double tabletBreakpoint = 700;
  static const double desktopBreakpoint = 1100;

  // This function detects the device type.
  static DeviceType deviceTypeOf(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= desktopBreakpoint) return DeviceType.desktop;
    if (width >= tabletBreakpoint) return DeviceType.tablet;
    return DeviceType.mobile;
  }

  // This function checks for a phone screen.
  static bool isMobile(BuildContext context) =>
      deviceTypeOf(context) == DeviceType.mobile;

  // This function checks for a tablet screen.
  static bool isTablet(BuildContext context) =>
      deviceTypeOf(context) == DeviceType.tablet;

  // This function checks for a desktop screen.
  static bool isDesktop(BuildContext context) =>
      deviceTypeOf(context) == DeviceType.desktop;

  // This function returns the number of grid columns.
  static int gridColumns(BuildContext context) {
    switch (deviceTypeOf(context)) {
      case DeviceType.mobile:
        return 2;
      case DeviceType.tablet:
        return 3;
      case DeviceType.desktop:
        return 4;
    }
  }

  // This function returns the widest content size.
  static double maxContentWidth(BuildContext context) {
    switch (deviceTypeOf(context)) {
      case DeviceType.mobile:
        return double.infinity;
      case DeviceType.tablet:
        return 980;
      case DeviceType.desktop:
        return 1280;
    }
  }

  // This function decides if the side menu is used.
  static bool useSideNav(BuildContext context) =>
      deviceTypeOf(context) != DeviceType.mobile;
}

// This widget centers content and limits its width.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  // This function builds the UI of this widget.
  @override
  Widget build(BuildContext context) {
    final maxWidth = Responsive.maxContentWidth(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
