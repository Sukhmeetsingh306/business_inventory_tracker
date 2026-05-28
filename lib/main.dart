import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'utils/routes/app_route_utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await GoogleFonts.pendingFonts([GoogleFonts.inter()]);

  runApp(const BusinessInventoryApp());
}

class BusinessInventoryApp extends StatelessWidget {
  const BusinessInventoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Inventory Manager',

      routerConfig: AppRoutes.router,

      debugShowCheckedModeBanner: false,

      // ✅ Important Fix
      builder: (context, child) {
        return ScrollConfiguration(
          behavior: const MaterialScrollBehavior(),
          child: ColoredBox(
            color: Colors.white,
            child: SafeArea(
              top: false,
              bottom: false,
              child: child ?? const SizedBox(),
            ),
          ),
        );
      },

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(seedColor: Colors.white30),

        // ✅ Prevent black repaint flashes
        scaffoldBackgroundColor: Colors.white,

        canvasColor: Colors.white,

        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,

        // pageTransitionsTheme: const PageTransitionsTheme(
        //   builders: {
        //     TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),

        //     TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),

        //     TargetPlatform.macOS: NoTransitionsBuilder(),

        //     TargetPlatform.windows: NoTransitionsBuilder(),

        //     TargetPlatform.linux: NoTransitionsBuilder(),
        //   },
        // ),
      ),
    );
  }
}

// /// Removes transitions on desktop/web
// class NoTransitionsBuilder extends PageTransitionsBuilder {
//   const NoTransitionsBuilder();

//   @override
//   Widget buildTransitions<T>(
//     PageRoute<T> route,
//     BuildContext context,
//     Animation<double> animation,
//     Animation<double> secondaryAnimation,
//     Widget child,
//   ) {
//     return child;
//   }
// }
