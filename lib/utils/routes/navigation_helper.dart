import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class NavigationHelper {
  static bool isDesktopWeb(BuildContext context) {
    if (!kIsWeb) return false;

    final width = MediaQuery.sizeOf(context).width;

    return width >= 1000;
  }

  static Future<T?> navigate<T>(
    BuildContext context,
    String route, {
    Object? extra,
  }) {
    if (isDesktopWeb(context)) {
      context.go(route, extra: extra);

      return Future.value(null);
    }

    return context.push<T>(route, extra: extra);
  }
}
