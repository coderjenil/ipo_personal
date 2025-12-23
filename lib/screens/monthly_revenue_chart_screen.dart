import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../models/ipo_data.dart';
import '../services/data_service.dart';

class MonthlyRevenueChartScreen extends StatefulWidget {
  @override
  _MonthlyRevenueChartScreenState createState() => _MonthlyRevenueChartScreenState();
}

class _MonthlyRevenueChartScreenState extends State<MonthlyRevenueChartScreen> {
  Map<String, MonthlyData> monthlyData = {};
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() => isLoading = true);

    final ipos = await DataService.getIpos();
    final persons = await DataService.getPersons();

    Map<String, MonthlyData> tempData = {};

    // Process each IPO
    for (var ipo in ipos) {
      for (var entry in ipo.persons.entries) {
        final userName = entry.key;
        final investment = entry.value;

        // Skip if not withdrawn
        if (investment.withdrawn == null) {
          continue;
        }

        // Parse withdrawal date
        try {
          final date = DateFormat('dd MMM yyyy').parse(ipo.listingDate!);
          final monthKey = DateFormat('MMM-yy').format(date);

          // Initialize month if not exists
          if (!tempData.containsKey(monthKey)) {
            tempData[monthKey] = MonthlyData(
              month: monthKey,
              date: date,
              revenue: 0,
              tax10: 0,
              tax20: 0,
              tax30: 0,
            );
          }

          // Add revenue
          tempData[monthKey]!.revenue += investment.profit;

          // Calculate tax based on user type
          final person = persons.firstWhereOrNull((p) => p.name == userName);
          if (person != null) {
            switch (person.userType) {
              case 'percent10':
                tempData[monthKey]!.tax10 += investment.profit * 0.1;
                break;
              case 'percent30':
                tempData[monthKey]!.tax30 += investment.profit * 0.3;
                break;
              case 'mixed':
                tempData[monthKey]!.tax10 += investment.profit * 0.1;
                tempData[monthKey]!.tax20 += investment.profit * 0.2;
                break;
              case 'tax20':
                tempData[monthKey]!.tax20 += investment.profit * 0.2;
                break;
            }
          }
        } catch (e) {
          print('Error parsing date: ${ipo.listingDate}');
        }
      }
    }

    // Sort by date
    final sortedEntries = tempData.entries.toList()
      ..sort((a, b) => a.value.date.compareTo(b.value.date));

    setState(() {
      monthlyData = Map.fromEntries(sortedEntries);
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Monthly Revenue & Tax Analysis'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: loadData,
          ),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : monthlyData.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No data available',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Add withdrawal dates to see charts',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      )
          : SingleChildScrollView(
        child: Column(
          children: [
            // Summary Cards
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      'Total Revenue',
                      monthlyData.values.fold(0.0, (sum, data) => sum + data.revenue),
                      Colors.blue,
                      Icons.trending_up,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard(
                      'Total Tax',
                      monthlyData.values.fold(
                        0.0,
                            (sum, data) => sum + data.tax10 + data.tax20 + data.tax30,
                      ),
                      Colors.orange,
                      Icons.account_balance,
                    ),
                  ),
                ],
              ),
            ),

            // Chart
            Container(
              height: 350,
              padding: EdgeInsets.all(16),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: _getMaxValue() * 1.2,
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      // tooltipBgColor: Colors.blueGrey.withOpacity(0.8),
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final monthKey = monthlyData.keys.elementAt(group.x.toInt());
                        final data = monthlyData[monthKey]!;

                        String label = '';
                        double value = 0;

                        switch (rodIndex) {
                          case 0:
                            label = 'Revenue';
                            value = data.revenue;
                            break;
                          case 1:
                            label = '10% Tax';
                            value = data.tax10;
                            break;
                          case 2:
                            label = '20% Tax';
                            value = data.tax20;
                            break;
                          case 3:
                            label = '30% Tax';
                            value = data.tax30;
                            break;
                        }

                        return BarTooltipItem(
                          '$label\n₹${value.toStringAsFixed(0)}',
                          TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 && value.toInt() < monthlyData.length) {
                            return Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                monthlyData.keys.elementAt(value.toInt()),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          }
                          return Text('');
                        },
                        reservedSize: 30,
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 50,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '₹${(value / 1000).toStringAsFixed(0)}K',
                            style: TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: _getMaxValue() / 5,
                  ),
                  borderData: FlBorderData(
                    show: true,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey),
                      left: BorderSide(color: Colors.grey),
                    ),
                  ),
                  barGroups: _buildBarGroups(),
                ),
              ),
            ),

            // Legend
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildLegendItem('Revenue', Colors.blue),
                  _buildLegendItem('10% Tax', Colors.green),
                  _buildLegendItem('20% Tax', Colors.orange),
                  _buildLegendItem('30% Tax', Colors.red),
                ],
              ),
            ),

            // Data Table
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Monthly Breakdown',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: MaterialStateProperty.all(Colors.grey.shade200),
                      columns: [
                        DataColumn(label: Text('Month', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Revenue', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('10% Tax', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('20% Tax', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('30% Tax', style: TextStyle(fontWeight: FontWeight.bold))),
                        DataColumn(label: Text('Total Tax', style: TextStyle(fontWeight: FontWeight.bold))),
                      ],
                      rows: monthlyData.entries.map((entry) {
                        final data = entry.value;
                        final totalTax = data.tax10 + data.tax20 + data.tax30;

                        return DataRow(cells: [
                          DataCell(Text(entry.key)),
                          DataCell(Text('₹${data.revenue.toStringAsFixed(0)}',
                              style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold))),
                          DataCell(Text('₹${data.tax10.toStringAsFixed(0)}')),
                          DataCell(Text('₹${data.tax20.toStringAsFixed(0)}')),
                          DataCell(Text('₹${data.tax30.toStringAsFixed(0)}')),
                          DataCell(Text('₹${totalTax.toStringAsFixed(0)}',
                              style: TextStyle(fontWeight: FontWeight.bold))),
                        ]);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<BarChartGroupData> _buildBarGroups() {
    return monthlyData.entries.map((entry) {
      final index = monthlyData.keys.toList().indexOf(entry.key);
      final data = entry.value;

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: data.revenue,
            color: Colors.blue,
            width: 12,
            borderRadius: BorderRadius.circular(4),
          ),
          if (data.tax10 > 0)
            BarChartRodData(
              toY: data.tax10,
              color: Colors.green,
              width: 12,
              borderRadius: BorderRadius.circular(4),
            ),
          if (data.tax20 > 0)
            BarChartRodData(
              toY: data.tax20,
              color: Colors.orange,
              width: 12,
              borderRadius: BorderRadius.circular(4),
            ),
          if (data.tax30 > 0)
            BarChartRodData(
              toY: data.tax30,
              color: Colors.red,
              width: 12,
              borderRadius: BorderRadius.circular(4),
            ),
        ],
      );
    }).toList();
  }

  double _getMaxValue() {
    double max = 0;
    for (var data in monthlyData.values) {
      if (data.revenue > max) max = data.revenue;
      if (data.tax10 > max) max = data.tax10;
      if (data.tax20 > max) max = data.tax20;
      if (data.tax30 > max) max = data.tax30;
    }
    return max;
  }

  Widget _buildSummaryCard(String title, double value, Color color, IconData icon) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 4),
          Text(
            '₹${value.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }
}

class MonthlyData {
  final String month;
  final DateTime date;
  double revenue;
  double tax10;
  double tax20;
  double tax30;

  MonthlyData({
    required this.month,
    required this.date,
    required this.revenue,
    required this.tax10,
    required this.tax20,
    required this.tax30,
  });
}
