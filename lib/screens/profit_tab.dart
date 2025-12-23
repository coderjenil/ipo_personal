import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../services/data_service.dart';
import '../models/ipo_data.dart';
import '../models/charge_models.dart';
import 'user_profit_detail_screen.dart';

class ProfitTabController extends GetxController {
  var ipos = <IPO>[].obs;
  var persons = <Person>[].obs;
  var chargePayments = <String, List<PaymentEntry>>{}.obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    ipos.value = await DataService.getIpos();
    persons.value = await DataService.getPersons();
    chargePayments.value = await DataService.getChargePayments();
    isLoading.value = false;
  }

  double getTotalProfit() {
    double total = 0;
    for (var ipo in ipos) {
      for (var investment in ipo.persons.values) {
        if (investment.withdrawn != null) {
          total += investment.profit;
        }
      }
    }
    return total;
  }

  int getTotalApplyCount() {
    int count = 0;
    for (var ipo in ipos) {
      count += ipo.persons.length;
    }
    return count;
  }

  // Calculate gross profit (before charges)
  double getUserGrossProfit(String userName) {
    double total = 0;
    for (var ipo in ipos) {
      if (ipo.persons.containsKey(userName)) {
        final investment = ipo.persons[userName]!;
        if (investment.withdrawn != null) {
          total += investment.profit;
        }
      }
    }
    return total;
  }

  // Calculate net profit after charges
  double getUserNetProfit(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null) return 0.0;

    final grossProfit = getUserGrossProfit(userName);

    switch (person.userType) {
      case 'free':
        return grossProfit; // 100%

      case 'percent10':
        if (person.instantChargePaid) {
          return grossProfit * 0.9; // 90% after 10% charge
        }
        return grossProfit; // Before charge paid

      case 'percent30':
        if (person.instantChargePaid) {
          return grossProfit * 0.7; // 70% after 30% charge
        }
        return grossProfit; // Before charge paid

      case 'mixed':
      // 10% instant + 20% tax
        if (person.instantChargePaid) {
          return grossProfit * 0.7; // 70% (90% - 20%)
        }
        return grossProfit * 0.8; // 80% (before 20% tax only)

      default:
        return grossProfit;
    }
  }

  // Get instant charge amount (10% or 30%)
  double getInstantCharge(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null) return 0.0;

    final grossProfit = getUserGrossProfit(userName);

    switch (person.userType) {
      case 'percent10':
      case 'mixed':
        return grossProfit * 0.1; // 10%
      case 'percent30':
        return grossProfit * 0.3; // 30%
      default:
        return 0.0;
    }
  }

  // Get 20% tax charge (only for mixed type)
  double get20PercentTax(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null || person.userType != 'mixed') return 0.0;

    final grossProfit = getUserGrossProfit(userName);
    return grossProfit * 0.2;
  }

  // ✅ NEW: Get total charges by type
  Map<String, double> getTotalChargesByType() {
    double total10Percent = 0;
    double total30Percent = 0;
    double totalMixed10Percent = 0;
    double totalMixed20Percent = 0;

    for (var person in persons) {
      final grossProfit = getUserGrossProfit(person.name);

      switch (person.userType) {
        case 'percent10':
          total10Percent += grossProfit * 0.1;
          break;
        case 'percent30':
          total30Percent += grossProfit * 0.3;
          break;
        case 'mixed':
          totalMixed10Percent += grossProfit * 0.1;
          totalMixed20Percent += grossProfit * 0.2;
          break;
      }
    }

    return {
      'percent10': total10Percent,
      'percent30': total30Percent,
      'mixed10': totalMixed10Percent,
      'mixed20': totalMixed20Percent,
      'mixedTotal': totalMixed10Percent + totalMixed20Percent,
    };
  }

  // Get IPO-wise 20% breakdown
  List<Map<String, dynamic>> get20PercentBreakdown(String userName) {
    List<Map<String, dynamic>> breakdown = [];

    for (var ipo in ipos) {
      if (ipo.persons.containsKey(userName)) {
        final investment = ipo.persons[userName]!;
        if (investment.withdrawn != null && investment.profit > 0) {
          breakdown.add({
            'ipoName': ipo.name,
            'profit': investment.profit,
            'tax': investment.profit * 0.2,
          });
        }
      }
    }

    return breakdown;
  }

  Future<void> markInstantChargePaid(String userName) async {
    final person = persons.firstWhere((p) => p.name == userName);

    if (person.instantChargePaid) {
      Get.snackbar(
        'Already Paid',
        'Instant charge already marked as paid',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
      );
      return;
    }

    final chargeAmount = getInstantCharge(userName);

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.payment, color: Colors.green, size: 28),
            SizedBox(width: 12),
            Text('Mark Charge as Paid?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mark instant charge as PAID for ${person.name}?'),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Charge Amount:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('₹${chargeAmount.toStringAsFixed(0)}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action cannot be undone',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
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
      final personsList = await DataService.getPersons();
      final index = personsList.indexWhere((p) => p.name == userName);

      if (index != -1) {
        personsList[index] = Person(
          name: person.name,
          pan: person.pan,
          tpin: person.tpin,
          userType: person.userType,
          instantChargePaid: true,
        );

        await DataService.savePersons(personsList);
        await loadData();

        Get.snackbar(
          'Success',
          'Instant charge marked as PAID for ${person.name}',
          backgroundColor: Colors.green.shade600,
          colorText: Colors.white,
        );
      }
    }
  }

  Map<String, Map<String, dynamic>> getUserStats() {
    Map<String, Map<String, dynamic>> userStats = {};

    for (var ipo in ipos) {
      for (var entry in ipo.persons.entries) {
        final userName = entry.key;
        final investment = entry.value;

        if (!userStats.containsKey(userName)) {
          userStats[userName] = {
            'totalInvested': 0.0,
            'totalWithdrawn': 0.0,
            'grossProfit': 0.0,
            'netProfit': 0.0,
            'ipoCount': 0,
            'allottedCount': 0,
          };
        }

        userStats[userName]!['totalInvested'] += investment.invested;
        if (investment.withdrawn != null) {
          userStats[userName]!['totalWithdrawn'] += investment.withdrawn!;
          userStats[userName]!['grossProfit'] += investment.profit;
        }
        userStats[userName]!['ipoCount']++;
        if (investment.status == 'allotted') {
          userStats[userName]!['allottedCount']++;
        }
      }
    }

    // Calculate net profit for each user
    userStats.forEach((userName, stats) {
      stats['netProfit'] = getUserNetProfit(userName);
    });

    return userStats;
  }
}

class ProfitTab extends StatelessWidget {
  final controller = Get.put(ProfitTabController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Profits'),
        actions: [
          Obx(() => IconButton(
            icon: controller.isLoading.value
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : Icon(Icons.refresh),
            onPressed: controller.isLoading.value ? null : controller.loadData,
          )),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator());
        }

        final totalGrossProfit = controller.getTotalProfit();
        final totalApply = controller.getTotalApplyCount();
        final userStats = controller.getUserStats();
        final charges = controller.getTotalChargesByType();

        final total10Charge = charges['percent10']!;
        final total30Charge = charges['percent30']!;
        final totalMixedCharge = charges['mixedTotal']!;
        final totalAllCharges = total10Charge + total30Charge + totalMixedCharge;
        final finalNetProfit = totalGrossProfit - totalAllCharges;

        return RefreshIndicator(
          onRefresh: controller.loadData,
          child: Column(
            children: [
              // ✅ NEW: Detailed Profit Breakdown Header
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: finalNetProfit >= 0
                        ? [Colors.green.shade400, Colors.green.shade700]
                        : [Colors.red.shade400, Colors.red.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'PROFIT BREAKDOWN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    SizedBox(height: 16),

                    // Gross Profit
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Gross Profit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '₹${totalGrossProfit.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 12),

                    // Charges Breakdown
                    if (total10Charge > 0)
                      _buildChargeRow('All Users 10% Instant Charge', -total10Charge),
                    if (total30Charge > 0)
                      _buildChargeRow('All Users 30% Instant Charge', -total30Charge),
                    if (totalMixedCharge > 0)
                      _buildChargeRow('All Users Mixed (10% + 20%)', -totalMixedCharge),

                    if (totalAllCharges > 0) ...[
                      SizedBox(height: 8),
                      Container(
                        height: 2,
                        color: Colors.white.withOpacity(0.5),
                        margin: EdgeInsets.symmetric(horizontal: 40),
                      ),
                      SizedBox(height: 8),
                    ],

                    // Final Net Profit
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Column(
                        children: [
                          Text(
                            'FINAL NET PROFIT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            '₹${finalNetProfit.toStringAsFixed(0)}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildInfoChip('${userStats.length} Users', Icons.people),
                        SizedBox(width: 12),
                        _buildInfoChip('$totalApply IPOs', Icons.trending_up),
                      ],
                    ),
                  ],
                ),
              ),

              // User List
              Expanded(
                child: userStats.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.show_chart, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No profit data yet',
                          style: TextStyle(fontSize: 18, color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Add investments to see profits',
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding: EdgeInsets.all(16),
                  itemCount: userStats.length,
                  itemBuilder: (context, index) {
                    final userName = userStats.keys.elementAt(index);
                    final stats = userStats[userName]!;
                    final grossProfit = stats['grossProfit'] as double;
                    final netProfit = stats['netProfit'] as double;
                    final ipoCount = stats['ipoCount'] as int;
                    final allottedCount = stats['allottedCount'] as int;

                    final person = controller.persons.firstWhereOrNull((p) => p.name == userName);

                    return Card(
                      margin: EdgeInsets.only(bottom: 12),
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => UserProfitDetailScreen(
                                userName: userName,
                                controller: controller,
                              ),
                            ),
                          ).then((_) => controller.loadData());
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  // Avatar
                                  CircleAvatar(
                                    radius: 30,
                                    backgroundColor: netProfit >= 0
                                        ? Colors.green.shade100
                                        : Colors.red.shade100,
                                    child: Text(
                                      userName[0].toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: netProfit >= 0
                                            ? Colors.green.shade800
                                            : Colors.red.shade800,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 16),

                                  // User Info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          userName.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(Icons.account_balance_wallet,
                                                size: 14, color: Colors.grey),
                                            SizedBox(width: 4),
                                            Text(
                                              '$ipoCount IPOs',
                                              style: TextStyle(
                                                color: Colors.grey[700],
                                                fontSize: 13,
                                              ),
                                            ),
                                            SizedBox(width: 12),
                                            Icon(Icons.check_circle,
                                                size: 14, color: Colors.green),
                                            SizedBox(width: 4),
                                            Text(
                                              '$allottedCount Allotted',
                                              style: TextStyle(
                                                color: Colors.grey[700],
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Arrow Icon
                                  Icon(Icons.arrow_forward_ios, color: Colors.grey),
                                ],
                              ),

                              SizedBox(height: 12),
                              Divider(),
                              SizedBox(height: 8),

                              // Profit Details
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Gross Profit', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                      Text('₹${grossProfit.toStringAsFixed(0)}',
                                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text('Net Profit', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                      Text('₹${netProfit.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: netProfit >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                                          )),
                                    ],
                                  ),
                                ],
                              ),

                              // Charge Button (for types 2, 3, 4)
                              if (person != null && person.userType != 'free') ...[
                                SizedBox(height: 12),
                                if (!person.instantChargePaid)
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      onPressed: () => controller.markInstantChargePaid(userName),
                                      icon: Icon(Icons.payment, size: 18),
                                      label: Text('Mark Instant Charge Paid'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.orange,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.symmetric(vertical: 12),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    width: double.infinity,
                                    padding: EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: Colors.green.shade200),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.check_circle, color: Colors.green, size: 18),
                                        SizedBox(width: 8),
                                        Text(
                                          'Instant Charge Paid',
                                          style: TextStyle(
                                            color: Colors.green.shade800,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildChargeRow(String label, double amount) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.95),
              fontSize: 14,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(0)}',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, IconData icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
