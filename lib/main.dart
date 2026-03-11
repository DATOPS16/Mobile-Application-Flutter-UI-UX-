import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'start.dart';
import 'authentication_module/forgot_password.dart';
import 'authentication_module/login.dart';
import 'authentication_module/sign_up.dart';
import 'cart_module/cart.dart';
import 'cart_module/cart_page.dart';
import 'dashboard_module/user_dashboard.dart';
import 'dashboard_module/admin_dashboard.dart';
import 'menu_management_module/menu_list.dart';
import 'menu_management_module/edit_menu.dart';
import 'menu_management_module/create_menu.dart';
import 'menu_module/menu.dart';
import 'menu_module/menu_cat.dart';
import 'menu_module/product_detail.dart';
import 'order_management_module/orders.dart';
import 'order_management_module/past_order.dart';
import 'payment_module/checkout.dart';
import 'payment_module/payment.dart';
import 'payment_module/summary.dart';
import 'profile_module/profile.dart';
import 'reward_management_module/create_edit_reward.dart';
import 'reward_management_module/reward_overview.dart';
import 'reward_module/reward.dart';
import 'stock_management_module/create_ingredient.dart';
import 'stock_management_module/edit_ingredient.dart';
import 'stock_management_module/ingredient_list.dart';
import 'user_management_module/user_list.dart';
import 'product.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(ChangeNotifierProvider(create: (_) => CartProvider(), child: const MainApp()));
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: const Start(),
      routes: {
        '/start': (context) => const Start(),
        '/forgot_password': (context) => ForgotPassword(),
        '/login': (context) => Login(),
        '/sign_up': (context) => SignUp(),
        '/cart': (context) => const Cart(),
        '/user_dashboard': (context) => UserDashboard(),
        '/admin_dashboard': (context) => AdminDashboard(),
        '/menu_list': (context) => MenuList(),
        '/edit_menu': (context) => EditMenu(),
        '/create_menu': (context) => CreateMenu(),
        '/menu': (context) => Menu(),
        '/menu_cat': (ctx) {
          final cat = ModalRoute.of(ctx)!.settings.arguments as String;
          return MenuCat(categoryFilter: cat);
        },
        '/product_detail': (ctx) {
          final product = ModalRoute.of(ctx)!.settings.arguments as Product;
          return ProductDetail(product: product);
        },
        '/orders': (context) => Orders(),
        '/past_order': (context) => PastOrder(),
        '/checkout': (context) => Checkout(),
        '/payment': (context) => Payment(),
        '/summary': (context) => Summary(),
        '/profile': (context) => Profile(),
        '/create_edit_reward': (context) => CreateEditReward(),
        '/reward_overview': (context) => RewardOverview(),
        '/reward': (context) => Reward(),
        '/ingredient_list': (context) => IngredientList(),
        '/create_ingredient': (context) => CreateIngredient(),
        '/edit_ingredient': (context) => EditIngredient(),
        '/user_list': (context) => UserList()
      },
    );
  }
}
