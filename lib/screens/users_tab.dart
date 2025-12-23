import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/data_service.dart';
import '../models/ipo_data.dart';

class UsersTabController extends GetxController {
  var persons = <Person>[].obs;
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadPersons();
  }

  Future<void> loadPersons() async {
    isLoading.value = true;
    persons.value = await DataService.getPersons();
    isLoading.value = false;
  }

  bool isNameExists(String name, {int? excludeIndex}) {
    for (int i = 0; i < persons.length; i++) {
      if (excludeIndex != null && i == excludeIndex) continue;
      if (persons[i].name.toLowerCase() == name.toLowerCase()) {
        return true;
      }
    }
    return false;
  }

  bool isValidTpin(String? tpin) {
    if (tpin == null || tpin.isEmpty) return true;
    if (tpin.length != 6) return false;
    return int.tryParse(tpin) != null;
  }

  Future<void> addPerson(String name, String pan, String? tpin, String userType) async {
    if (name.isEmpty || pan.isEmpty) {
      Get.snackbar(
        'Error',
        'Please fill name and PAN',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (!isValidTpin(tpin)) {
      Get.snackbar(
        'Error',
        'TPIN must be 6 digits (or leave empty)',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (isNameExists(name)) {
      await Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange, size: 28),
              SizedBox(width: 12),
              Text('Name Already Exists!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text('The name "$name" is already used. Choose a different name.'),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () => Get.back(),
              child: Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final normalizedTpin = (tpin?.trim().isEmpty ?? true) ? null : tpin!.trim();
    final person = Person(
      name: name,
      pan: pan,
      tpin: normalizedTpin,
      userType: userType,
      instantChargePaid: false,
    );

    final personsList = await DataService.getPersons();
    personsList.add(person);
    await DataService.savePersons(personsList);
    await loadPersons();
    Get.snackbar(
      'Success',
      '$name added successfully!',
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
    );
  }

  Future<void> updatePerson(int index, String name, String pan, String? tpin, String userType) async {
    if (name.isEmpty || pan.isEmpty) {
      Get.snackbar(
        'Error',
        'Please fill name and PAN',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (!isValidTpin(tpin)) {
      Get.snackbar(
        'Error',
        'TPIN must be 6 digits (or leave empty)',
        backgroundColor: Colors.orange.shade600,
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
      );
      return;
    }

    if (isNameExists(name, excludeIndex: index)) {
      await Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange, size: 28),
              SizedBox(width: 12),
              Text('Name Already Exists!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text('The name "$name" is already used by another user.'),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              onPressed: () => Get.back(),
              child: Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    final normalizedTpin = (tpin?.trim().isEmpty ?? true) ? null : tpin!.trim();
    final personsList = await DataService.getPersons();
    final currentPerson = personsList[index];

    personsList[index] = Person(
      name: name,
      pan: pan,
      tpin: normalizedTpin,
      userType: userType,
      instantChargePaid: currentPerson.instantChargePaid, // Keep existing payment status
    );

    await DataService.savePersons(personsList);
    await loadPersons();
    Get.snackbar(
      'Success',
      'User updated successfully!',
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      snackPosition: SnackPosition.TOP,
    );
  }

  Future<bool> deletePerson(int index) async {
    final person = persons[index];

    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text('Delete User?', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text('This will delete "${person.name}" permanently.'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[700])),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Get.back(result: true),
            child: Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final personsList = await DataService.getPersons();
        personsList.removeAt(index);
        await DataService.savePersons(personsList);
        await loadPersons();
        Get.snackbar(
          'Deleted',
          '${person.name} deleted!',
          backgroundColor: Colors.red.shade600,
          colorText: Colors.white,
          snackPosition: SnackPosition.TOP,
        );
        return true;
      } catch (e) {
        Get.snackbar('Error', 'Failed to delete user: $e');
        return false;
      }
    }
    return false;
  }

  String getUserTypeLabel(String userType) {
    switch (userType) {
      case 'free':
        return 'Free (100% Profit)';
      case 'percent10':
        return '10% Instant Charge';
      case 'percent30':
        return '30% Instant Charge';
      case 'mixed':
        return '10% + 20% Tax';
      default:
        return 'Unknown';
    }
  }
}

class UsersTab extends StatefulWidget {
  @override
  _UsersTabState createState() => _UsersTabState();
}

class _UsersTabState extends State<UsersTab> {
  final controller = Get.put(UsersTabController());
  final nameController = TextEditingController();
  final panController = TextEditingController();
  final tpinController = TextEditingController();
  String selectedUserType = 'free';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Global Users'),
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
                  '${controller.persons.length} Users',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
                ),
              ),
            ),
          )),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.green.shade50,
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                ),
                SizedBox(height: 12),
                TextField(
                  controller: panController,
                  decoration: InputDecoration(
                    labelText: 'PAN Number',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                  textCapitalization: TextCapitalization.characters,
                ),
                SizedBox(height: 12),
                TextField(
                  controller: tpinController,
                  decoration: InputDecoration(
                    labelText: 'TPIN (optional)',
                    hintText: '6-digit T-PIN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.pin),
                    counterText: '',
                  ),
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                ),
                SizedBox(height: 12),
                // USER TYPE DROPDOWN
                DropdownButtonFormField<String>(
                  value: selectedUserType,
                  decoration: InputDecoration(
                    labelText: 'User Type *',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.account_circle),
                  ),
                  items: [
                    DropdownMenuItem(value: 'free', child: Text('Free (100% Profit)')),
                    DropdownMenuItem(value: 'percent10', child: Text('10% Instant Charge')),
                    DropdownMenuItem(value: 'percent30', child: Text('30% Instant Charge')),
                    DropdownMenuItem(value: 'mixed', child: Text('10% Instant + 20% Tax')),
                  ],
                  onChanged: (value) => setState(() => selectedUserType = value!),
                ),
                SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      controller.addPerson(
                        nameController.text.trim(),
                        panController.text.trim(),
                        tpinController.text.trim(),
                        selectedUserType,
                      );
                      nameController.clear();
                      panController.clear();
                      tpinController.clear();
                      setState(() => selectedUserType = 'free');
                    },
                    icon: Icon(Icons.add),
                    label: Text('Add User'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Center(child: CircularProgressIndicator());
              }

              if (controller.persons.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No users added yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                      SizedBox(height: 8),
                      Text('Add your first user above', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: controller.persons.length,
                itemBuilder: (context, index) {
                  final person = controller.persons[index];
                  return Dismissible(
                    key: Key('${person.name}_${person.pan}_$index'),
                    direction: DismissDirection.endToStart,
                    confirmDismiss: (direction) async {
                      return await controller.deletePerson(index);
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
                      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      elevation: 2,
                      child: ListTile(
                        contentPadding: EdgeInsets.all(16),
                        leading: CircleAvatar(
                          backgroundColor: Colors.blue.shade100,
                          child: Text(
                            person.name[0].toUpperCase(),
                            style: TextStyle(
                              color: Colors.blue.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        title: Text(
                          person.name,
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(Icons.credit_card, size: 16, color: Colors.grey),
                                SizedBox(width: 6),
                                Text('PAN: ${person.pan}', style: TextStyle(fontSize: 14)),
                              ],
                            ),
                            if (person.tpin != null && person.tpin!.isNotEmpty) ...[
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.pin, size: 16, color: Colors.grey),
                                  SizedBox(width: 6),
                                  Text('TPIN: ${person.tpin}', style: TextStyle(fontSize: 14)),
                                ],
                              ),
                            ],
                            SizedBox(height: 4),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.purple.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                controller.getUserTypeLabel(person.userType),
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.purple.shade800),
                              ),
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert),
                          onSelected: (value) {
                            if (value == 'edit') {
                              _showEditDialog(context, index, person);
                            } else if (value == 'delete') {
                              controller.deletePerson(index);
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

  void _showEditDialog(BuildContext context, int index, Person person) {
    final editNameController = TextEditingController(text: person.name);
    final editPanController = TextEditingController(text: person.pan);
    final editTpinController = TextEditingController(text: person.tpin ?? '');
    String editUserType = person.userType;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.edit, color: Colors.blue),
                SizedBox(width: 12),
                Text('Edit User'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: editNameController,
                    decoration: InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: editPanController,
                    decoration: InputDecoration(
                      labelText: 'PAN Number',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.credit_card),
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: editTpinController,
                    decoration: InputDecoration(
                      labelText: 'TPIN (optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.pin),
                      counterText: '',
                    ),
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                  ),
                  SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: editUserType,
                    decoration: InputDecoration(
                      labelText: 'User Type',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.account_circle),
                    ),
                    items: [
                      DropdownMenuItem(value: 'free', child: Text('Free (100% Profit)')),
                      DropdownMenuItem(value: 'percent10', child: Text('10% Instant Charge')),
                      DropdownMenuItem(value: 'percent30', child: Text('30% Instant Charge')),
                      DropdownMenuItem(value: 'mixed', child: Text('10% Instant + 20% Tax')),
                    ],
                    onChanged: (value) => setState(() => editUserType = value!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                onPressed: () {
                  controller.updatePerson(
                    index,
                    editNameController.text.trim(),
                    editPanController.text.trim(),
                    editTpinController.text.trim(),
                    editUserType,
                  );
                  Get.back();
                },
                child: Text('Update'),
              ),
            ],
          );
        },
      ),
    );
  }
}
