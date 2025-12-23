import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/data_service.dart';
import '../models/ipo_data.dart';

class AddInvestmentScreen extends StatefulWidget {
  final String ipoId;
  final String? personName;
  final PersonInvestment? investment;
  final double fixedInvestedAmount;
  final List<String>? existingPersons;

  AddInvestmentScreen({
    required this.ipoId,
    this.personName,
    this.investment,
    required this.fixedInvestedAmount,
    this.existingPersons,
  });

  @override
  _AddInvestmentScreenState createState() => _AddInvestmentScreenState();
}

class _AddInvestmentScreenState extends State<AddInvestmentScreen> {
  final withdrawnController = TextEditingController();
  String? selectedPerson;
  String? selectedBank;
  List<Person> allPersons = [];
  List<String> allBanks = [];
  List<String> availablePersons = [];
  bool isAllotted = false;

  @override
  void initState() {
    super.initState();
    _loadData();

    if (widget.investment != null) {
      selectedBank = widget.investment!.bankName;
      isAllotted = widget.investment!.status == 'allotted';
      if (widget.investment!.withdrawn != null) {
        withdrawnController.text = widget.investment!.withdrawn.toString();
      }
    }
  }

  Future<void> _loadData() async {
    allPersons = await DataService.getPersons();
    allBanks = await DataService.getBanks();

    if (widget.personName == null && widget.existingPersons != null) {
      availablePersons = allPersons
          .where((person) => !widget.existingPersons!.contains(person.name))
          .map((person) => person.name)
          .toList();
    }

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final investedAmount = widget.fixedInvestedAmount;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.personName != null ? 'Edit Investment' : 'Add Investment'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            // Fixed Invested Amount Card
            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet, color: Colors.green),
                    SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Invested Amount (Fixed)',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('₹${investedAmount.toStringAsFixed(0)}',
                            style: TextStyle(fontSize: 20, color: Colors.green.shade700)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),

            // USER SELECTION (Only for ADD mode)
            if (widget.personName == null) ...[
              if (allPersons.isEmpty)
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.person_add_disabled, size: 48, color: Colors.orange),
                      SizedBox(height: 12),
                      Text('No Users Available',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      SizedBox(height: 8),
                      Text('Add users first from "Users" tab'),
                    ],
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: 'Select User',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  value: selectedPerson,
                  items: availablePersons.map((personName) {
                    final person = allPersons.firstWhere((p) => p.name == personName);
                    return DropdownMenuItem(
                      value: personName,
                      child: Row(
                        children: [
                          CircleAvatar(
                            child: Text(personName[0].toUpperCase()),
                            radius: 16,
                          ),
                          SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(personName.toUpperCase()),
                              Text('PAN: ${person.pan}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => selectedPerson = value),
                ),
              SizedBox(height: 20),
            ] else ...[
              // Show selected person in EDIT mode
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text(widget.personName![0].toUpperCase()),
                  ),
                  title: Text(widget.personName!.toUpperCase()),
                  subtitle: Text('Fixed for this IPO'),
                ),
              ),
              SizedBox(height: 20),
            ],

            // BANK SELECTION
            if (allBanks.isEmpty)
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: Column(
                  children: [
                    Icon(Icons.account_balance, size: 48, color: Colors.orange),
                    SizedBox(height: 12),
                    Text('No Banks Available',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 8),
                    Text('Add banks first from "Banks" tab'),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Select Bank',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance),
                ),
                value: selectedBank,
                items: allBanks.map((bank) => DropdownMenuItem(
                  value: bank,
                  child: Text(bank),
                )).toList(),
                onChanged: (value) => setState(() => selectedBank = value),
              ),
            SizedBox(height: 20),

            // WITHDRAWN AMOUNT (Only if ALLOTTED in edit mode)
            if (widget.personName != null && isAllotted) ...[
              TextField(
                controller: withdrawnController,
                decoration: InputDecoration(
                  labelText: 'Withdrawn Amount (Optional)',
                  hintText: 'Enter if withdrawn',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.currency_rupee),
                  prefixText: '₹',
                ),
                keyboardType: TextInputType.number,
              ),
              SizedBox(height: 20),

              // Profit Preview (if withdrawn amount entered)
              if (withdrawnController.text.isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    children: [
                      Text('Profit Preview:',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      SizedBox(height: 8),
                      Text('Invested: ₹${investedAmount.toStringAsFixed(0)}'),
                      Text('Withdrawn: ₹${double.tryParse(withdrawnController.text) ?? 0}'),
                      Text(
                        'Profit: ₹${(double.tryParse(withdrawnController.text) ?? 0 - investedAmount).toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: (double.tryParse(withdrawnController.text) ?? 0) > investedAmount
                              ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            SizedBox(height: 30),

            // SUBMIT BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _canSubmit() ? _saveInvestment : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text('Submit', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _canSubmit() {
    if (widget.personName == null) {
      return selectedPerson != null && selectedBank != null;
    }
    return selectedBank != null;
  }

  void _saveInvestment() {
    final personName = widget.personName ?? selectedPerson;
    final withdrawn = withdrawnController.text.isNotEmpty
        ? double.tryParse(withdrawnController.text)
        : null;

    if (personName == null || selectedBank == null) {
      Get.snackbar('Error', 'Please select user and bank');
      return;
    }

    final investment = PersonInvestment(
      invested: widget.fixedInvestedAmount,
      withdrawn: withdrawn,
      bankName: selectedBank,
      status: widget.investment?.status ?? 'pending', // Keep existing status or pending
    );

    DataService.updatePersonInvestment(
      widget.ipoId,
      personName,
      investment,
    ).then((_) {
      Get.back();
      Get.snackbar(
        'Success',
        'Investment ${widget.personName != null ? "updated" : "added"} for $personName!',
        backgroundColor: Colors.green.shade600,
        colorText: Colors.white,
      );
    }).catchError((e) {
      Get.snackbar('Error', 'Failed to save: $e');
    });
  }
}
