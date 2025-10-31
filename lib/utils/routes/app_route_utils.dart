import 'dart:convert';

import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/screens/card/user_info_card.dart';
import 'package:business_inventory_app/screens/product/product_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:business_inventory_app/screens/auth/login_auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/model/login_model_api.dart';
import '../../screens/auth/info/bank_tax_info_screen.dart';
import '../../screens/auth/info/company_auth_info_screen.dart';
import '../../screens/auth/register_auth_screen.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/inventory/invnetory_value_screen.dart';
import '../../screens/product/add_new_product.dart';
import '../../screens/product/edit_product_screen.dart';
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
          // 1. If state.extra is already LoginModelApi, use it
          if (state.extra is LoginModelApi) {
            return DashboardScreen(user: state.extra as LoginModelApi);
          }

          // 2. If state.extra is a String (JSON), decode it
          if (state.extra is String) {
            try {
              final decoded = jsonDecode(state.extra as String);
              final user = LoginModelApi.fromLogin(decoded);
              return DashboardScreen(user: user);
            } catch (e) {
              print('Failed to decode user from state.extra: $e');
            }
          }
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;

            try {
              final decodedUser = jsonDecode(userJson);
              return LoginModelApi.fromLogin(decodedUser);
            } catch (e) {
              print('Failed to parse user from pref: $e');
              return null;
            }
          }

          // 3. If no extra is passed, try loading from SharedPreferences
          return FutureBuilder<LoginModelApi?>(
            future: loadUserFromPref(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!snapshot.hasData || snapshot.data == null) {
                return const Scaffold(
                  body: Center(
                    child: Text('User not found. Please login again'),
                  ),
                );
              }
              return DashboardScreen(user: snapshot.data!);
            },
          );
        },
      ),

      GoRoute(
        path: '/:company/product/add-product',
        builder: (context, state) {
          // 1. If state.extra is already LoginModelApi, use it
          if (state.extra is LoginModelApi) {
            return AddNewProduct(user: state.extra as LoginModelApi);
          }

          // 2. If state.extra is a String (JSON), decode it
          if (state.extra is String) {
            try {
              final decoded = jsonDecode(state.extra as String);
              final user = LoginModelApi.fromLogin(decoded);
              return AddNewProduct(user: user);
            } catch (e) {
              print('Failed to decode user from state.extra: $e');
            }
          }

          // 3. If no extra is passed, try loading from SharedPreferences
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;

            try {
              final decodedUser = jsonDecode(userJson);
              return LoginModelApi.fromLogin(decodedUser);
            } catch (e) {
              print('Failed to parse user from pref: $e');
              return null;
            }
          }

          return FutureBuilder<LoginModelApi?>(
            future: loadUserFromPref(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!snapshot.hasData || snapshot.data == null) {
                return const Scaffold(
                  body: Center(
                    child: Text('User not found. Please login again'),
                  ),
                );
              }
              return AddNewProduct(user: snapshot.data!);
            },
          );
        },
      ),

      GoRoute(
        path: '/:company/product',
        builder: (context, state) {
          // 1. If state.extra is already LoginModelApi, use it
          if (state.extra is LoginModelApi) {
            return ProductScreen(user: state.extra as LoginModelApi);
          }

          // 2. If state.extra is a String (JSON), decode it
          if (state.extra is String) {
            try {
              final decoded = jsonDecode(state.extra as String);
              final user = LoginModelApi.fromLogin(decoded);
              return ProductScreen(user: user);
            } catch (e) {
              print('Failed to decode user from state.extra: $e');
            }
          }

          // 3. If no extra is passed, try loading from SharedPreferences
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;

            try {
              final decodedUser = jsonDecode(userJson);
              return LoginModelApi.fromLogin(decodedUser);
            } catch (e) {
              print('Failed to parse user from pref: $e');
              return null;
            }
          }

          return FutureBuilder<LoginModelApi?>(
            future: loadUserFromPref(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!snapshot.hasData || snapshot.data == null) {
                return const Scaffold(
                  body: Center(
                    child: Text('User not found. Please login again'),
                  ),
                );
              }
              return ProductScreen(user: snapshot.data!);
            },
          );
        },
      ),

      GoRoute(
        path: '/:company/product/:productId',
        builder: (context, state) {
          // Check if extra contains both user and product
          if (state.extra is Map) {
            final data = state.extra as Map;
            final user = data['user'] as LoginModelApi;
            final product = data['product'] as ProductModelApi;

            return ProductDetailScreen(user: user, product: product);
          }

          // Fallback: Load from SharedPreferences
          Future<Map<String, dynamic>?> loadData() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;

            try {
              final decodedUser = jsonDecode(userJson);
              final user = LoginModelApi.fromLogin(decodedUser);
              return {'user': user, 'product': null};
            } catch (e) {
              debugPrint('Failed to parse user from pref: $e');
              return null;
            }
          }

          return FutureBuilder<Map<String, dynamic>?>(
            future: loadData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData ||
                  snapshot.data == null ||
                  snapshot.data!['product'] == null) {
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        const Text('Product not found'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context.go('/'),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ProductDetailScreen(
                user: snapshot.data!['user'],
                product: snapshot.data!['product'],
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/:company/product/:productId/edit',
        builder: (context, state) {
          //final productId = state.pathParameters['productId'];

          if (state.extra is Map) {
            final data = state.extra as Map;
            final user = data['user'] as LoginModelApi;
            final product = data['product'] as ProductModelApi;

            return EditProductScreen(user: user, product: product);
          }

          // Fallback: Load from SharedPreferences
          Future<Map<String, dynamic>?> loadData() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;

            try {
              final decodedUser = jsonDecode(userJson);
              final user = LoginModelApi.fromLogin(decodedUser);
              return {'user': user, 'product': null};
            } catch (e) {
              debugPrint('Failed to parse user from pref: $e');
              return null;
            }
          }

          return FutureBuilder<Map<String, dynamic>?>(
            future: loadData(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData ||
                  snapshot.data == null ||
                  snapshot.data!['product'] == null) {
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        const Text('Product not found'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => context.go('/'),
                          child: const Text('Go Back'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return EditProductScreen(
                user: snapshot.data!['user'],
                product: snapshot.data!['product'],
              );
            },
          );
        },
      ),

      GoRoute(
        path: '/:company/company-stock-value',
        builder: (context, state) {
          final extra = state.extra;

          // 1. If extra is Map with user and optional products
          if (extra is Map) {
            final user = extra['user'] as LoginModelApi?;
            final products = extra['products'] as List<ProductModelApi>? ?? [];
            if (user != null) {
              return InventoryValueScreen(user: user, products: products);
            }
          }

          // 2. If extra is JSON string, decode to user and pass empty products list
          if (extra is Map) {
            final user = extra['user'] as LoginModelApi?;
            final products = extra['products'] as List<ProductModelApi>? ?? [];
            if (user != null) {
              return InventoryValueScreen(user: user, products: products);
            }
          }

          // 3. Else load user from SharedPreferences and load products inside FutureBuilder
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;
            try {
              final decodedUser = jsonDecode(userJson);
              return LoginModelApi.fromLogin(decodedUser);
            } catch (e) {
              debugPrint('Failed to parse user from pref: $e');
              return null;
            }
          }

          // Replace with actual product fetching function if needed
          Future<List<ProductModelApi>> fetchProducts() async {
            // Example: fetch products from your API/controller
            // Here, we return empty list as placeholder
            return [];
          }

          return FutureBuilder<LoginModelApi?>(
            future: loadUserFromPref(),
            builder: (context, snapshotUser) {
              if (snapshotUser.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (!snapshotUser.hasData || snapshotUser.data == null) {
                return const Scaffold(
                  body: Center(
                    child: Text('User not found. Please login again'),
                  ),
                );
              }

              final user = snapshotUser.data!;

              return FutureBuilder<List<ProductModelApi>>(
                future: fetchProducts(),
                builder: (context, snapshotProducts) {
                  if (snapshotProducts.connectionState ==
                      ConnectionState.waiting) {
                    return const Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final products = snapshotProducts.data ?? [];
                  return InventoryValueScreen(user: user, products: products);
                },
              );
            },
          );
        },
      ),
    ],
  );
}
