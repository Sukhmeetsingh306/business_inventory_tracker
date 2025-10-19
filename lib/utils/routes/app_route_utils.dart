import 'package:business_inventory_app/screens/card/user_info_card.dart';
import 'package:go_router/go_router.dart';
import 'package:business_inventory_app/screens/auth/login_auth_screen.dart';

import '../../api/model/login_model_api.dart';
import '../../screens/auth/info/bank_tax_info_screen.dart';
import '../../screens/auth/info/company_auth_info_screen.dart';
import '../../screens/auth/register_auth_screen.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/product/product_screen.dart';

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
      GoRoute(
        path: '/registration',
        builder: (context, state) {
          return state.extra is! RegisterAuthScreen
              ? const RegisterAuthScreen()
              : state.extra as RegisterAuthScreen;
        },
      ),
      GoRoute(
        path: '/registration/company-info',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return CompanyAuthInfoScreen(
            email: extra?['email'] ?? '',
            password: extra?['password'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/registration/company-info/bank-tax-info',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return BankTaxInfoScreen(
            companyName: extra?['companyName'] ?? '',
            companyDescription: extra?['companyDescription'] ?? '',
            companyPhone: extra?['companyPhone'] ?? '',
            email: extra?['email'] ?? '',
            password: extra?['password'] ?? '',
          );
        },
      ),
      GoRoute(
        path: '/info-card',
        builder: (context, state) {
          //return UserInfoCard();
          return state.extra is! UserInfoCard
              ? const UserInfoCard()
              : state.extra as UserInfoCard;
        },
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) {
          final user = state.extra as LoginModelApi;
          // return DashboardScreen(user: user);
          return state.extra is! DashboardScreen
              ? DashboardScreen(user: user)
              : state.extra as DashboardScreen;
        },
      ),
      GoRoute(
        path: '/:company/product',
        builder: (context, state) {
          final LoginModelApi user = state.extra as LoginModelApi;
          return ProductScreen(user: user);
        },
      ),
    ],
  );
}
