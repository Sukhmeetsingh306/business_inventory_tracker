import 'dart:convert';

import 'package:business_inventory_app/api/model/product_model_api.dart';
import 'package:business_inventory_app/screens/card/edit/company_edit_setting_Screen.dart';
import 'package:business_inventory_app/screens/card/setting/account_setting_screen.dart';
import 'package:business_inventory_app/screens/card/user_info_card.dart';
import 'package:business_inventory_app/screens/card/user_setting_screen.dart';
import 'package:business_inventory_app/screens/product/product_detail_screen.dart';
import 'package:business_inventory_app/screens/sales/report/sale_export_preview_screen.dart';
import 'package:business_inventory_app/screens/sales/summary/amount_due_summary.dart';
import 'package:business_inventory_app/screens/sales/summary/item_sold_summary.dart';
import 'package:business_inventory_app/screens/sales/summary/total_revenue_summary.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:business_inventory_app/screens/auth/login_auth_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/controllers/product_controllers_api.dart';
import '../../api/controllers/sales_controller_api.dart';
import '../../api/model/login_model_api.dart';
import '../../api/model/sale_return_model_api.dart';
import '../../api/model/sales_model_api.dart';
import '../../globals_variables.dart';
import '../../screens/auth/forget_password/forget_password_screen.dart';
import '../../screens/auth/forget_password/reset_password_screen.dart';
import '../../screens/auth/info/bank_tax_info_screen.dart';
import '../../screens/auth/info/company_address_info_screen.dart';
import '../../screens/auth/info/company_auth_info_screen.dart';
import '../../screens/auth/register_auth_screen.dart';
import '../../screens/card/edit/bank_edit_setting_Screen.dart';
import '../../screens/card/edit/tax_edit_setting_Screen.dart';
import '../../screens/card/setting/bank_detail_setting_screen.dart';
import '../../screens/card/setting/company_detail_setting_screen.dart';
import '../../screens/card/setting/tax_detail_setting_screen.dart';
import '../../screens/customer/create_customer_screen.dart';
import '../../screens/customer/customer_account_screen.dart';
import '../../screens/customer/customer_list_screen.dart';
import '../../screens/customer/payment/view/customer_credit_full_screen.dart';
import '../../screens/customer/payment/view/customer_payment_full_screen.dart';
import '../../screens/customer/payment/view/customer_return_full_screen.dart';
import '../../screens/customer/payment/view/customer_sales_full_screen.dart';
import '../../screens/customer/customer_sales_loader_screen.dart';
import '../../screens/customer/edit_customer_screen.dart';
import '../../screens/customer/payment/invoice/settlement_invoice_preview_screen.dart';
import '../../screens/customer/payment/settlement_loader_screen.dart';
import '../../screens/customer/payment/settlement_screen.dart';
import '../../screens/customer/return_invoice/return_invoice_preview_screen.dart';
import '../../screens/customer/return_invoice/return_loader_screen.dart';
import '../../screens/dashboard_screen.dart';
import '../../screens/inventory/inventory_value_screen.dart';
import '../../screens/product/add_new_product.dart';
import '../../screens/product/edit_product_screen.dart';
import '../../screens/product/product_screen.dart';
import '../../screens/sales/add_new_sale.dart';
import '../../screens/sales/edit_sale_screen.dart';
import '../../screens/sales/invoice/invoice_preview_screen.dart';
import '../../screens/sales/sale_dashboard_screen.dart';
import '../../screens/sales/sale_detail_screen.dart';
import '../../screens/sales/sale_list_screen.dart';
import '../../screens/sales/sales_return_screen.dart';
import '../../screens/sales/summary/total_sales_summary.dart';
import '../../screens/session/user_session.dart';

LoginModelApi? _parseUser(dynamic raw) {
  if (raw is LoginModelApi) return raw;
  if (raw is String) {
    try {
      return LoginModelApi.fromLogin(jsonDecode(raw));
    } catch (_) {}
  }
  return null;
}

ProductModelApi? _parseProduct(dynamic raw) {
  if (raw is ProductModelApi) return raw;
  if (raw is String) {
    try {
      return ProductModelApi.fromProduct(jsonDecode(raw));
    } catch (_) {}
  }
  return null;
}

Future<LoginModelApi?> loadUserFromPref() async {
  final pref = await SharedPreferences.getInstance();
  final userJson = pref.getString('user');
  if (userJson == null) return null;

  try {
    final decodedUser = jsonDecode(userJson);
    return LoginModelApi.fromLogin(decodedUser);
  } catch (_) {
    return null;
  }
}

Future<Map<String, dynamic>?> loadUserAndProduct(
  String productId,
  BuildContext context,
) async {
  final user = await loadUserFromPref();
  if (user == null) return null;

  try {
    // Fetch product by ID from API if needed
    final product = await ProductControllersApi().fetchProductById(
      context,
      productId,
    );
    return {'user': user, 'product': product};
  } catch (_) {
    return null;
  }
}

LoginModelApi? resolveUser(dynamic extra) {
  if (extra is LoginModelApi) return extra;

  if (extra is String) {
    try {
      return LoginModelApi.fromJson(extra);
    } catch (_) {}
  }

  if (extra is Map<String, dynamic>) {
    return LoginModelApi.fromLogin(extra);
  }

  return null;
}

LoginModelApi? parseUser(dynamic raw) {
  if (raw is LoginModelApi) return raw;

  if (raw is String) {
    try {
      return LoginModelApi.fromLogin(jsonDecode(raw));
    } catch (_) {}
  }

  if (raw is Map<String, dynamic>) {
    return LoginModelApi.fromLogin(raw);
  }

  return null;
}

class AppRoutes {
  static final GoRouter router = GoRouter(
    initialLocation: '/login-user',
    routes: [
      GoRoute(
        path: '/login-user',
        builder: (context, state) {
          return LoginAuthScreen(user: state.extra as LoginModelApi?);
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
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return NoTransitionPage(
            child: CompanyAuthInfoScreen(
              email: extra?['email'] ?? '',
              password: extra?['password'] ?? '',
            ),
          );
        },
      ),
      GoRoute(
        path: '/registration/company-info/bank-tax-info',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;

          List<String> companyNumbers = [];
          if (extra?['companyNumber'] != null) {
            if (extra!['companyNumber'] is List) {
              companyNumbers = List<String>.from(extra['companyNumber']);
            } else if (extra['companyNumber'] is String) {
              // Handle if it's a single string
              companyNumbers = [extra['companyNumber']];
            }
          }

          return NoTransitionPage(
            child: BankTaxInfoScreen(
              companyName: extra?['companyName'] ?? '',
              companyDescription: extra?['companyDescription'] ?? '',
              companyNumber: companyNumbers,
              email: extra?['email'] ?? '',
              password: extra?['password'] ?? '',
            ),
          );
        },
      ),

      GoRoute(
        path: CompanyAddressScreen.routePath,
        name: CompanyAddressScreen.routeName,
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;

          return NoTransitionPage(
            child: CompanyAddressScreen(
              email: extra['email'] as String,
              password: extra['password'] as String,
              companyName: extra['companyName'] as String,
              companyDescription: extra['companyDescription'] as String,

              // 🔧 Important fix for Web
              companyNumber: (extra['companyNumber'] as List).cast<String>(),

              bankName: extra['bankName'] as String,
              bankAccountNumber: extra['bankAccountNumber'] as String,
              ifsCode: extra['ifsCode'] as String,
              companyType: extra['companyType'] as String,
              gstNumber: extra['gstNumber'] as String?,
              bankBranch: extra['bankBranch'] as String,
              panNumber: extra['panNumber'] as String?,
            ),
          );
        },
      ),

      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      GoRoute(
        path: '/reset-password',
        pageBuilder: (context, state) {
          final email = state.extra as String;
          return NoTransitionPage(child: ResetPasswordScreen(email: email));
        },
      ),

      GoRoute(
        path: '/dashboard',
        builder: (context, state) {
          // 1. If state.extra is already LoginModelApi, use it
          if (state.extra is LoginModelApi) {
            return DashboardScreen();
          }

          // 2. If state.extra is a String (JSON), decode it
          if (state.extra is String) {
            try {
              final decoded = jsonDecode(state.extra as String);
              final user = LoginModelApi.fromLogin(decoded);
              return DashboardScreen();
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
              return DashboardScreen();
            },
          );
        },
      ),

      GoRoute(
        path: '/:company/product/add-product',
        pageBuilder: (context, state) {
          // 1. If state.extra is already LoginModelApi, use it
          if (state.extra is LoginModelApi) {
            return NoTransitionPage(
              child: AddNewProduct(user: state.extra as LoginModelApi),
            );
          }

          // 2. If state.extra is a String (JSON), decode it
          if (state.extra is String) {
            try {
              final decoded = jsonDecode(state.extra as String);
              final user = LoginModelApi.fromLogin(decoded);
              return NoTransitionPage(child: AddNewProduct(user: user));
            } catch (e) {
              debugPrint('Failed to decode user from state.extra: $e');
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

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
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
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/product',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;

          final LoginModelApi? user = extra?['user'] as LoginModelApi?;
          final ProductFilter initialFilter =
              extra?['filter'] as ProductFilter? ?? ProductFilter.all;

          // ✅ Case 1: Navigation from dashboard (extra exists)
          if (user != null) {
            return NoTransitionPage(
              child: ProductScreen(user: user, initialFilter: initialFilter),
            );
          }

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
              future: loadUserFromPref(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return ProductScreen(
                  user: snapshot.data!,
                  initialFilter: ProductFilter.all, // default
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/product/:productId',
        pageBuilder: (context, state) {
          final productId = state.pathParameters['productId']!;

          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                // If coming from in-app navigation
                if (state.extra is Map) {
                  final data = state.extra as Map;

                  final user = _parseUser(data['user']);
                  final product = _parseProduct(data['product']);

                  if (user != null && product != null) {
                    return ProductDetailScreen(user: user, product: product);
                  }
                }

                // Web refresh / back-forward fallback
                return FutureBuilder<LoginModelApi?>(
                  future: loadUserFromPref(),
                  builder: (context, userSnap) {
                    if (!userSnap.hasData) {
                      return const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      );
                    }

                    return FutureBuilder<ProductModelApi?>(
                      future: ProductControllersApi().fetchProductById(
                        context,
                        productId,
                      ),
                      builder: (context, productSnap) {
                        if (!productSnap.hasData) {
                          return const Scaffold(
                            body: Center(child: CircularProgressIndicator()),
                          );
                        }

                        return ProductDetailScreen(
                          user: userSnap.data!,
                          product: productSnap.data!,
                        );
                      },
                    );
                  },
                );
              },
            ),
          );
        },
      ),
      GoRoute(
        path: '/:company/product/:productId/edit',
        pageBuilder: (context, state) {
          final productId = state.pathParameters['productId'];

          LoginModelApi? user = _parseUser(
            state.extra is Map ? (state.extra as Map)['user'] : state.extra,
          );
          ProductModelApi? product = state.extra is Map
              ? _parseProduct((state.extra as Map)['product'])
              : null;

          // If both are already present, return directly
          if (user != null && product != null) {
            return NoTransitionPage(
              child: EditProductScreen(user: user, product: product),
            );
          }

          // Otherwise fetch safely
          return NoTransitionPage(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: () async {
                final pref = await SharedPreferences.getInstance();
                final userJson = pref.getString('user');
                if (userJson == null) return null;

                final decodedUser = LoginModelApi.fromLogin(
                  jsonDecode(userJson),
                );

                // fetch product by id
                final controller = ProductControllersApi();
                final fetched = await controller.fetchProductById(
                  context,
                  productId!,
                );

                if (fetched == null) return null;

                return {'user': decodedUser, 'product': fetched};
              }(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData || snapshot.data == null) {
                  return const Scaffold(
                    body: Center(child: Text('Product not found')),
                  );
                }

                return EditProductScreen(
                  user: snapshot.data!['user'],
                  product: snapshot.data!['product'],
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/company-stock-value',
        pageBuilder: (context, state) {
          final extra = state.extra;

          // 1. If extra is Map with user and optional products
          if (extra is Map) {
            final user = extra['user'] as LoginModelApi?;
            final products = extra['products'] as List<ProductModelApi>? ?? [];
            if (user != null) {
              return NoTransitionPage(
                child: InventoryValueScreen(user: user, products: products),
              );
            }
          }

          // 2. If extra is JSON string, decode to user and pass empty products list
          if (extra is Map) {
            final user = extra['user'] as LoginModelApi?;
            final products = extra['products'] as List<ProductModelApi>? ?? [];
            if (user != null) {
              return NoTransitionPage(
                child: InventoryValueScreen(user: user, products: products),
              );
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

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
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
            ),
          );
        },
      ),
      // Add to your router configuration file (app_router.dart or routes.dart)
      // 1. Add New Sale Route
      GoRoute(
        path: '/:company/sales/add-sale',
        pageBuilder: (context, state) {
          final extra = state.extra;

          LoginModelApi? user;

          if (extra is LoginModelApi) {
            user = extra;
          } else if (extra is Map<String, dynamic>) {
            final raw = extra['user'];
            if (raw is LoginModelApi) {
              user = raw;
            } else if (raw is Map<String, dynamic>) {
              user = LoginModelApi.fromLogin(raw);
            } else if (raw is String) {
              user = LoginModelApi.fromJson(raw);
            }
          } else if (extra is String) {
            // Direct JSON case
            user = LoginModelApi.fromJson(extra);
          }

          if (user != null) {
            return NoTransitionPage(child: AddNewSale(user: user));
          }

          // Fallback: load from SharedPreferences
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;
            try {
              return LoginModelApi.fromJson(userJson);
            } catch (e) {
              debugPrint('Failed to parse user from pref: $e');
              return null;
            }
          }

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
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
                return AddNewSale(user: snapshot.data!);
              },
            ),
          );
        },
      ),

      // 2. Sales List Route
      GoRoute(
        path: '/:company/sales/list',
        pageBuilder: (context, state) {
          final extra = state.extra;

          // If extra is LoginModelApi directly
          if (extra is LoginModelApi) {
            return NoTransitionPage(
              child: SalesListScreen(user: extra, sales: []),
            );
          }

          // If extra is Map
          if (extra is Map) {
            try {
              final rawUser = extra['user'];
              final rawSummary = extra['summary'];

              LoginModelApi? user;
              Map<String, dynamic>? summary;

              if (rawUser is LoginModelApi) {
                user = rawUser;
              } else if (rawUser is String) {
                user = LoginModelApi.fromLogin(jsonDecode(rawUser));
              }

              if (rawSummary is Map<String, dynamic>) {
                summary = rawSummary;
              } else if (rawSummary is String) {
                summary = jsonDecode(rawSummary) as Map<String, dynamic>;
              }

              final sales = extra['sales'] as List<SaleModelApi>? ?? [];

              if (user != null) {
                return NoTransitionPage(
                  child: SalesListScreen(
                    user: user,
                    summary: summary,
                    sales: sales,
                  ),
                );
              }
            } catch (e) {
              debugPrint('Error parsing extra Map: $e');
            }
          }

          // Fallback: load user from SharedPreferences
          Future<LoginModelApi?> loadUserFromPref() async {
            final pref = await SharedPreferences.getInstance();
            final userJson = pref.getString('user');
            if (userJson == null) return null;
            try {
              return LoginModelApi.fromLogin(jsonDecode(userJson));
            } catch (e) {
              debugPrint('Failed to parse user from pref: $e');
              return null;
            }
          }

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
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

                return SalesListScreen(
                  user: snapshotUser.data!,
                  summary: null, // no summary in fallback
                  sales: const [],
                );
              },
            ),
          );
        },
      ),

      // 3. Sale Detail Route
      GoRoute(
        path: '/:company/sales/:saleId',

        pageBuilder: (context, state) {
          final saleId = state.pathParameters['saleId'];
          final extra = state.extra;

          LoginModelApi? user;
          SaleModelApi? sale;

          /// SAFE extra parsing
          if (extra is Map<String, dynamic>) {
            final extraUser = extra['user'];
            final extraSale = extra['sale'];

            if (extraUser is LoginModelApi) {
              user = extraUser;
            } else if (extraUser is String) {
              try {
                user = LoginModelApi.fromLogin(jsonDecode(extraUser));
              } catch (_) {}
            }

            if (extraSale is SaleModelApi) {
              sale = extraSale;
            } else if (extraSale is String) {
              try {
                sale = SaleModelApi.fromJson(jsonDecode(extraSale));
              } catch (_) {}
            }
          }

          /// If both exist → return immediately
          if (user != null && sale != null) {
            return NoTransitionPage(
              child: SaleDetailScreen(user: user, sale: sale),
            );
          }

          /// Otherwise load from storage + API
          Future<Map<String, dynamic>?> loadUserAndSale() async {
            try {
              final pref = await SharedPreferences.getInstance();
              final userJson = pref.getString('user');

              if (userJson == null) return null;

              final decodedUser = jsonDecode(userJson);
              final loadedUser = LoginModelApi.fromLogin(decodedUser);

              final salesController = SalesControllersApi();

              final loadedSale = await salesController.fetchSaleById(
                context: context,
                saleId: saleId!,
                webUri: webUri,
              );

              if (loadedSale == null) return null;

              return {'user': loadedUser, 'sale': loadedSale};
            } catch (e) {
              debugPrint("Route Load Error: $e");
              return null;
            }
          }

          return NoTransitionPage(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: loadUserAndSale(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: Text("Failed to load sale")),
                  );
                }

                final data = snapshot.data!;

                return SaleDetailScreen(user: data['user'], sale: data['sale']);
              },
            ),
          );
        },
      ),
      // Add this route to your GoRouter configuration
      GoRoute(
        path: '/sales-Detail/:company',
        pageBuilder: (context, state) {
          final extra = state.extra;

          // If extra is user directly
          if (extra is LoginModelApi) {
            return NoTransitionPage(child: SalesDashboardScreen(user: extra));
          }

          // If extra is Map with user
          if (extra is Map) {
            final user = extra['user'] as LoginModelApi?;
            if (user != null) {
              return NoTransitionPage(child: SalesDashboardScreen(user: user));
            }
          }

          // Load user from SharedPreferences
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

          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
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
                return SalesDashboardScreen(user: snapshot.data!);
              },
            ),
          );
        },
      ),
      GoRoute(
        path: '/:company/sales/invoice-preview',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final extra = state.extra;

                LoginModelApi? user;
                SaleModelApi? sale;

                Map<String, dynamic>? data;

                if (extra is Map<String, dynamic>) {
                  data = extra;
                } else if (extra is String) {
                  data = jsonDecode(extra) as Map<String, dynamic>;
                }

                if (data != null) {
                  final rawUser = data['user'];
                  final rawSale = data['sale'];

                  // USER
                  if (rawUser is LoginModelApi) {
                    user = rawUser;
                  } else if (rawUser is Map<String, dynamic>) {
                    user = LoginModelApi.fromLogin(rawUser);
                  } else if (rawUser is String) {
                    user = LoginModelApi.fromJson(rawUser);
                  }

                  // SALE
                  if (rawSale is SaleModelApi) {
                    sale = rawSale;
                  } else if (rawSale is Map<String, dynamic>) {
                    sale = SaleModelApi.fromJson(rawSale);
                  } else if (rawSale is String) {
                    sale = SaleModelApi.fromJsonString(rawSale);
                  }
                }

                if (user == null || sale == null) {
                  return const Scaffold(
                    body: Center(child: Text('Invalid navigation state')),
                  );
                }

                return InvoicePreviewScreen(user: user, sale: sale);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/sales/edit/:saleId',
        pageBuilder: (context, state) {
          final saleId = state.pathParameters['saleId'];
          final extra = state.extra;

          LoginModelApi? user;
          SaleModelApi? sale;

          /// SAFE extra parsing
          if (extra is Map<String, dynamic>) {
            final extraUser = extra['user'];
            final extraSale = extra['sale'];

            if (extraUser is LoginModelApi) {
              user = extraUser;
            } else if (extraUser is String) {
              try {
                user = LoginModelApi.fromLogin(jsonDecode(extraUser));
              } catch (_) {}
            }

            if (extraSale is SaleModelApi) {
              sale = extraSale;
            } else if (extraSale is String) {
              try {
                sale = SaleModelApi.fromJson(jsonDecode(extraSale));
              } catch (_) {}
            }
          }

          /// If both exist → return immediately
          if (user != null && sale != null) {
            return NoTransitionPage(
              child: EditSaleScreen(user: user, sale: sale),
            );
          }

          /// fallback loading (Web refresh safe)
          Future<Map<String, dynamic>?> loadData() async {
            try {
              final pref = await SharedPreferences.getInstance();

              final userJson = pref.getString('user');

              if (userJson == null) return null;

              final loadedUser = LoginModelApi.fromLogin(jsonDecode(userJson));

              final salesController = SalesControllersApi();

              final loadedSale = await salesController.fetchSaleById(
                context: context,
                saleId: saleId!,
                webUri: webUri,
              );

              if (loadedSale == null) return null;

              return {'user': loadedUser, 'sale': loadedSale};
            } catch (e) {
              debugPrint("Edit route load error: $e");
              return null;
            }
          }

          return NoTransitionPage(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: loadData(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: Text("Failed to load sale")),
                  );
                }

                final data = snapshot.data!;

                return EditSaleScreen(user: data['user'], sale: data['sale']);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/sales/sales-report-preview',
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final user = extra['user'] as LoginModelApi;
          final sale = extra['sale'] as SaleModelApi;

          return NoTransitionPage(
            child: SalesExportPreviewScreen(user: user, salesData: [sale]),
          );
        },
      ),
      GoRoute(
        path: '/:company/settings',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                // 1. If state.extra is already LoginModelApi
                if (state.extra is LoginModelApi) {
                  return UserSettingsScreen();
                }

                // 2. If state.extra is String JSON
                if (state.extra is String) {
                  try {
                    final decoded = jsonDecode(state.extra as String);

                    LoginModelApi.fromLogin(decoded);

                    return UserSettingsScreen();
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

                // 3. Fallback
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

                    return UserSettingsScreen();
                  },
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/settings/company-detail',
        pageBuilder: (context, state) {
          return NoTransitionPage(child: CompanyDetailsScreen());
        },
      ),

      GoRoute(
        path: '/:company/settings/company-detail/edit',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final user = resolveUser(state.extra);

                if (user == null) {
                  return const Scaffold(
                    body: Center(child: Text('Invalid navigation state')),
                  );
                }

                return EditCompanyDetailsScreen(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/settings/tax-detail',
        pageBuilder: (context, state) {
          return NoTransitionPage(child: TaxDetailsScreen());
        },
      ),
      GoRoute(
        path: '/:company/settings/tax-detail/edit',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final user = resolveUser(state.extra);

                if (user == null) {
                  return const Scaffold(
                    body: Center(child: Text('Invalid navigation state')),
                  );
                }

                return EditTaxDetailsScreen(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/settings/bank-detail',
        pageBuilder: (context, state) {
          return NoTransitionPage(child: BankDetailsScreen());
        },
      ),

      GoRoute(
        path: '/:company/settings/bank-detail/edit',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final user = resolveUser(state.extra);

                if (user == null) {
                  return const Scaffold(
                    body: Center(child: Text('Invalid navigation state')),
                  );
                }

                return EditBankDetailsScreen(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:companyName/settings/account',
        pageBuilder: (context, state) {
          final companyName = state.pathParameters['companyName']!;
          return NoTransitionPage(
            child: AccountSettingScreen(companyName: companyName),
          );
        },
      ),
      GoRoute(
        path: '/:companyName/info-card',
        pageBuilder: (context, state) {
          final user = resolveUser(state.extra);
          return NoTransitionPage(child: UserInfoCard(user: user));
        },
      ),

      GoRoute(
        path: "/sales-Detail/:companyName/total-sales-detail",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final extra = state.extra;

                LoginModelApi? user;

                if (extra is LoginModelApi) {
                  user = extra;
                } else if (extra is Map<String, dynamic>) {
                  user = LoginModelApi.fromJson(jsonEncode(extra));
                } else if (extra is String) {
                  user = LoginModelApi.fromJson(extra);
                } else {
                  /// Fallback from session
                  user = UserSession.instance.value;
                }

                /// Final safety check
                if (user == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      context.go('/login-user');
                    }
                  });

                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return TotalSalesSummary(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/sales-Detail/:companyName/total-sold-detail",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final extra = state.extra;

                LoginModelApi? user;

                if (extra is LoginModelApi) {
                  user = extra;
                } else if (extra is Map<String, dynamic>) {
                  user = LoginModelApi.fromJson(jsonEncode(extra));
                } else if (extra is String) {
                  user = LoginModelApi.fromJson(extra);
                } else {
                  /// Fallback from session
                  user = UserSession.instance.value;
                }

                /// Final safety check
                if (user == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      context.go('/login-user');
                    }
                  });

                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return ItemSoldSummary(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/sales-Detail/:companyName/amount-due-summary",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final extra = state.extra;

                LoginModelApi? user;

                if (extra is LoginModelApi) {
                  user = extra;
                } else if (extra is Map<String, dynamic>) {
                  user = LoginModelApi.fromJson(jsonEncode(extra));
                } else if (extra is String) {
                  user = LoginModelApi.fromJson(extra);
                } else {
                  /// Fallback from session
                  user = UserSession.instance.value;
                }

                /// Final safety check
                if (user == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      context.go('/login-user');
                    }
                  });

                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return AmountDueSummary(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/sales-Detail/:companyName/total-revenue-summary",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final extra = state.extra;
                LoginModelApi? user;

                if (extra is LoginModelApi) {
                  user = extra;
                } else if (extra is Map<String, dynamic>) {
                  user = LoginModelApi.fromJson(jsonEncode(extra));
                } else if (extra is String) {
                  user = LoginModelApi.fromJson(extra);
                } else {
                  /// Fallback from session
                  user = UserSession.instance.value;
                }

                /// Final safety check
                if (user == null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (context.mounted) {
                      context.go('/login-user');
                    }
                  });

                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return TotalRevenueSummary(user: user);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: '/:company/sales/:saleId/sale-return',
        pageBuilder: (context, state) {
          final saleId = state.pathParameters['saleId'];
          final extra = state.extra;

          LoginModelApi? user;
          SaleModelApi? sale;

          /// SAFE extra parsing
          if (extra is Map<String, dynamic>) {
            final extraUser = extra['user'];
            final extraSale = extra['sale'];

            if (extraUser is LoginModelApi) {
              user = extraUser;
            } else if (extraUser is String) {
              try {
                user = LoginModelApi.fromLogin(jsonDecode(extraUser));
              } catch (_) {}
            }

            if (extraSale is SaleModelApi) {
              sale = extraSale;
            } else if (extraSale is String) {
              try {
                sale = SaleModelApi.fromJson(jsonDecode(extraSale));
              } catch (_) {}
            }
          }

          /// If both exist → return immediately
          if (user != null && sale != null) {
            return NoTransitionPage(
              child: SalesReturnScreen(user: user, sale: sale),
            );
          }

          /// Otherwise load from storage + API
          Future<Map<String, dynamic>?> loadUserAndSale() async {
            try {
              final pref = await SharedPreferences.getInstance();
              final userJson = pref.getString('user');

              if (userJson == null) return null;

              final decodedUser = jsonDecode(userJson);
              final loadedUser = LoginModelApi.fromLogin(decodedUser);

              final salesController = SalesControllersApi();

              final loadedSale = await salesController.fetchSaleById(
                context: context,
                saleId: saleId!,
                webUri: webUri,
              );

              if (loadedSale == null) return null;

              return {'user': loadedUser, 'sale': loadedSale};
            } catch (e) {
              debugPrint("Route Load Error: $e");
              return null;
            }
          }

          return NoTransitionPage(
            child: FutureBuilder<Map<String, dynamic>?>(
              future: loadUserAndSale(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: Text("Failed to load sale")),
                  );
                }

                final data = snapshot.data!;

                return SalesReturnScreen(
                  user: data['user'],
                  sale: data['sale'],
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: CustomerListScreen.routeName(':companyName'),
        pageBuilder: (context, state) {
          final extra = state.extra;

          LoginModelApi? user;

          if (extra is LoginModelApi) {
            user = extra;
          } else if (extra is String) {
            user = LoginModelApi.fromJson(extra);
          } else if (extra is Map<String, dynamic>) {
            user = LoginModelApi.fromLogin(extra);
          }

          if (user != null) {
            return NoTransitionPage(child: CustomerListScreen(user: user));
          }

          /// 🔁 Web Refresh Fallback
          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
              future: loadUserFromPref(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return CustomerListScreen(user: snapshot.data!);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: CreateCustomerScreen.routePath(':companyName'),
        pageBuilder: (context, state) {
          final extra = state.extra;

          LoginModelApi? user;

          if (extra is LoginModelApi) {
            user = extra;
          } else if (extra is String) {
            user = LoginModelApi.fromJson(extra);
          }

          if (user != null) {
            return NoTransitionPage(child: CreateCustomerScreen(user: user));
          }

          /// 🔁 Fallback
          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
              future: loadUserFromPref(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return CreateCustomerScreen(user: snapshot.data!);
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/:companyName/customers/:customerId",
        pageBuilder: (context, state) {
          final customerId = state.pathParameters['customerId']!;
          final extra = state.extra;

          LoginModelApi? user;

          if (extra is LoginModelApi) {
            user = extra;
          } else if (extra is String) {
            user = LoginModelApi.fromJson(extra);
          }

          if (user != null) {
            return NoTransitionPage(
              child: CustomerAccountScreen(user: user, customerId: customerId),
            );
          }

          /// 🔁 Web Refresh Safe
          return NoTransitionPage(
            child: FutureBuilder<LoginModelApi?>(
              future: loadUserFromPref(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }

                return CustomerAccountScreen(
                  user: snapshot.data!,
                  customerId: customerId,
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/:companyName/returns/return-preview/:returnId",
        pageBuilder: (context, state) {
          final returnId = state.pathParameters['returnId']!;
          final extra = state.extra;

          if (extra is Map<String, dynamic>) {
            return NoTransitionPage(
              child: ReturnInvoicePreviewScreen(
                returnData: extra['returnData'] as SaleReturnModelApi,
                saleData: extra['saleData'] as SaleModelApi?,
                user: extra['user'],
              ),
            );
          }

          return NoTransitionPage(
            child: ReturnInvoiceLoaderScreen(returnId: returnId),
          );
        },
      ),
      GoRoute(
        path: "/:companyName/customers/edit/:customerId",
        pageBuilder: (context, state) {
          final customerId = state.pathParameters['customerId']!;
          final extra = state.extra as Map<String, dynamic>?;

          /// ✅ CASE 1: Mobile (push → has extra)
          if (extra != null) {
            dynamic rawUser = extra["user"];
            final customer = extra["customer"];

            LoginModelApi? user;

            if (rawUser is LoginModelApi) {
              user = rawUser;
            } else if (rawUser is String) {
              user = LoginModelApi.fromJson(rawUser);
            } else if (rawUser is Map<String, dynamic>) {
              user = LoginModelApi.fromLogin(rawUser);
            }

            if (user != null) {
              return NoTransitionPage(
                child: EditCustomerScreen(user: user, customer: customer),
              );
            }
          }

          /// 🔥 CASE 2: Web (go → no extra)
          return NoTransitionPage(
            child: EditCustomerLoaderScreen(customerId: customerId),
          );
        },
      ),
      GoRoute(
        path: "/:companyName/customers/:customerId/settlement-and-payment",
        pageBuilder: (context, state) {
          final customerId = state.pathParameters['customerId']!;
          final extra = state.extra as Map<String, dynamic>?;

          /// ✅ CASE 1: Mobile (push → has extra)
          if (extra != null) {
            final customer = extra["customer"];
            final totalDue = (extra["totalDue"] ?? 0).toDouble();
            final totalCredit = (extra["totalCredit"] ?? 0).toDouble();
            final webUri = extra["webUri"];

            return NoTransitionPage(
              child: SettlementScreen(
                customer: customer,
                totalDue: totalDue,
                totalCredit: totalCredit,
                webUri: webUri,
              ),
            );
          }

          /// 🔥 CASE 2: Web (go → no extra)
          return NoTransitionPage(
            child: SettlementLoaderScreen(customerId: customerId),
          );
        },
      ),
      GoRoute(
        path: "/:companyName/customers/:customerId/settlement-receipt",
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;

          return NoTransitionPage(
            child: SettlementInvoicePreviewScreen(
              settlement: extra["settlement"],
              user: extra["user"],
            ),
          );
        },
      ),
      GoRoute(
        path: "/:companyName/customers/:customerId/sales",
        pageBuilder: (context, state) {
          final customerId = state.pathParameters['customerId']!;
          final extra = state.extra as Map<String, dynamic>?;

          if (extra != null) {
            final rawUser = extra["user"];
            final rawSale = extra["sale"];
            final customerName = extra["customerName"] as String?;

            final user = resolveUser(rawUser);

            SaleModelApi? sale;

            if (rawSale is SaleModelApi) {
              sale = rawSale;
            } else if (rawSale is Map<String, dynamic>) {
              sale = SaleModelApi.fromJson(rawSale);
            }

            if (user != null) {
              return NoTransitionPage(
                child: CustomerSalesFullScreen(
                  customerId: customerId,
                  user: user,
                  sale: sale,
                  customerName: customerName,
                ),
              );
            }
          }

          return NoTransitionPage(
            child: CustomerSalesLoaderScreen(customerId: customerId),
          );
        },
      ),
      GoRoute(
        path: "/:companyName/customers/:customerId/returns",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final customerId = state.pathParameters['customerId']!;
                final extra = state.extra as Map<String, dynamic>?;

                final user = resolveUser(extra?["user"]);
                final returns = extra?["returns"] as List?;
                final customerName = extra?["customerName"] as String?;

                if (user != null) {
                  return CustomerReturnsFullScreen(
                    customerId: customerId,
                    user: user,
                    customerName: customerName,
                    initialReturns: returns,
                  );
                }

                return const Scaffold(body: Center(child: Text("Loading...")));
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/:companyName/customers/:customerId/credits",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final customerId = state.pathParameters['customerId']!;
                final extra = state.extra as Map<String, dynamic>?;
                final user = resolveUser(extra?["user"]);
                final customerName = extra?["customerName"] as String?;
                if (user != null) {
                  return CustomerCreditsFullScreen(
                    customerId: customerId,
                    user: user,
                    customerName: customerName,
                  );
                }

                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              },
            ),
          );
        },
      ),

      GoRoute(
        path: "/:companyName/customers/:customerId/payments",
        pageBuilder: (context, state) {
          return NoTransitionPage(
            child: Builder(
              builder: (context) {
                final customerId = state.pathParameters['customerId']!;
                final extra = state.extra as Map<String, dynamic>?;
                final user = resolveUser(extra?["user"]);
                final customerName = extra?["customerName"] as String?;
                if (user != null) {
                  return CustomerPaymentsFullScreen(
                    customerId: customerId,
                    user: user,
                    customerName: customerName,
                  );
                }

                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              },
            ),
          );
        },
      ),
    ],
  );
}
