import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/ipo_data.dart';
import '../models/charge_models.dart';
import 'data_service.dart';

class BackupRestoreService {
  // ✅ EXPORT ALL DATA TO JSON
  static Future<String> exportBackup() async {
    try {
      // Get all data
      final ipos = await DataService.getIpos();
      final persons = await DataService.getPersons();
      final banks = await DataService.getBanks();
      final chargePayments = await DataService.getChargePayments();

      // Create backup object
      Map<String, dynamic> backupData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'ipos': ipos.map((ipo) => ipo.toJson()).toList(),
        'persons': persons.map((person) => person.toJson()).toList(),
        'banks': banks,
        'chargePayments': _serializeChargePayments(chargePayments),
      };

      // Convert to JSON string
      final jsonString = JsonEncoder.withIndent('  ').convert(backupData);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = 'IPO_Backup_$timestamp.json';
      final filePath = '${directory.path}/$fileName';
      final file = File(filePath);
      await file.writeAsString(jsonString);

      return filePath;
    } catch (e) {
      throw Exception('Failed to create backup: $e');
    }
  }

  // ✅ SHARE BACKUP FILE
  static Future<void> shareBackup() async {
    try {
      final filePath = await exportBackup();
      final xFile = XFile(filePath);

      await Share.shareXFiles(
        [xFile],
        text: 'IPO App Backup - ${DateFormat('dd MMM yyyy').format(DateTime.now())}',
        subject: 'IPO Data Backup',
      );

      Get.snackbar(
        'Success',
        'Backup file created and ready to share!',
        backgroundColor: Get.theme.colorScheme.primary.withOpacity(0.1),
        duration: Duration(seconds: 3),
      );
    } catch (e) {
      throw Exception('Failed to share backup: $e');
    }
  }

  // ✅ IMPORT BACKUP FROM JSON FILE
  static Future<bool> importBackup() async {
    try {
      // Pick JSON file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) {
        Get.snackbar('Cancelled', 'No file selected');
        return false;
      }

      // Read file
      final file = File(result.files.single.path!);
      final jsonString = await file.readAsString();
      final Map<String, dynamic> backupData = json.decode(jsonString);

      // Validate backup file
      if (!backupData.containsKey('version') ||
          !backupData.containsKey('ipos') ||
          !backupData.containsKey('persons')) {
        throw Exception('Invalid backup file format');
      }

      // Show confirmation dialog
      final confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange),
              SizedBox(width: 12),
              Text('Confirm Import'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This will REPLACE all current data with backup data.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 12),
              Text('Backup Info:'),
              SizedBox(height: 8),
              Text('• Exported: ${_formatDate(backupData['exportDate'])}'),
              Text('• IPOs: ${(backupData['ipos'] as List).length}'),
              Text('• Users: ${(backupData['persons'] as List).length}'),
              Text('• Banks: ${(backupData['banks'] as List).length}'),
              SizedBox(height: 16),
              Text(
                '⚠️ Current data will be lost!',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Get.back(result: true),
              child: Text('Import & Replace All'),
            ),
          ],
        ),
        barrierDismissible: false,
      );

      if (confirmed != true) {
        Get.snackbar('Cancelled', 'Import cancelled');
        return false;
      }

      // Clear existing data
      await _clearAllData();

      // Import IPOs
      final List<dynamic> iposJson = backupData['ipos'];
      final ipos = iposJson.map((e) => IPO.fromJson(e)).toList();
      await DataService.saveIpos(ipos);

      // Import Persons
      final List<dynamic> personsJson = backupData['persons'];
      final persons = personsJson.map((e) => Person.fromJson(e)).toList();
      await DataService.savePersons(persons);

      // Import Banks
      final List<dynamic> banksJson = backupData['banks'];
      final banks = banksJson.map((e) => e.toString()).toList();
      await DataService.saveBanks(banks);

      // Import Charge Payments
      if (backupData.containsKey('chargePayments')) {
        await _importChargePayments(backupData['chargePayments']);
      }

      Get.snackbar(
        'Success',
        'All data imported successfully! Restart recommended.',
        backgroundColor: Get.theme.colorScheme.primary.withOpacity(0.8),
        colorText: Colors.white,
        duration: Duration(seconds: 5),
      );

      return true;
    } catch (e) {
      Get.snackbar(
        'Import Failed',
        'Error: $e',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,
        duration: Duration(seconds: 5),
      );
      return false;
    }
  }

  // ===== HELPER METHODS =====

  static Map<String, dynamic> _serializeChargePayments(
      Map<String, List<PaymentEntry>> payments,
      ) {
    Map<String, dynamic> serialized = {};
    payments.forEach((userName, paymentList) {
      serialized[userName] = paymentList.map((p) => p.toJson()).toList();
    });
    return serialized;
  }

  static Future<void> _importChargePayments(Map<String, dynamic> paymentsData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('charge_payments', json.encode(paymentsData));
  }

  static Future<void> _clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('ipos');
    await prefs.remove('persons');
    await prefs.remove('banks');
    await prefs.remove('charge_payments');
  }

  static String _formatDate(String? isoDate) {
    if (isoDate == null) return 'Unknown';
    try {
      final date = DateTime.parse(isoDate);
      return DateFormat('dd MMM yyyy, hh:mm a').format(date);
    } catch (e) {
      return 'Invalid date';
    }
  }
}
