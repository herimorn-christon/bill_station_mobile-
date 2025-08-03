import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// Model class for sidebar menu items (reused for quick actions here).
class MenuItem {
  final String label;
  final IconData icon;
  MenuItem({required this.label, required this.icon});
}

// Model class for customer data.
class CustomerData {
  final String customerName;
  final String customerTIN;
  final String status;
  final int discountRate;
  final List<Order> recentOrders;
  CustomerData({
    required this.customerName,
    required this.customerTIN,
    required this.status,
    required this.discountRate,
    required this.recentOrders,
  });
}

// Model class for an order.
class Order {
  final String orderId;
  final String batchNumber;
  final String productName;
  final int volume;
  final String status;
  Order({
    required this.orderId,
    required this.batchNumber,
    required this.productName,
    required this.volume,
    required this.status,
  });
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Tracks which quick-action icon is selected at the top.

  // Tracks which bottom nav item is selected (Home or Settings).
  int _bottomIndex = 0;

  // Quick-action menu configuration.
  final List<MenuItem> menuItems = [
    MenuItem(label: 'Dashboard', icon: Icons.dashboard),
    MenuItem(label: 'Orders', icon: Icons.shopping_cart),
    MenuItem(label: 'Summary', icon: Icons.summarize),
    MenuItem(label: 'Profiles', icon: Icons.person),
    // MenuItem(label: 'Services', icon: Icons.miscellaneous_services),
    // MenuItem(label: 'Settings', icon: Icons.settings),
  ];

  // Colors for the app.
  final Color primaryColor = const Color(0xFFB71C1C);
  final Color accentColor = const Color(0xFFFF5252);
  final Color backgroundColor = const Color(0xFFF7F7F7);
  final Color textColor = Colors.black87;

  // Sample data placeholders.
  bool loading = false;
  String? error;
  CustomerData? customerData;

  // Variables to store user details
  String _attendantName = "Guest";
  String _role = "";
  String _phone = "";

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Load user data from shared preferences.
  Future<void> _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? userDataJson = prefs.getString('data');

    print("Stored data: $userDataJson");

    if (userDataJson != null) {
      final Map<String, dynamic> userData = json.decode(userDataJson);
      setState(() {
        // Access nested data object for attendant details
        if (userData['data'] != null) {
          _attendantName = userData['data']['attendant_name'] ?? "Guest";
          _phone = userData['data']['phone'] ?? "";
        }
        _role = userData['role'] ?? "";
      });
    }
  }

  // Helper widgets for customer information.
  Widget _infoTile(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: Colors.grey[700])),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  Widget _statusTile(String label, String status) {
    IconData icon;
    Color statusColor;
    if (status.toLowerCase() == 'active') {
      icon = Icons.check_circle;
      statusColor = Colors.green;
    } else {
      icon = Icons.error;
      statusColor = Colors.red;
    }
    return Row(
      children: [
        Text(
          "$label: ",
          style: TextStyle(fontSize: 14, color: Colors.grey[700]),
        ),
        Icon(icon, color: statusColor, size: 18),
        const SizedBox(width: 4),
        Text(
          status,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Top header with gradient and user info
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFB71C1C), Color(0xFFFF5252)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: SafeArea(
                bottom: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: Colors.white.withOpacity(0.15),
                      child: Icon(Icons.person, color: Colors.white, size: 38),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Welcome",
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _attendantName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (_phone.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.phone,
                                  color: Colors.white.withOpacity(0.9),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _phone,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          if (_role.isNotEmpty)
                            Row(
                              children: [
                                Icon(
                                  Icons.verified_user,
                                  color: Colors.white.withOpacity(0.9),
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _role,
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.9),
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Main content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Grid of menu items
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 18,
                    childAspectRatio: 1.3,
                    children: menuItems
                        .map(
                          (item) => Material(
                            color: Colors.white,
                            elevation: 6,
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () {
                                setState(() {});
                                switch (item.label) {
                                  case 'Summary':
                                    Navigator.pushNamed(
                                      context,
                                      '/order-summary',
                                    );
                                    break;
                                  case 'Orders':
                                    Navigator.pushNamed(context, '/orders');
                                    break;
                                  case 'Profiles':
                                    Navigator.pushNamed(context, '/profiles');
                                    break;
                                  case 'Services':
                                    Navigator.pushNamed(context, '/services');
                                    break;
                                  case 'Settings':
                                    Navigator.pushNamed(context, '/settings');
                                    break;
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(18),
                                child: SingleChildScrollView(
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: accentColor.withOpacity(
                                              0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          padding: const EdgeInsets.all(14),
                                          child: Icon(
                                            item.icon,
                                            color: primaryColor,
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Flexible(
                                        child: Text(
                                          item.label,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 28),

                  // Loading indicator
                  if (loading) const Center(child: CircularProgressIndicator()),

                  // Error Message
                  if (error != null)
                    Container(
                      margin: const EdgeInsets.only(top: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: accentColor.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning, color: accentColor),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              error!,
                              style: TextStyle(color: accentColor),
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Display Customer Data if available
                  if (customerData != null) ...[
                    const SizedBox(height: 18),
                    Material(
                      color: Colors.white,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: _infoTile(
                                    "Customer Name",
                                    customerData!.customerName,
                                  ),
                                ),
                                Expanded(
                                  child: _infoTile(
                                    "TIN",
                                    customerData!.customerTIN,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _statusTile(
                                    "Status",
                                    customerData!.status,
                                  ),
                                ),
                                Expanded(
                                  child: _infoTile(
                                    "Discount Rate",
                                    "${customerData!.discountRate}%",
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      "Recent Orders",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Material(
                      color: Colors.white,
                      elevation: 2,
                      borderRadius: BorderRadius.circular(14),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: customerData!.recentOrders.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final order = customerData!.recentOrders[index];
                          Color badgeColor;
                          switch (order.status.toLowerCase()) {
                            case 'completed':
                              badgeColor = Colors.green;
                              break;
                            case 'rejected':
                              badgeColor = Colors.red;
                              break;
                            default:
                              badgeColor = Colors.orange;
                          }
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: accentColor.withOpacity(0.13),
                              child: Icon(
                                Icons.local_shipping,
                                color: primaryColor,
                              ),
                            ),
                            title: Text(
                              "Batch #${order.batchNumber}",
                              style: TextStyle(
                                color: textColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              "${order.productName} - ${order.volume}L",
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: badgeColor.withOpacity(0.13),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                order.status,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: badgeColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        currentIndex: _bottomIndex,
        onTap: (index) {
          setState(() {
            _bottomIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
