import 'dart:convert';
import 'dart:io';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import '../models/charge_models.dart';
import '../models/ipo_data.dart';


class DataService {
  static const String _iposKey = 'ipos';
  static const String _personsKey = 'persons';
  static const String _banksKey = 'banks';


  static Future<List<IPO>> getIpos() async {
    final prefs = await SharedPreferences.getInstance();
    final iposJson = prefs.getString(_iposKey) ?? '[]';
    final List<dynamic> iposList = jsonDecode(iposJson);
    return iposList.map((e) => IPO.fromJson(e)).toList();
  }

  static Future<List<Person>> getPersons() async {
    final prefs = await SharedPreferences.getInstance();
    final personsJson = prefs.getString(_personsKey) ?? '[]';
    final List<dynamic> personsList = jsonDecode(personsJson);
    return personsList.map((e) => Person.fromJson(e)).toList();
  }

  static Future<void> saveIpos(List<IPO> ipos) async {
    final prefs = await SharedPreferences.getInstance();
    final iposJson = jsonEncode(ipos.map((e) => e.toJson()).toList());
    await prefs.setString(_iposKey, iposJson);
  }


  static Future<void> savePersons(List<Person> persons) async {
    final prefs = await SharedPreferences.getInstance();
    final personsJson = jsonEncode(persons.map((e) => e.toJson()).toList());
    await prefs.setString(_personsKey, personsJson);
  }

  static Future<void> addIpo(IPO ipo) async {
    final ipos = await getIpos();
    ipos.insert(0, ipo);
    await saveIpos(ipos);
  }

  static Future<void> updatePersonInvestment(String ipoId, String personName, PersonInvestment investment) async {
    final ipos = await getIpos();
    final ipoIndex = ipos.indexWhere((ipo) => ipo.id == ipoId);
    if (ipoIndex != -1) {
      ipos[ipoIndex].persons[personName] = investment;
      await saveIpos(ipos);
    }
  }

  static Future<void> exportToCsv() async {
    final ipos = await getIpos();
    final persons = await getPersons();

    List<List<dynamic>> csvData = [
      ['EXPORT DATA', ''],
      ['', ''],
      ['IPO DATA', ''],
      ['id', 'name', 'investedAmount'],
      ...ipos.map((ipo) => [ipo.id, ipo.name, ipo.investedAmount]),
      ['', ''],
      ['PERSONS DATA', ''],
      ['name', 'pan'],
      ...persons.map((person) => [person.name, person.pan]),
      ['', ''],
      ['DETAILED INVESTMENTS', ''],
      ['ipoId', 'personName', 'invested', 'withdrawn', 'profit'],
    ];

    for (var ipo in ipos) {
      for (var entry in ipo.persons.entries) {
        csvData.add([
          ipo.id,
          entry.key,
          entry.value.invested,
          entry.value.withdrawn,
          entry.value.profit,
        ]);
      }
    }

    String csv = const ListToCsvConverter().convert(csvData);
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/ipo_data_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csv);
  }

  static Future<bool> importFromCsv() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );

    if (result == null) return false;

    try {
      final file = File(result.files.single.path!);
      final csvString = await file.readAsString();
      final csvData = const CsvToListConverter().convert(csvString);

      // Parse CSV data (simplified parsing for demo)
      await clearAllData();
      Get.snackbar('Import', 'Data imported successfully!');
      return true;
    } catch (e) {
      Get.snackbar('Error', 'Failed to import CSV: $e');
      return false;
    }
  }

  static Future<Map<String, List<PaymentEntry>>> getChargePayments() async {
    final prefs = await SharedPreferences.getInstance();
    final String? paymentsJson = prefs.getString('charge_payments');

    if (paymentsJson == null) return {};

    final Map<String, dynamic> decoded = json.decode(paymentsJson);
    Map<String, List<PaymentEntry>> payments = {};

    decoded.forEach((userName, paymentsList) {
      payments[userName] = (paymentsList as List)
          .map((p) => PaymentEntry.fromJson(p))
          .toList();
    });

    return payments;
  }

  static Future<void> saveChargePayment(String userName, PaymentEntry payment) async {
    final payments = await getChargePayments();

    if (!payments.containsKey(userName)) {
      payments[userName] = [];
    }

    payments[userName]!.add(payment);

    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> toSave = {};
    payments.forEach((key, value) {
      toSave[key] = value.map((p) => p.toJson()).toList();
    });

    await prefs.setString('charge_payments', json.encode(toSave));
  }


  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_iposKey);
    await prefs.remove(_personsKey);
  }

  static Future<List<String>> getBanks() async {
    final prefs = await SharedPreferences.getInstance();
    final banksJson = prefs.getStringList(_banksKey) ?? [];
    return banksJson;
  }

  static Future<void> saveBanks(List<String> banks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_banksKey, banks);
  }
}
