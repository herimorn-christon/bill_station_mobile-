import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

// Simple Order model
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
  final String tin; // <-- Add this line
  final int discountRate; // <-- Add this line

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
    required this.tin, // <-- Add this line
    required this.discountRate, // <-- Add this line
  });

  // Factory constructor to parse from JSON
  factory Order.fromJson(Map<String, dynamic> json) {
    // Handle the truck_volume parsing more carefully
    var volumeValue = json['truck_volume'];
    int parsedVolume;

    if (volumeValue is int) {
      parsedVolume = volumeValue;
    } else if (volumeValue is double) {
      parsedVolume = volumeValue.round();
    } else {
      parsedVolume = double.parse(volumeValue?.toString() ?? '0').round();
    }

    // Safely parse order_id as int
    int parsedOrderId;
    if (json['order_id'] is int) {
      parsedOrderId = json['order_id'];
    } else if (json['order_id'] is String) {
      parsedOrderId = int.tryParse(json['order_id']) ?? 0;
    } else {
      parsedOrderId = 0;
    }

    // Safely parse discount_rate as int
    int parsedDiscountRate;
    if (json['discount_rate'] is int) {
      parsedDiscountRate = json['discount_rate'];
    } else if (json['discount_rate'] is String) {
      parsedDiscountRate = int.tryParse(json['discount_rate']) ?? 0;
    } else if (json['discount_rate'] is double) {
      parsedDiscountRate = (json['discount_rate'] as double).round();
    } else {
      parsedDiscountRate = 0;
    }

    return Order(
      orderId: parsedOrderId,
      batchNumber: json['batch_number'] ?? '',
      truckPlate: json['truck_plate'] ?? '',
      customerName: json['customer_name'] ?? '',
      productName: json['product_name'] ?? '',
      truckVolume: parsedVolume,
      status: json['order_status'] ?? '',
      orderDate: DateTime.parse(json['order_date']),
      rejectionReason: json['rejection_reason'],
      tin: (json['customer_tin'] ?? '').toString(),
      discountRate: parsedDiscountRate, // <-- Use the parsed value
    );
  }
}

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  // Orders data
  List<Order> _orders = [];

  // Loading and error states
  bool _loading = true;
  String? _error;

  // Token from SharedPreferences
  String _token = "";

  // Filter by customer
  String? _selectedCustomer;
  List<String> _uniqueCustomers = [];

  // Pagination
  int _currentPage = 1; // Current page
  final int _pageSize = 5; // Number of items per page

  // Endpoint
  // final String _ordersEndpoint = 'http://204.12.227.240:5000/api/orders';
  String get _ordersEndpoint => '${dotenv.env['PRODUCTION_URL_API']}orders';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  // Load user data from shared preferences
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
    } else {
      setState(() {
        _loading = false;
        _error = 'No user data found in storage.';
      });
    }
  }

  // Fetch orders from the server
  Future<void> _fetchOrders() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await http.get(
        Uri.parse(_ordersEndpoint),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final fetchedOrders = data
            .map((jsonItem) => Order.fromJson(jsonItem))
            .toList();

        // Build a unique customer list
        final uniqueCustomers =
            fetchedOrders
                .map((order) => order.customerName)
                .where((name) => name.isNotEmpty)
                .toSet()
                .toList()
              ..sort();

        setState(() {
          _orders = fetchedOrders.cast<Order>();
          _uniqueCustomers = uniqueCustomers;
          _currentPage = 1; // Reset to first page on new fetch
        });
      } else {
        setState(() {
          _error = 'Error: Server returned status ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Failed to fetch orders: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  // Local pagination & filtering
  List<Order> get _filteredOrders {
    if (_selectedCustomer == null || _selectedCustomer!.isEmpty) {
      return _orders;
    }
    return _orders
        .where(
          (order) => order.customerName.toLowerCase().contains(
            _selectedCustomer!.toLowerCase(),
          ),
        )
        .toList();
  }

  int get _totalPages {
    if (_filteredOrders.isEmpty) return 1;
    return (_filteredOrders.length / _pageSize).ceil();
  }

  List<Order> get _displayedOrders {
    if (_filteredOrders.isEmpty) return [];
    final startIndex = (_currentPage - 1) * _pageSize;
    var endIndex = startIndex + _pageSize;
    if (endIndex > _filteredOrders.length) {
      endIndex = _filteredOrders.length;
    }
    return _filteredOrders.sublist(startIndex, endIndex);
  }

  // Helper to format date nicely
  String _formatDate(DateTime date) {
    return '${date.toLocal()}'.split('.')[0]; // e.g. "2025-03-25 14:20:00"
  }

  // Example method to confirm an order (to be implemented)
  Future<void> _confirmOrder(Order order) async {
    final selectedNozzle = await _showNozzleSelectionDialog();

    if (selectedNozzle != null) {
      final String apiUrl = dotenv.env['PUMP_TRANSACTION_URL']!;
      final Map<String, dynamic> payload = {
        'PumpID': selectedNozzle,
        'CustomerName': order.customerName,
        'TIN': order.tin,
        'PlateNo': order.truckPlate,
        'BatchNo': order.batchNumber,
        'DiscountRate': order.discountRate,
        'OrderID': order.orderId,
      };

      print('Sending pump transaction payload: ${json.encode(payload)}');

      try {
        final response = await http.post(
          Uri.parse(
            'http://192.168.1.130:5558/api/v2/order',
          ), // <-- Use the correct endpoint
          headers: {
            'Authorization': 'Bearer $_token',
            'Content-Type': 'application/json',
          },
          body: json.encode(payload),
        );

        print(
          'Pump transaction response: ${response.statusCode} ${response.body}',
        );
        // print('response:${json.encode(response)}');

        if (response.statusCode == 200) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pump transaction sent successfully!'),
              backgroundColor: Colors.green,
            ),
          );

          // Update order status after successful pump transaction
          try {
            final statusResponse = await http.put(
              Uri.parse('${dotenv.env['PRODUCTION_URL_API']}orders/update_status'),
              headers: {
                'Authorization': 'Bearer $_token',
                'Content-Type': 'application/json',
              },
              body: json.encode({
                'OrderID': order.orderId,
                'Status': 'processing', // or whatever status you want to set
              }),
            );

            if (statusResponse.statusCode == 200) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Order status updated successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Failed to update order status: ${statusResponse.body}',
                  ),
                  backgroundColor: Colors.red,
                ),
              );
            }
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error updating order status: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }

          await _fetchOrders();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed: ${response.body}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // Show dialog to select pump nozzle
  Future<int?> _showNozzleSelectionDialog() async {
    int? selectedNozzle = 1; // Default selection

    return showDialog<int?>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Choose a Pump Nozzle'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return DropdownButton<int>(
                value: selectedNozzle,
                isExpanded: true,
                items: List.generate(8, (index) => index + 1).map((int value) {
                  return DropdownMenuItem<int>(
                    value: value,
                    child: Text('Nozzle $value'),
                  );
                }).toList(),
                onChanged: (int? newValue) {
                  setState(() {
                    selectedNozzle = newValue;
                  });
                },
              );
            },
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop(null);
              },
            ),
            TextButton(
              child: const Text(
                'Confirm',
                style: TextStyle(color: Colors.black),
              ),
              onPressed: () {
                Navigator.of(context).pop(selectedNozzle);
              },
            ),
          ],
        );
      },
    );
  }

  // Clears the selected customer filter
  void _clearCustomerFilter() {
    setState(() {
      _selectedCustomer = null;
      _currentPage = 1;
    });
  }

  // Builds the search/auto-complete field
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.red.shade100, width: 1.2),
          ),
          child: Row(
            children: [
              Expanded(
                child: Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return const Iterable<String>.empty();
                    }
                    return _uniqueCustomers.where((String option) {
                      return option.toLowerCase().contains(
                        textEditingValue.text.toLowerCase(),
                      );
                    });
                  },
                  displayStringForOption: (String option) => option,
                  onSelected: (String selection) {
                    setState(() {
                      _selectedCustomer = selection;
                      _currentPage = 1;
                    });
                  },
                  fieldViewBuilder:
                      (context, controller, focusNode, onFieldSubmitted) {
                        return TextField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            hintText: 'Search customers...',
                            border: InputBorder.none,
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.red.shade300,
                            ),
                          ),
                        );
                      },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: MediaQuery.of(context).size.width - 64,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.withOpacity(0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                title: Text(option),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_selectedCustomer != null && _selectedCustomer!.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear, color: Colors.red),
                  onPressed: _clearCustomerFilter,
                  splashRadius: 20,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Builds the pagination row (Previous / Next)
  Widget _buildPaginationControls() {
    if (_filteredOrders.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Previous
          if (_currentPage > 1)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _currentPage--;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[600],
                foregroundColor: Colors.white,
              ),
              child: const Text('Previous'),
            ),
          const SizedBox(width: 16),
          // Page indicator
          Text('Page $_currentPage of $_totalPages'),
          const SizedBox(width: 16),
          // Next
          if (_currentPage < _totalPages)
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _currentPage++;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[600],
                foregroundColor: Colors.white,
              ),
              child: const Text('Next'),
            ),
        ],
      ),
    );
  }

  // Builds the list of orders (or error/loading states)
  Widget _buildOrdersList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    } else if (_error != null) {
      return Center(
        child: Text(
          _error!,
          style: const TextStyle(
            color: Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
          textAlign: TextAlign.center,
        ),
      );
    } else if (_orders.isEmpty) {
      return const Center(
        child: Text('No orders found.', style: TextStyle(fontSize: 16)),
      );
    }

    final ordersToShow = _displayedOrders;
    if (ordersToShow.isEmpty) {
      // Means current page has no items (e.g., user filtered to a page with no data).
      return const Center(
        child: Text(
          'No orders match your filter on this page.',
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return ListView.separated(
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemCount: ordersToShow.length,
      itemBuilder: (context, index) {
        final order = ordersToShow[index];
        Color statusColor;
        switch (order.status.toLowerCase()) {
          case 'pending':
            statusColor = Colors.orange;
            break;
          case 'confirmed':
            statusColor = Colors.green;
            break;
          case 'rejected':
            statusColor = Colors.red;
            break;
          default:
            statusColor = Colors.blueGrey;
        }
        return Card(
          color: Colors.white,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 18.0,
              horizontal: 16.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.red.shade100,
                      radius: 26,
                      child: const Icon(
                        Icons.local_shipping,
                        color: Colors.red,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batch #${order.batchNumber}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          Text(
                            order.customerName,
                            style: const TextStyle(
                              fontSize: 15,
                              color: Colors.black54,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        order.status,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag,
                      color: Colors.red.shade300,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Product: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      order.productName,
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.confirmation_number,
                      color: Colors.red.shade300,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Truck Plate: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      order.truckPlate,
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.local_gas_station,
                      color: Colors.red.shade300,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Volume: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      '${order.truckVolume} L',
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (order.rejectionReason != null &&
                    order.rejectionReason!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(
                      'Rejection: ${order.rejectionReason}',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Colors.red.shade300,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Order Date: ${_formatDate(order.orderDate)}',
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const Spacer(),
                    if (order.status.toLowerCase() == 'pending')
                      ElevatedButton.icon(
                        onPressed: () => _confirmOrder(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 4,
                        ),
                        icon: const Icon(Icons.send, size: 18),
                        label: const Text('Send'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Main build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        backgroundColor: Colors.red.shade700,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchOrders,
            tooltip: 'Refresh Orders',
          ),
        ],
      ),
      backgroundColor: Colors.grey[100],
      body: Column(
        children: [
          _buildSearchBar(),
          if (_selectedCustomer != null && _selectedCustomer!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 4.0,
              ),
              child: Chip(
                label: Text(
                  'Filtered by: $_selectedCustomer',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.red.shade50,
                labelStyle: const TextStyle(color: Colors.red),
                deleteIcon: const Icon(Icons.close, color: Colors.red),
                onDeleted: _clearCustomerFilter,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: Colors.red.shade200),
                ),
              ),
            ),
          Expanded(child: _buildOrdersList()),
          _buildPaginationControls(),
        ],
      ),
    );
  }
}
