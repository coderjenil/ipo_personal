import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/ipo_data.dart';
import '../models/charge_models.dart';
import 'data_service.dart';

class CSVExportService {
  static Future<void> exportAndShareOnWhatsApp() async {
    try {
      // Get all data
      final ipos = await DataService.getIpos();
      final persons = await DataService.getPersons();
      final chargePayments = await DataService.getChargePayments();

      // Generate CSV content
      List<List<dynamic>> rows = [];

      // ===== SUMMARY SECTION =====
      rows.add(['IPO PROFIT REPORT']);
      rows.add(['Generated on: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}']);
      rows.add([]);

      // ===== TOTAL SUMMARY =====
      double totalGrossProfit = 0;
      double totalInstantCharge = 0;
      double totalTax20 = 0;

      for (var ipo in ipos) {
        for (var investment in ipo.persons.values) {
          if (investment.withdrawn != null) {
            totalGrossProfit += investment.profit;
          }
        }
      }

      for (var person in persons) {
        final grossProfit = _calculateUserGrossProfit(ipos, person.name);

        // Calculate instant charge
        if (person.userType == 'percent10' || person.userType == 'mixed') {
          totalInstantCharge += grossProfit * 0.1;
        } else if (person.userType == 'percent30') {
          totalInstantCharge += grossProfit * 0.3;
        }

        // Calculate 20% tax
        if (person.userType == 'mixed' || person.userType == 'tax20') {
          totalTax20 += grossProfit * 0.2;
        }
      }

      final totalNetProfit = totalGrossProfit - totalInstantCharge - totalTax20;

      rows.add(['OVERALL SUMMARY']);
      rows.add(['Total Gross Profit', '₹${totalGrossProfit.toStringAsFixed(0)}']);
      rows.add(['Total Instant Charges', '₹${totalInstantCharge.toStringAsFixed(0)}']);
      rows.add(['Total 20% Tax', '₹${totalTax20.toStringAsFixed(0)}']);
      rows.add(['Total Net Profit', '₹${totalNetProfit.toStringAsFixed(0)}']);
      rows.add([]);

      // ===== USER-WISE BREAKDOWN =====
      rows.add(['USER-WISE PROFIT BREAKDOWN']);
      rows.add(['User Name', 'User Type', 'Gross Profit', 'Instant Charge', '20% Tax', 'Net Profit', 'IPO Count']);

      for (var person in persons) {
        final grossProfit = _calculateUserGrossProfit(ipos, person.name);

        double instantCharge = 0;
        if (person.userType == 'percent10' || person.userType == 'mixed') {
          instantCharge = grossProfit * 0.1;
        } else if (person.userType == 'percent30') {
          instantCharge = grossProfit * 0.3;
        }

        double tax20 = 0;
        if (person.userType == 'mixed' || person.userType == 'tax20') {
          tax20 = grossProfit * 0.2;
        }

        final netProfit = grossProfit - instantCharge - tax20;

        int ipoCount = 0;
        for (var ipo in ipos) {
          if (ipo.persons.containsKey(person.name)) {
            ipoCount++;
          }
        }

        rows.add([
          person.name,
          _getUserTypeLabel(person.userType),
          '₹${grossProfit.toStringAsFixed(0)}',
          '₹${instantCharge.toStringAsFixed(0)}',
          '₹${tax20.toStringAsFixed(0)}',
          '₹${netProfit.toStringAsFixed(0)}',
          ipoCount.toString(),
        ]);
      }
      rows.add([]);

      // ===== IPO-WISE DETAILS =====
      rows.add(['IPO-WISE INVESTMENT DETAILS']);
      rows.add(['IPO Name', 'Listing Date', 'User Name', 'Invested', 'Withdrawn', 'Profit/Loss', 'Status', 'Bank', 'Lots', 'Withdrawal Date', 'Instant Charge Paid']);

      for (var ipo in ipos) {
        for (var entry in ipo.persons.entries) {
          final userName = entry.key;
          final investment = entry.value;

          rows.add([
            ipo.name,
            ipo.listingDate ?? 'N/A',
            userName,
            '₹${investment.invested.toStringAsFixed(0)}',
            investment.withdrawn != null ? '₹${investment.withdrawn!.toStringAsFixed(0)}' : 'Pending',
            investment.withdrawn != null ? '₹${investment.profit.toStringAsFixed(0)}' : '₹0',
            _getStatusText(investment.status),
            investment.bankName ?? 'N/A',
            investment.instantChargePaid == true ? 'Yes' : 'No',
          ]);
        }
      }
      rows.add([]);

      // ===== 20% TAX PAYMENT TRACKING =====
      if (chargePayments.isNotEmpty) {
        rows.add(['20% TAX PAYMENT HISTORY']);
        rows.add(['User Name', 'Total Tax Due', 'Total Paid', 'Pending', 'Payment Details']);

        for (var person in persons) {
          if (person.userType == 'mixed' || person.userType == 'tax20') {
            final grossProfit = _calculateUserGrossProfit(ipos, person.name);
            final tax20Due = grossProfit * 0.2;

            final payments = chargePayments[person.name] ?? [];
            double totalPaid = 0;
            for (var payment in payments) {
              totalPaid += payment.amount;
            }
            final pending = tax20Due - totalPaid;

            String paymentDetails = '';
            if (payments.isNotEmpty) {
              paymentDetails = payments.map((p) => '₹${p.amount.toStringAsFixed(0)} on ${p.date}').join('; ');
            }

            rows.add([
              person.name,
              '₹${tax20Due.toStringAsFixed(0)}',
              '₹${totalPaid.toStringAsFixed(0)}',
              '₹${pending.toStringAsFixed(0)}',
              paymentDetails.isEmpty ? 'No payments yet' : paymentDetails,
            ]);
          }
        }
      }

      // Convert to CSV string
      String csv = const ListToCsvConverter().convert(rows);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final filePath = '${directory.path}/IPO_Profit_Report_$timestamp.csv';
      final file = File(filePath);
      await file.writeAsString(csv);

      // Share via WhatsApp to specific number
      final xFile = XFile(filePath);

      // Share with text to trigger WhatsApp
      await Share.shareXFiles(
        [xFile],
        text: 'IPO Profit Report - ${DateFormat('dd MMM yyyy').format(DateTime.now())}\n\nSending to: +918320782320',
      );

      // Note: To share directly to WhatsApp number, user needs to select WhatsApp from share menu
      // and manually select the contact or you need to use url_launcher with whatsapp:// scheme
      // But sharing files via URL scheme is not reliable, so using Share is better

    } catch (e) {
      throw Exception('Failed to export CSV: $e');
    }
  }

  static double _calculateUserGrossProfit(List<IPO> ipos, String userName) {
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

  static String _getUserTypeLabel(String userType) {
    switch (userType) {
      case 'free':
        return 'Free (100%)';
      case 'percent10':
        return '10% Charge';
      case 'percent30':
        return '30% Charge';
      case 'mixed':
        return '10% + 20% Tax';
      case 'tax20':
        return '20% Tax Only';
      default:
        return 'Unknown';
    }
  }

  static String _getStatusText(String status) {
    switch (status) {
      case 'allotted':
        return 'ALLOTTED';
      case 'not_allotted':
        return 'NOT ALLOTTED';
      default:
        return 'PENDING';
    }
  }
}
