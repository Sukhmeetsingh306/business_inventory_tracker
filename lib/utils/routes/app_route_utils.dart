import 'package:go_router/go_router.dart';
import 'package:business_inventory_app/screens/auth/login_auth_screen.dart';

class AppRoutes {
  static final GoRouter router = GoRouter(
    initialLocation: '/login-user',
    routes: [
      GoRoute(
        path: '/login-user',
        builder: (context, state) {
          return state.extra is! LoginAuthScreen
              ? const LoginAuthScreen()
              : state.extra as LoginAuthScreen;
        },
      ),
    ],
  );
}
