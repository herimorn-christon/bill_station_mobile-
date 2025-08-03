import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import './screens/login_screen.dart';
import './screens/dashboard_screen.dart';
import './screens/orders_screen.dart';
import './screens/profiles_screen.dart';
import './screens/services_screen.dart';
import './screens/settings_screen.dart';
import './screens/order_summary_screen.dart';

Future<void> main() async {
  await dotenv.load();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Disable the debug banner.
      title: 'Bill Station',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      // Use named routes for navigation.
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/dashboard': (context) => const DashboardScreen(),
        '/orders': (context) => const OrdersScreen(),
        '/order-summary': (context) => const OrderSummaryScreen(),
        '/profiles': (context) => const ProfilesScreen(),
        '/services': (context) => const ServicesScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}
