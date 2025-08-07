import 'package:flutter/material.dart';
import 'order_summary_screen.dart';

class AllOrdersByStatusScreen extends StatefulWidget {
  final String status;
  final List<Order> orders;

  const AllOrdersByStatusScreen({
    Key? key,
    required this.status,
    required this.orders,
  }) : super(key: key);

  @override
  State<AllOrdersByStatusScreen> createState() =>
      _AllOrdersByStatusScreenState();
}

class _AllOrdersByStatusScreenState extends State<AllOrdersByStatusScreen> {
  int _currentPage = 1;
  final int _pageSize = 10;

  List<Order> get _paginatedOrders {
    final start = (_currentPage - 1) * _pageSize;
    final end = (_currentPage * _pageSize).clamp(0, widget.orders.length);
    return widget.orders.sublist(start, end);
  }

  int get _totalPages => (widget.orders.length / _pageSize).ceil();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.status.toUpperCase()} Orders')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _paginatedOrders.length,
              itemBuilder: (context, index) {
                final order = _paginatedOrders[index];
                return ListTile(
                  title: Text('Batch #${order.batchNumber}'),
                  subtitle: Text(order.customerName),
                  trailing: Text('${order.truckVolume}L'),
                );
              },
            ),
          ),
          if (_totalPages > 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: _currentPage > 1
                        ? () => setState(() => _currentPage--)
                        : null,
                  ),
                  Text('Page $_currentPage of $_totalPages'),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: _currentPage < _totalPages
                        ? () => setState(() => _currentPage++)
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
