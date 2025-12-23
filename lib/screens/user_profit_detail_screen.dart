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

  // ✅ NEW: Mark IPO instant charge as paid
  Future<void> _markIPOChargePaid(BuildContext context, String ipoName, double chargeAmount) async {
    final ipo = controller.ipos.firstWhere((i) => i.name == ipoName);
    final investment = ipo.persons[userName];

    if (investment?.instantChargePaid == true) {
      Get.snackbar(
        'Already Paid',
        'Charge for $ipoName already marked as paid',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
      );
      return;
    }

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.payment, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text('Mark as Paid?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mark instant charge as PAID for:'),
            SizedBox(height: 8),
            Text(ipoName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Amount:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('₹${chargeAmount.toStringAsFixed(0)}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () => Get.back(result: true),
            child: Text('Mark as Paid'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final iposList = await DataService.getIpos();
      final ipoIndex = iposList.indexWhere((i) => i.name == ipoName);

      if (ipoIndex != -1) {
        final updatedInvestment = PersonInvestment(
          invested: investment!.invested,
          withdrawn: investment.withdrawn,
          status: investment.status,
          bankName: investment.bankName,
          instantChargePaid: true,
        );

        iposList[ipoIndex].persons[userName] = updatedInvestment;
        await DataService.saveIpos(iposList);
        await controller.loadData();

        Get.snackbar(
          'Success',
          'Charge marked as PAID for $ipoName',
          backgroundColor: Colors.green.shade600,
          colorText: Colors.white,
        );
      }
    }
  }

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

                    // ✅ NEW: IPO-wise breakdown with payment buttons
                    ...controller.ipos
                        .where((ipo) => ipo.persons.containsKey(userName))
                        .map((ipo) {
                      final investment = ipo.persons[userName]!;

                      // Calculate instant charge for this IPO
                      double ipoInstantCharge = 0;
                      if (person.userType == 'percent10' || person.userType == 'mixed') {
                        ipoInstantCharge = investment.profit * 0.1;
                      } else if (person.userType == 'percent30') {
                        ipoInstantCharge = investment.profit * 0.3;
                      }

                      // Calculate 20% tax for this IPO
                      double ipo20Tax = 0;
                      if (person.userType == 'mixed' || person.userType == 'tax20') {
                        ipo20Tax = investment.profit * 0.2;
                      }

                      return Card(
                        margin: EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      ipo.name,
                                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  Text(
                                    '₹${investment.profit.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: investment.profit >= 0 ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Invested:', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                  Text('₹${investment.invested.toStringAsFixed(0)}',
                                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                ],
                              ),
                              if (investment.withdrawn != null) ...[
                                SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Withdrawn:', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                    Text('₹${investment.withdrawn!.toStringAsFixed(0)}',
                                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  ],
                                ),
                              ],

                              // ✅ Show instant charge with payment button
                              if (ipoInstantCharge > 0) ...[
                                SizedBox(height: 8),
                                Divider(height: 1),
                                SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Text('Instant Charge:',
                                            style: TextStyle(color: Colors.orange[700], fontSize: 13, fontWeight: FontWeight.bold)),
                                        SizedBox(width: 8),
                                        Container(
                                          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: investment.instantChargePaid == true
                                                ? Colors.green.shade50
                                                : Colors.orange.shade50,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            investment.instantChargePaid == true ? '✓ PAID' : 'PENDING',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                              color: investment.instantChargePaid == true
                                                  ? Colors.green.shade700
                                                  : Colors.orange.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Text(
                                          '₹${ipoInstantCharge.toStringAsFixed(0)}',
                                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange, fontSize: 14),
                                        ),
                                        if (investment.instantChargePaid != true) ...[
                                          SizedBox(width: 8),
                                          InkWell(
                                            onTap: () => _markIPOChargePaid(context, ipo.name, ipoInstantCharge),
                                            child: Container(
                                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.orange,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(Icons.payment, color: Colors.white, size: 14),
                                                  SizedBox(width: 4),
                                                  Text(
                                                    'Mark Paid',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ],

                              // ✅ Show 20% tax
                              if (ipo20Tax > 0) ...[
                                SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('20% Tax:', style: TextStyle(color: Colors.purple[600], fontSize: 13)),
                                    Text('₹${ipo20Tax.toStringAsFixed(0)}',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),

                    // 20% Tax Section (For mixed and tax20 types)
                    if ((person.userType == 'mixed' || person.userType == 'tax20') && tax20Percent > 0) ...[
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
      case 'tax20':  // ✅ NEW: 5th user type
        return '20% Tax Only';
      default:
        return 'Unknown';
    }
  }
}
