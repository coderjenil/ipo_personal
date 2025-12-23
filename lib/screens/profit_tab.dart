import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/csv_export_service.dart';
import '../services/data_service.dart';
import '../models/ipo_data.dart';
import '../models/charge_models.dart';
import 'monthly_revenue_chart_screen.dart';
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

  double getUserNetProfit(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null) return 0.0;

    final grossProfit = getUserGrossProfit(userName);

    switch (person.userType) {
      case 'free':
        return grossProfit;
      case 'percent10':
        return person.instantChargePaid ? grossProfit * 0.9 : grossProfit;
      case 'percent30':
        return person.instantChargePaid ? grossProfit * 0.7 : grossProfit;
      case 'mixed':
        return person.instantChargePaid ? grossProfit * 0.7 : grossProfit * 0.8;
      case 'tax20':
        return grossProfit * 0.8;
      default:
        return grossProfit;
    }
  }

  double getInstantCharge(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null) return 0.0;

    final grossProfit = getUserGrossProfit(userName);

    switch (person.userType) {
      case 'percent10':
      case 'mixed':
        return grossProfit * 0.1;
      case 'percent30':
        return grossProfit * 0.3;
      default:
        return 0.0;
    }
  }

  double get20PercentTax(String userName) {
    final person = persons.firstWhereOrNull((p) => p.name == userName);
    if (person == null) return 0.0;

    if (person.userType != 'mixed' && person.userType != 'tax20') return 0.0;

    final grossProfit = getUserGrossProfit(userName);
    return grossProfit * 0.2;
  }

  Map<String, double> getTotalChargesByType() {
    double total10Percent = 0;
    double total30Percent = 0;
    double totalMixed10Percent = 0;
    double totalMixed20Percent = 0;
    double totalTax20 = 0;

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
        case 'tax20':
          totalTax20 += grossProfit * 0.2;
          break;
      }
    }

    return {
      'percent10': total10Percent,
      'percent30': total30Percent,
      'mixed10': totalMixed10Percent,
      'mixed20': totalMixed20Percent,
      'mixedTotal': totalMixed10Percent + totalMixed20Percent,
      'tax20': totalTax20,
    };
  }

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
          IconButton(
            icon: Icon(Icons.bar_chart),  // or Icons.show_chart or Icons.analytics
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => MonthlyRevenueChartScreen(),
                ),
              );
            },
            tooltip: 'Monthly Revenue Chart',
          ),

          // ✅ ADD EXPORT BUTTON
          IconButton(
            icon: Icon(Icons.share),
            onPressed: () async {
              try {
                // Show loading
                Get.dialog(
                  Center(
                    child: Container(
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Generating CSV Report...'),
                        ],
                      ),
                    ),
                  ),
                  barrierDismissible: false,
                );

                // Export and share
                await CSVExportService.exportAndShareOnWhatsApp();

                Get.back();

                Get.snackbar(
                  'Success',
                  'CSV exported! Select WhatsApp and send to 8320782320',
                  backgroundColor: Colors.green.shade600,
                  colorText: Colors.white,
                  duration: Duration(seconds: 4),
                );
              } catch (e) {
                Get.back(); // Close loading dialog
                Get.snackbar(
                  'Error',
                  'Failed to export: $e',
                  backgroundColor: Colors.red.shade600,
                  colorText: Colors.white,
                );
              }
            },
            tooltip: 'Export & Share CSV',
          ),
          Obx(() => IconButton(
            icon: controller.isLoading.value
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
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
        final totalTax20 = charges['tax20']!;
        final totalAllCharges = total10Charge + total30Charge + totalMixedCharge + totalTax20;
        final finalNetProfit = totalGrossProfit - totalAllCharges;

        return RefreshIndicator(
          onRefresh: controller.loadData,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Gross',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '₹${totalGrossProfit.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                'Charges',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '-₹${totalAllCharges.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Net Profit',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '₹${finalNetProfit.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildInfoChip('${userStats.length} Users', Icons.people),
                        SizedBox(width: 8),
                        _buildInfoChip('$totalApply IPOs', Icons.trending_up),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: userStats.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.show_chart, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No profit data',
                          style: TextStyle(fontSize: 18, color: Colors.grey)),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding: EdgeInsets.all(12),
                  itemCount: userStats.length,
                  itemBuilder: (context, index) {
                    final userName = userStats.keys.elementAt(index);
                    final stats = userStats[userName]!;
                    final grossProfit = stats['grossProfit'] as double;
                    final netProfit = stats['netProfit'] as double;
                    final ipoCount = stats['ipoCount'] as int;

                    final person = controller.persons.firstWhereOrNull((p) => p.name == userName);

                    return Card(
                      margin: EdgeInsets.only(bottom: 8),
                      elevation: 2,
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
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: netProfit >= 0
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                                child: Text(
                                  userName[0].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: netProfit >= 0
                                        ? Colors.green.shade800
                                        : Colors.red.shade800,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      userName.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Text(
                                          'Gross: ₹${grossProfit.toStringAsFixed(0)}',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        SizedBox(width: 8),
                                        Text(
                                          '$ipoCount IPOs',
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '₹${netProfit.toStringAsFixed(0)}',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: netProfit >= 0 ? Colors.green.shade700 : Colors.red.shade700,
                                    ),
                                  ),
                                  if (person != null &&
                                      (person.userType == 'percent10' ||
                                          person.userType == 'percent30' ||
                                          person.userType == 'mixed'))
                                    Container(
                                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: person.instantChargePaid
                                            ? Colors.green.shade50
                                            : Colors.orange.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        person.instantChargePaid ? '✓ Paid' : 'Pending',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: person.instantChargePaid
                                              ? Colors.green.shade700
                                              : Colors.orange.shade700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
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

  Widget _buildInfoChip(String label, IconData icon) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
