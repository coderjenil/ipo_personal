import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/ipo_data.dart';
import '../services/data_service.dart';
import 'home_tab.dart';
import 'users_tab.dart';
import 'banks_tab.dart';
import 'profit_tab.dart';
import '../services/backup_restore_service.dart';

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
    final amountController = TextEditingController();
    DateTime? selectedDate;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.trending_up, color: Colors.green),
              SizedBox(width: 12),
              Text('Add New IPO'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // IPO NAME
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'IPO Name',
                    hintText: 'e.g., Tata Technologies',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                ),
                SizedBox(height: 16),

                // INVESTED AMOUNT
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
                SizedBox(height: 16),

                // ✅ LISTING DATE PICKER
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (date != null) {
                      setState(() => selectedDate = date);
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Listing Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          selectedDate != null
                              ? DateFormat('dd MMM yyyy').format(selectedDate!)
                              : 'Select listing date',
                          style: TextStyle(
                            color: selectedDate != null ? Colors.black : Colors.grey,
                          ),
                        ),
                        Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
                // ✅ VALIDATE ALL 3 FIELDS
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

                if (selectedDate == null) {
                  Get.snackbar(
                    'Error',
                    'Please select listing date',
                    backgroundColor: Colors.orange.shade600,
                    colorText: Colors.white,
                  );
                  return;
                }

                try {
                  final ipo = IPO(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text.trim(),
                    investedAmount: amount,
                    listingDate: DateFormat('dd MMM yyyy').format(selectedDate!), // ✅ SAVE DATE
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
      ),
    );
  }


  String _getTitle() {
    switch (_currentIndex) {
      case 0: return 'IPO Manager';
      case 1: return 'Users';
      case 2: return 'Banks';
      case 3: return 'Profits';
      default: return 'IPO Manager';
    }
  }



}
