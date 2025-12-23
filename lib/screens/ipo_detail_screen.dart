import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/data_service.dart';
import '../models/ipo_data.dart';
import 'add_investment_screen.dart';
import 'allotment_selection_screen.dart';

class IpoDetailController extends GetxController {
  var ipo = Rxn<IPO>();
  var persons = <Person>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    isLoading.value = true;
    persons.value = await DataService.getPersons();

    final ipos = await DataService.getIpos();
    final ipoIndex = ipos.indexWhere((i) => i.id == ipo.value?.id);
    if (ipoIndex != -1) {
      ipo.value = ipos[ipoIndex];
    }
    isLoading.value = false;
  }

  Future<void> deleteInvestment(String personName) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Delete Investment'),
        content: Text('Delete ${personName.toUpperCase()} investment?'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final ipos = await DataService.getIpos();
      final ipoIndex = ipos.indexWhere((i) => i.id == ipo.value!.id);
      if (ipoIndex != -1) {
        ipos[ipoIndex].persons.remove(personName);
        await DataService.saveIpos(ipos);
        await loadData();
        Get.snackbar('Deleted', '${personName.toUpperCase()} removed!');
      }
    }
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'allotted':
        return Colors.green;
      case 'not_allotted':
        return Colors.red;
      case 'pending':
      default:
        return Colors.orange;
    }
  }

  String getStatusText(String status) {
    switch (status) {
      case 'allotted':
        return 'ALLOTTED';
      case 'not_allotted':
        return 'NOT ALLOTTED';
      case 'pending':
      default:
        return 'PENDING';
    }
  }
}

class IpoDetailScreen extends StatelessWidget {
  final IPO ipo;

  IpoDetailScreen({required this.ipo});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(IpoDetailController());
    controller.ipo.value = ipo;

    return Scaffold(
      appBar: AppBar(
        title: Obx(() => Text(controller.ipo.value?.name ?? 'Loading...')),
        actions: [
          // ✅ ALLOTMENT BUTTON
          IconButton(
            icon: Icon(Icons.how_to_vote),
            tooltip: 'Allotment Selection',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AllotmentSelectionScreen(
                    ipo: controller.ipo.value!,
                  ),
                ),
              ).then((result) {
                if (result == true) controller.loadData();
              });
            },
          ),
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
          SizedBox(width: 8),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator());
        }

        final currentIpo = controller.ipo.value;
        if (currentIpo == null) {
          return Center(child: Text('IPO not found'));
        }

        return Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              color: Colors.green.shade50,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Invested: ₹${currentIpo.investedAmount.toStringAsFixed(0)}/person',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade200,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${currentIpo.persons.length} users',
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: currentIpo.persons.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_add, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('No investments added',
                        style: TextStyle(fontSize: 18, color: Colors.grey)),
                    SizedBox(height: 8),
                    Text('Tap + to add first user',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              )
                  : ListView.builder(
                itemCount: currentIpo.persons.length,
                itemBuilder: (context, index) {
                  final entry = currentIpo.persons.entries.elementAt(index);
                  final investment = entry.value;
                  final personName = entry.key;
                  final statusColor = controller.getStatusColor(investment.status);
                  final statusText = controller.getStatusText(investment.status);

                  return Card(
                    margin: EdgeInsets.all(12),
                    elevation: 2,
                    child: ListTile(
                      contentPadding: EdgeInsets.all(16),
                      leading: CircleAvatar(
                        backgroundColor: statusColor.withOpacity(0.2),
                        child: Text(
                          personName[0].toUpperCase(),
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        personName.toUpperCase(),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(Icons.account_balance, size: 14, color: Colors.grey),
                              SizedBox(width: 4),
                              Text('Bank: ${investment.bankName ?? "N/A"}'),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text('Invested: ₹${investment.invested.toStringAsFixed(0)}'),
                          if (investment.withdrawn != null) ...[
                            Text('Withdrawn: ₹${investment.withdrawn!.toStringAsFixed(0)}'),
                            Container(
                              margin: EdgeInsets.only(top: 4),
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: investment.profit >= 0
                                    ? Colors.green.shade100
                                    : Colors.red.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Profit: ₹${investment.profit.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: investment.profit >= 0
                                      ? Colors.green.shade800
                                      : Colors.red.shade800,
                                ),
                              ),
                            ),
                          ],
                          SizedBox(height: 4),
                          // ✅ STATUS BADGE
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              statusText,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => AddInvestmentScreen(
                                  ipoId: currentIpo.id,
                                  personName: personName,
                                  investment: investment,
                                  fixedInvestedAmount: currentIpo.investedAmount,
                                ),
                              ),
                            ).then((_) => controller.loadData());
                          } else if (value == 'delete') {
                            controller.deleteInvestment(personName);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            value: 'edit',
                            child: Row(
                              children: [
                                Icon(Icons.edit, size: 20),
                                SizedBox(width: 12),
                                Text('Edit'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete, size: 20, color: Colors.red),
                                SizedBox(width: 12),
                                Text('Delete', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      }),
      floatingActionButton: Obx(() => FloatingActionButton(
        onPressed: controller.isLoading.value
            ? null
            : () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => AddInvestmentScreen(
              ipoId: controller.ipo.value!.id,
              fixedInvestedAmount: controller.ipo.value!.investedAmount,
              existingPersons: controller.ipo.value!.persons.keys.toList(),
            ),
          ),
        ).then((_) => controller.loadData()),
        backgroundColor: Colors.green,
        child: Icon(Icons.add),
      )),
    );
  }
}
