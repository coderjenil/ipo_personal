import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/data_service.dart';

class BanksTabController extends GetxController {
  var banks = <String>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadBanks();
  }

  Future<void> loadBanks() async {
    isLoading.value = true;
    banks.value = await DataService.getBanks();
    isLoading.value = false;
  }

  Future<void> addBank(String bankName) async {
    if (bankName.isEmpty) {
      Get.snackbar(
        'Error',
        'Please enter bank name',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    // ✅ CHECK DUPLICATE
    if (banks.any((b) => b.toLowerCase() == bankName.toLowerCase())) {
      Get.snackbar(
        'Already Exists',
        '$bankName is already added',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    banks.add(bankName);
    banks.sort();
    await DataService.saveBanks(banks);
    Get.snackbar(
      'Success',
      '$bankName added!',
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
    );
  }

  Future<bool> deleteBank(int index) async {
    final bank = banks[index];

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Delete Bank?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text('Delete "$bank" from the list?'),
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
      banks.removeAt(index);
      await DataService.saveBanks(banks);
      Get.snackbar(
        'Deleted',
        '$bank removed!',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return true;
    }
    return false;
  }
}

class BanksTab extends StatelessWidget {
  final controller = Get.put(BanksTabController());
  final bankController = TextEditingController(); // ✅ ADD CONTROLLER

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bank Names'),
        actions: [
          Obx(() => Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${controller.banks.length} Banks',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                ),
              ),
            ),
          )),
        ],
      ),
      body: Column(
        children: [
          // Add Bank Form
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Column(
              children: [
                TextField(
                  controller: bankController, // ✅ USE CONTROLLER
                  decoration: InputDecoration(
                    labelText: 'Bank Name',
                    hintText: 'e.g., HDFC Bank, ICICI Bank',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.account_balance),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      controller.addBank(bankController.text.trim()); // ✅ READ REAL TEXT
                      bankController.clear(); // ✅ CLEAR AFTER ADD
                    },
                    icon: Icon(Icons.add),
                    label: Text('Add Bank'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Banks List
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(child: CircularProgressIndicator());
              }

              if (controller.banks.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No banks added yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Add your first bank above', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: controller.banks.length,
                itemBuilder: (context, index) {
                  final bank = controller.banks[index];
                  return Dismissible(
                    key: Key('${bank}_$index'),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (direction) async {
                      return await controller.deleteBank(index);
                    },
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.delete, color: Colors.white, size: 32),
                    ),
                    child: Card(
                      margin: EdgeInsets.all(12),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: Icon(Icons.account_balance, color: Colors.blue.shade800),
                        ),
                        title: Text(bank, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        trailing: PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert),
                          onSelected: (value) {
                            if (value == 'delete') {
                              controller.deleteBank(index);
                            }
                          },
                          itemBuilder: (context) => [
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
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
