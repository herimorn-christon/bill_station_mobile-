import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'all_orders_by_status_screen.dart';

class Order {
  final int orderId;
  final String batchNumber;
  final String truckPlate;
  final String customerName;
  final String productName;
  final int truckVolume;
  final String status;
  final DateTime orderDate;
  final String? rejectionReason;

  Order({
    required this.orderId,
    required this.batchNumber,
    required this.truckPlate,
    required this.customerName,
    required this.productName,
    required this.truckVolume,
    required this.status,
    required this.orderDate,
    this.rejectionReason,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    var volumeValue = json['truck_volume'];
    int parsedVolume;

    if (volumeValue is int) {
      parsedVolume = volumeValue;
    } else if (volumeValue is double) {
      parsedVolume = volumeValue.round();
    } else {
      parsedVolume = double.parse(volumeValue?.toString() ?? '0').round();
    }

    return Order(
      orderId: json['order_id'] as int,
      batchNumber: json['batch_number'] ?? '',
      truckPlate: json['truck_plate'] ?? '',
      customerName: json['customer_name'] ?? '',
      productName: json['product_name'] ?? '',
      truckVolume: parsedVolume,
      status: json['order_status'] ?? '',
      orderDate: DateTime.parse(json['order_date']),
      rejectionReason: json['rejection_reason'],
    );
  }
}

class OrderSummaryScreen extends StatefulWidget {
  const OrderSummaryScreen({super.key});

  @override
  State<OrderSummaryScreen> createState() => _OrderSummaryScreenState();
}

class _OrderSummaryScreenState extends State<OrderSummaryScreen> {
  List<Order> _orders = [];
  bool _loading = true;
  String? _error;
  String _token = "";

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? userDataJson = prefs.getString('data');

    if (userDataJson != null) {
      final Map<String, dynamic> userData = json.decode(userDataJson);
      if (userData['token'] != null) {
        _token = userData['token'];
        await _fetchOrders();
      } else {
        setState(() {
          _loading = false;
          _error = 'No authentication token found in storage.';
        });
      }
    }
  }

  Future<void> _fetchOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final String apiUrl = dotenv.env['PRODUCTION_URL_API']!;
      final response = await http.get(
        Uri.parse('${apiUrl}orders'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          _orders = data.map((jsonItem) => Order.fromJson(jsonItem)).toList();
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Error: Server returned status ${response.statusCode}';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to fetch orders: $e';
        _loading = false;
      });
    }
  }

  Map<String, List<Order>> _getOrdersByStatus() {
    final Map<String, List<Order>> ordersByStatus = {};
    for (var order in _orders) {
      if (!ordersByStatus.containsKey(order.status)) {
        ordersByStatus[order.status] = [];
      }
      ordersByStatus[order.status]!.add(order);
    }
    return ordersByStatus;
  }

  Color _getStatusColor(String status, BuildContext context) {
    final theme = Theme.of(context);
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.red;
      case 'confirmed':
        return theme.colorScheme.primary;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildStatusCard(
    String status,
    List<Order> orders,
    BuildContext context,
  ) {
    final statusColor = _getStatusColor(status, context);
    IconData statusIcon;
    switch (status.toLowerCase()) {
      case 'pending':
        statusIcon = Icons.hourglass_top_rounded;
        break;
      case 'confirmed':
        statusIcon = Icons.check_circle_outline;
        break;
      case 'rejected':
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusIcon = Icons.info_outline;
    }
    return Material(
      color: Colors.white,
      elevation: 5,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          // TODO: Implement navigation with filtered orders
        },
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Icon(statusIcon, color: statusColor, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      '${orders.length}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(thickness: 1.2),
              if (orders.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Recent Orders',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                ...orders
                    .take(3)
                    .map(
                      (order) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Batch #${order.batchNumber}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.person,
                                        color: Colors.grey,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        order.customerName,
                                        style: TextStyle(
                                          color: Colors.grey[600],
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                Icon(
                                  Icons.local_gas_station,
                                  color: Colors.redAccent,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${order.truckVolume}L',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                if (orders.length > 3)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AllOrdersByStatusScreen(
                              status: status,
                              orders: orders,
                            ),
                          ),
                        );
                      },
                      child: Text(
                        'View all ${orders.length} orders',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ] else ...[
                Center(
                  child: Text(
                    'No orders available',
                    style: TextStyle(color: Colors.grey[600], fontSize: 14),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersByStatus = _getOrdersByStatus();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Summary'),
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Orders',
            onPressed: _fetchOrders,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _fetchOrders,
              child: ordersByStatus.isNotEmpty
                  ? ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: ordersByStatus.keys.length,
                      itemBuilder: (context, index) {
                        final status = ordersByStatus.keys.elementAt(index);
                        final orders = ordersByStatus[status]!;
                        return _buildStatusCard(status, orders, context);
                      },
                    )
                  : ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.6,
                          child: Center(
                            child: Text(
                              'No orders found',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
    );
  }
}
