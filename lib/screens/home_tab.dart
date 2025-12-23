import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ipo_personal/screens/banks_tab.dart';
import 'package:ipo_personal/screens/profit_tab.dart';
import 'package:ipo_personal/screens/users_tab.dart';

import '../models/ipo_data.dart';
import '../services/backup_restore_service.dart';
import '../services/data_service.dart';
import 'ipo_detail_screen.dart';

class HomeTabController extends GetxController {
  var ipos = <IPO>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadIpos();
  }

  Future<void> loadIpos() async {
    try {
      ipos.value = await DataService.getIpos();
    } catch (e) {
      print('Error loading IPOs: $e');
    }
  }

  // ✅ FIX: Return Future<bool> instead of Future<void>
  Future<bool> deleteIpo(String ipoId) async {
    final ipo = ipos.firstWhere((i) => i.id == ipoId);

    // ✅ WARNING CONFIRMATION DIALOG
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Delete IPO?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This will delete "${ipo.name}" and all investments permanently.'),
            SizedBox(height: 12),
            Text(
              '${ipo.persons.length} investments will be lost',
              style: TextStyle(color: Colors.red.shade700, fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: Colors.red.shade600, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('This action cannot be undone!', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
          ),
          SizedBox(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => Get.back(result: true),
              child: Text('Delete Permanently'),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final updatedIpos = ipos.where((i) => i.id != ipoId).toList();
        await DataService.saveIpos(updatedIpos);
        await loadIpos(); // Refresh list
        Get.snackbar(
          'Deleted',
          '"${ipo.name}" and all investments deleted!',
          backgroundColor: Colors.red.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        return true; // ✅ Return true to confirm deletion
      } catch (e) {
        Get.snackbar('Error', 'Failed to delete IPO: $e');
        return false; // ✅ Return false on error
      }
    }

    return false; // ✅ Return false if user cancelled
  }
}

class HomeTab extends StatefulWidget {
  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  HomeTabController get controller => Get.put(HomeTabController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My IPOs'),
        actions: [
          // Settings Icon
          PopupMenuButton<String>(
            icon: Icon(Icons.settings),
            onSelected: (value) async {
              if (value == 'export') {
                await _handleExport();
              } else if (value == 'import') {
                await _handleImport();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'export',
                child: Row(
                  children: [
                    Icon(Icons.upload_file, color: Colors.green),
                    SizedBox(width: 12),
                    Text('Export Backup'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import',
                child: Row(
                  children: [
                    Icon(Icons.download, color: Colors.blue),
                    SizedBox(width: 12),
                    Text('Import Backup'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Obx(
        () => RefreshIndicator(
          onRefresh: controller.loadIpos,
          child: controller.ipos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.trending_up, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No IPOs added yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Tap + button to add your first IPO', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: controller.ipos.length,
                  itemBuilder: (context, index) {
                    final ipo = controller.ipos[index];
                    return Dismissible(
                      key: Key(ipo.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (direction) async {
                        return await controller.deleteIpo(ipo.id); // ✅ Now returns Future<bool>
                      },
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                        child: Icon(Icons.delete, color: Colors.white, size: 32),
                      ),
                      child: Card(
                        margin: EdgeInsets.all(12),
                        elevation: 2,
                        child: ListTile(
                          contentPadding: EdgeInsets.all(16),
                          leading: CircleAvatar(
                            backgroundColor: Colors.green.shade100,
                            child: Text(
                              ipo.name[0].toUpperCase(),
                              style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                          ),
                          title: Text(ipo.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Total Invested: ₹${ipo.investedAmount.toStringAsFixed(0)}',
                                style: TextStyle(color: Colors.green.shade700),
                              ),
                              SizedBox(height: 4),
                              Text('Listing date: ${ipo.listingDate}', style: TextStyle(color: Colors.black)),
                              SizedBox(height: 4),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(12)),
                                child: Text(
                                  '${ipo.persons.length} investments',
                                  style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.w600, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            icon: Icon(Icons.more_vert),
                            onSelected: (value) {
                              if (value == 'view') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => IpoDetailScreen(ipo: ipo)),
                                ).then((_) => controller.loadIpos());
                              } else if (value == 'delete') {
                                controller.deleteIpo(ipo.id);
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'view',
                                child: Row(
                                  children: [Icon(Icons.visibility, size: 20), SizedBox(width: 12), Text('View Details')],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(Icons.delete, size: 20, color: Colors.red),
                                    SizedBox(width: 12),
                                    Text('Delete IPO', style: TextStyle(color: Colors.red)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Future<void> _showClearAllDialog() async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Clear All Data?'),
        content: Text('This will delete ALL IPOs and investments permanently.'),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DataService.clearAllData();
      controller.loadIpos();
      Get.snackbar('Cleared', 'All data deleted permanently!');
    }
  }

  // ✅ EXPORT HANDLER
  Future<void> _handleExport() async {
    try {
      // Show loading
      Get.dialog(
        Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Creating Backup...')],
            ),
          ),
        ),
        barrierDismissible: false,
      );

      // Export and share
      await BackupRestoreService.shareBackup();

      Get.back(); // Close loading dialog
    } catch (e) {
      Get.back(); // Close loading dialog
      Get.snackbar('Export Failed', 'Error: $e', backgroundColor: Colors.red.shade600, colorText: Colors.white);
    }
  }

  // ✅ IMPORT HANDLER
  Future<void> _handleImport() async {
    try {
      // Show loading
      Get.dialog(
        Center(
          child: Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [CircularProgressIndicator(), SizedBox(height: 16), Text('Importing Data...')],
            ),
          ),
        ),
        barrierDismissible: false,
      );

      // Import
      final success = await BackupRestoreService.importBackup();

      Get.back(); // Close loading dialog

      if (success) {
        try {
          Get.find<HomeTabController>().loadIpos();
          Get.find<ProfitTabController>().loadData();
          Get.find<UsersTabController>().loadPersons();
          Get.find<BanksTabController>().loadBanks();
        } catch (e) {
          // Controllers might not be initialized
        }
      }
    } catch (e) {
      Get.back(); // Close loading dialog
      Get.snackbar('Import Failed', 'Error: $e', backgroundColor: Colors.red.shade600, colorText: Colors.white);
    }
  }
}
