import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/ipo_data.dart';
import '../services/data_service.dart';

class AllotmentSelectionScreen extends StatefulWidget {
  final IPO ipo;

  AllotmentSelectionScreen({required this.ipo});

  @override
  _AllotmentSelectionScreenState createState() => _AllotmentSelectionScreenState();
}

class _AllotmentSelectionScreenState extends State<AllotmentSelectionScreen> {
  Map<String, bool> selectedUsers = {};

  @override
  void initState() {
    super.initState();
    // Pre-select already allotted users
    widget.ipo.persons.forEach((name, investment) {
      selectedUsers[name] = investment.status == 'allotted';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Allotment Selection'),
        actions: [
          // ✅ FIXED: More visible Save button
          IconButton(
            icon: Icon(Icons.check_circle, size: 28),
            tooltip: 'Save Allotment',
            onPressed: _saveAllotment,
          ),
          SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.blue.shade50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Users: ${widget.ipo.persons.length}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  'Selected: ${selectedUsers.values.where((v) => v).length}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.blue.shade800,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: widget.ipo.persons.isEmpty
                ? Center(
              child: Text(
                'No investments to allot',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
                : ListView.builder(
              itemCount: widget.ipo.persons.length,
              itemBuilder: (context, index) {
                final entry = widget.ipo.persons.entries.elementAt(index);
                final personName = entry.key;
                final investment = entry.value;
                final isSelected = selectedUsers[personName] ?? false;

                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  elevation: isSelected ? 4 : 1,
                  color: isSelected ? Colors.green.shade50 : Colors.white,
                  child: CheckboxListTile(
                    value: isSelected,
                    onChanged: (value) {
                      setState(() => selectedUsers[personName] = value ?? false);
                    },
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
                        Text('Invested: ₹${investment.invested.toStringAsFixed(0)}'),
                      ],
                    ),
                    secondary: CircleAvatar(
                      backgroundColor: isSelected ? Colors.green : Colors.grey,
                      child: Icon(
                        isSelected ? Icons.check : Icons.person,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      // ✅ ALTERNATIVE: Bottom floating action button
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveAllotment,
        icon: Icon(Icons.check_circle),
        label: Text('SAVE ALLOTMENT'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _saveAllotment() async {
    final ipos = await DataService.getIpos();
    final ipoIndex = ipos.indexWhere((i) => i.id == widget.ipo.id);

    if (ipoIndex != -1) {
      final ipo = ipos[ipoIndex];

      // Update status for each person
      ipo.persons.forEach((name, investment) {
        final isSelected = selectedUsers[name] ?? false;
        ipo.persons[name] = PersonInvestment(
          invested: investment.invested,
          withdrawn: investment.withdrawn,
          bankName: investment.bankName,
          status: isSelected ? 'allotted' : 'not_allotted',
        );
      });

      await DataService.saveIpos(ipos);
      Get.back(result: true); // Signal refresh
      Get.snackbar(
        'Success',
        'Allotment saved! ${selectedUsers.values.where((v) => v).length} users allotted',
        backgroundColor: Colors.green.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
    }
  }
}
