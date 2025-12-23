import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/ipo_data.dart';
import '../models/charge_models.dart';
import '../services/data_service.dart';
import 'profit_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class UserProfitDetailScreen extends StatelessWidget {
  final String userName;
  final ProfitTabController controller;

  const UserProfitDetailScreen({super.key,
    required this.userName,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final person = controller.persons.firstWhereOrNull((p) => p.name == userName);
      if (person == null) {
        return Scaffold(
          appBar: AppBar(title: Text('User Not Found')),
          body: Center(child: Text('User data not available')),
        );
      }

      final grossProfit = controller.getUserGrossProfit(userName);
      final netProfit = controller.getUserNetProfit(userName);
      final instantCharge = controller.getInstantCharge(userName);
      final tax20Percent = controller.get20PercentTax(userName);
      final breakdown = controller.get20PercentBreakdown(userName);
      final payments = controller.chargePayments[userName] ?? [];

      double totalPaid = 0;
      for (var payment in payments) {
        totalPaid += payment.amount;
      }
      final pending = tax20Percent - totalPaid;

      return Scaffold(
        appBar: AppBar(
          title: Text(userName.toUpperCase()),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Summary Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: netProfit >= 0
                        ? [Colors.green.shade400, Colors.green.shade700]
                        : [Colors.red.shade400, Colors.red.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.white,
                      child: Text(
                        userName[0].toUpperCase(),
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: netProfit >= 0
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _getUserTypeLabel(person.userType),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'NET PROFIT',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '₹${netProfit.toStringAsFixed(0)}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatColumn('Gross Profit', '₹${grossProfit.toStringAsFixed(0)}'),
                        Container(width: 1, height: 30, color: Colors.white.withOpacity(0.5)),
                        _buildStatColumn('Instant Charge', instantCharge > 0 ? '₹${instantCharge.toStringAsFixed(0)}' : '-'),
                        Container(width: 1, height: 30, color: Colors.white.withOpacity(0.5)),
                        _buildStatColumn('20% Tax', tax20Percent > 0 ? '₹${tax20Percent.toStringAsFixed(0)}' : '-'),
                      ],
                    ),
                  ],
                ),
              ),

              // IPO List
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'IPO BREAKDOWN',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 12),
                    ...breakdown.map((item) {
                      final ipoName = item['ipoName'] as String;
                      final profit = item['profit'] as double;
                      final tax = item['tax'] as double;

                      return Card(
                        margin: EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ipoName,
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Profit:', style: TextStyle(color: Colors.grey[600])),
                                  Text('₹${profit.toStringAsFixed(0)}',
                                      style: TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              if (person.userType == 'mixed') ...[
                                SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('20% Tax:', style: TextStyle(color: Colors.orange[600])),
                                    Text('₹${tax.toStringAsFixed(0)}',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),

                    // 20% Tax Section (Only for mixed type)
                    if (person.userType == 'mixed' && tax20Percent > 0) ...[
                      SizedBox(height: 24),
                      Divider(thickness: 2),
                      SizedBox(height: 16),
                      Text(
                        '20% TAX CHARGE TRACKING',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 16),

                      // Total Tax Summary
                      Container(
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Total 20% Tax:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                Text('₹${tax20Percent.toStringAsFixed(0)}',
                                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
                              ],
                            ),
                            Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Total Paid:', style: TextStyle(color: Colors.green[700])),
                                Text('₹${totalPaid.toStringAsFixed(0)}',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                              ],
                            ),
                            SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Pending:', style: TextStyle(color: pending > 0 ? Colors.red[700] : Colors.green[700])),
                                Text('₹${pending.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: pending > 0 ? Colors.red : Colors.green,
                                    )),
                              ],
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 16),

                      // Add Payment Button
                      if (pending > 0)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _showAddPaymentDialog(context),
                            icon: Icon(Icons.add_card),
                            label: Text('Add Payment Entry'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              padding: EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),

                      // Payment History
                      if (payments.isNotEmpty) ...[
                        SizedBox(height: 24),
                        Text(
                          'PAYMENT HISTORY',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 12),
                        ...payments.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final payment = entry.value;
                          return Card(
                            margin: EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade100,
                                child: Icon(Icons.check, color: Colors.green),
                              ),
                              title: Text('₹${payment.amount.toStringAsFixed(0)}',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Paid on ${payment.date}'),
                              trailing: IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deletePayment(context, idx),
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showAddPaymentDialog(BuildContext context) {
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Add Payment Entry'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: amountController,
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.currency_rupee),
                  ),
                  keyboardType: TextInputType.number,
                ),
                SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() => selectedDate = date);
                    }
                  },
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Payment Date',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: () async {
                  final amount = double.tryParse(amountController.text);
                  if (amount == null || amount <= 0) {
                    Get.snackbar('Error', 'Please enter valid amount');
                    return;
                  }

                  final payment = PaymentEntry(
                    amount: amount,
                    date: DateFormat('dd MMM yyyy').format(selectedDate),
                  );

                  await DataService.saveChargePayment(userName, payment);
                  await controller.loadData();
                  Get.back();
                  Get.snackbar(
                    'Success',
                    'Payment entry added successfully',
                    backgroundColor: Colors.green.shade600,
                    colorText: Colors.white,
                  );
                },
                child: Text('Add Entry'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _deletePayment(BuildContext context, int index) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Delete Payment?'),
        content: Text('Remove this payment entry?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final payments = await DataService.getChargePayments();
      if (payments.containsKey(userName)) {
        payments[userName]!.removeAt(index);

        // Save back
        final prefs = await SharedPreferences.getInstance();
        Map<String, dynamic> toSave = {};
        payments.forEach((key, value) {
          toSave[key] = value.map((p) => p.toJson()).toList();
        });
        await prefs.setString('charge_payments', jsonEncode(toSave));

        await controller.loadData();
        Get.snackbar('Deleted', 'Payment entry removed');
      }
    }
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  String _getUserTypeLabel(String userType) {
    switch (userType) {
      case 'free':
        return 'Free (100%)';
      case 'percent10':
        return '10% Charge';
      case 'percent30':
        return '30% Charge';
      case 'mixed':
        return '10% + 20% Tax';
      default:
        return 'Unknown';
    }
  }
}
