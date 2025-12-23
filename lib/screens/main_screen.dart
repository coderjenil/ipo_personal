import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/ipo_data.dart';
import '../services/data_service.dart';
import 'home_tab.dart';
import 'users_tab.dart';
import 'banks_tab.dart';
import 'profit_tab.dart';

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final screens = [
    HomeTab(),
    UsersTab(),
    BanksTab(),
    ProfitTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
          if (index == 3) {
            final profitController = Get.find<ProfitTabController>();
            profitController.loadData();
          }
        },
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'IPOs'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Users'),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance), label: 'Banks'),
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Profits'),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton(
        onPressed: () => _showAddIpoDialog(),
        child: Icon(Icons.add),
        backgroundColor: Colors.green,
      )
          : null,
    );
  }

  void _showAddIpoDialog() async {
    final nameController = TextEditingController();
    final amountController = TextEditingController(); // ✅ ADD AMOUNT CONTROLLER

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.trending_up, color: Colors.green),
            SizedBox(width: 12),
            Text('Add New IPO'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'IPO Name',
                hintText: 'e.g., Tata Technologies',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.business),
              ),
            ),
            SizedBox(height: 16), // ✅ SPACING
            // ✅ NEW INVESTED AMOUNT FIELD
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: 'Invested Amount',
                hintText: 'e.g., 14000',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.currency_rupee),
                prefixText: '₹',
              ),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () async {
              // ✅ VALIDATE BOTH FIELDS
              if (nameController.text.isEmpty) {
                Get.snackbar(
                  'Error',
                  'Please enter IPO name',
                  backgroundColor: Colors.orange.shade600,
                  colorText: Colors.white,
                );
                return;
              }

              if (amountController.text.isEmpty) {
                Get.snackbar(
                  'Error',
                  'Please enter invested amount',
                  backgroundColor: Colors.orange.shade600,
                  colorText: Colors.white,
                );
                return;
              }

              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) {
                Get.snackbar(
                  'Error',
                  'Please enter valid amount',
                  backgroundColor: Colors.orange.shade600,
                  colorText: Colors.white,
                );
                return;
              }

              try {
                final ipo = IPO(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text.trim(),
                  investedAmount: amount, // ✅ USE USER INPUT
                );
                await DataService.addIpo(ipo);
                Get.back();
                Get.find<HomeTabController>().loadIpos();
                Get.snackbar(
                  'Success',
                  'IPO "${nameController.text}" added with ₹${amount.toStringAsFixed(0)}',
                  backgroundColor: Colors.green.shade600,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.TOP,
                );
              } catch (e) {
                Get.snackbar('Error', 'Failed to add IPO: $e');
              }
            },
            child: Text('Add IPO'),
          ),
        ],
      ),
    );
  }
}
