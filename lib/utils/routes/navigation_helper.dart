import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavigationHelper {
  static bool isDesktopWeb(BuildContext context) {
    if (!kIsWeb) return false;

    final width = MediaQuery.of(context).size.width;

    // Detect touch devices
    final hasTouch = MediaQuery.of(context).size.shortestSide < 900;

    // Only true desktop
    return width >= 1200 && !hasTouch;
  }

  static Future<T?> navigate<T>(
    BuildContext context,
    String route, {
    Object? extra,
  }) {
    if (isDesktopWeb(context)) {
      context.go(route, extra: extra);
      return Future.value(null);
    } else {
      return context.push<T>(route, extra: extra);
    }
  }
}
