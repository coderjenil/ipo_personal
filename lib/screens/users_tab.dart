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

  Future<void> deletePerson(String name) async {
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Delete User'),
        content: Text('Delete ${name.toUpperCase()}?'),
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
      final updatedPersons = persons.where((p) => p.name != name).toList();
      await DataService.savePersons(updatedPersons);
      await loadPersons();
      Get.snackbar('Deleted', '${name.toUpperCase()} removed!');
    }
  }

  String getUserTypeLabel(String userType) {
    switch (userType) {
      case 'free':
        return 'Free (0%)';
      case 'percent10':
        return '10% Instant';
      case 'percent30':
        return '30% Instant';
      case 'mixed':
        return 'Mixed (10% + 20%)';
      case 'tax20':
        return 'Only 20% Tax';
      default:
        return 'Free';
    }
  }

  Color getUserTypeColor(String userType) {
    switch (userType) {
      case 'free':
        return Colors.green;
      case 'percent10':
        return Colors.blue;
      case 'percent30':
        return Colors.orange;
      case 'mixed':
        return Colors.purple;
      case 'tax20':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }
}

class UsersTab extends StatelessWidget {
  final controller = Get.put(UsersTabController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Users'),
        actions: [
          Obx(() => IconButton(
            icon: controller.isLoading.value
                ? SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : Icon(Icons.refresh),
            onPressed: controller.isLoading.value ? null : controller.loadPersons,
          )),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return Center(child: CircularProgressIndicator());
        }

        return RefreshIndicator(
          onRefresh: controller.loadPersons,
          child: controller.persons.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No users added yet', style: TextStyle(fontSize: 18, color: Colors.grey)),
                SizedBox(height: 8),
                Text('Tap + button to add users', style: TextStyle(color: Colors.grey)),
              ],
            ),
          )
              : ListView.builder(
            padding: EdgeInsets.all(12),
            itemCount: controller.persons.length,
            itemBuilder: (context, index) {
              final person = controller.persons[index];
              return Card(
                margin: EdgeInsets.only(bottom: 12),
                elevation: 2,
                child: ListTile(
                  contentPadding: EdgeInsets.all(16),
                  leading: CircleAvatar(
                    backgroundColor: controller.getUserTypeColor(person.userType).withOpacity(0.2),
                    child: Text(
                      person.name[0].toUpperCase(),
                      style: TextStyle(
                        color: controller.getUserTypeColor(person.userType),
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  title: Text(
                    person.name.toUpperCase(),
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(height: 4),
                      Text('PAN: ${person.pan}'),
                      if (person.tpin != null) Text('TPIN: ${person.tpin}'),
                      SizedBox(height: 6),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: controller.getUserTypeColor(person.userType).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          controller.getUserTypeLabel(person.userType),
                          style: TextStyle(
                            color: controller.getUserTypeColor(person.userType),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton(
                    icon: Icon(Icons.more_vert),
                    onSelected: (value) {
                      if (value == 'edit') {
                        _showAddEditUserDialog(context, person: person);
                      } else if (value == 'delete') {
                        controller.deletePerson(person.name);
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
        );
      }),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddEditUserDialog(context),
        child: Icon(Icons.add),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showAddEditUserDialog(BuildContext context, {Person? person}) {
    final nameController = TextEditingController(text: person?.name ?? '');
    final panController = TextEditingController(text: person?.pan ?? '');
    final tpinController = TextEditingController(text: person?.tpin ?? '');
    String selectedUserType = person?.userType ?? 'free';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(person == null ? Icons.person_add : Icons.edit, color: Colors.green),
              SizedBox(width: 12),
              Text(person == null ? 'Add User' : 'Edit User'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  enabled: person == null,
                ),
                SizedBox(height: 16),
                TextField(
                  controller: panController,
                  decoration: InputDecoration(
                    labelText: 'PAN',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.credit_card),
                  ),
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 10,
                ),
                SizedBox(height: 16),
                TextField(
                  controller: tpinController,
                  decoration: InputDecoration(
                    labelText: 'TPIN (Optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  maxLength: 6,
                ),
                SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedUserType,
                  decoration: InputDecoration(
                    labelText: 'User Type',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category),
                  ),
                  items: [
                    DropdownMenuItem(value: 'free', child: Text('Free (0%)')),
                    DropdownMenuItem(value: 'percent10', child: Text('10% Instant Charge')),
                    DropdownMenuItem(value: 'percent30', child: Text('30% Instant Charge')),
                    DropdownMenuItem(value: 'mixed', child: Text('Mixed (10% Instant + 20% Tax)')),
                    DropdownMenuItem(value: 'tax20', child: Text('Only 20% Tax')),
                  ],
                  onChanged: (value) => setState(() => selectedUserType = value!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                if (nameController.text.isEmpty || panController.text.isEmpty) {
                  Get.snackbar('Error', 'Name and PAN are required');
                  return;
                }

                final newPerson = Person(
                  name: nameController.text.trim(),
                  pan: panController.text.trim().toUpperCase(),
                  tpin: tpinController.text.isEmpty ? null : tpinController.text.trim(),
                  userType: selectedUserType,
                  instantChargePaid: person?.instantChargePaid ?? false,
                );

                final persons = await DataService.getPersons();
                if (person == null) {
                  persons.add(newPerson);
                } else {
                  final index = persons.indexWhere((p) => p.name == person.name);
                  if (index != -1) persons[index] = newPerson;
                }

                await DataService.savePersons(persons);
                controller.loadPersons();
                Navigator.pop(context);
                Get.snackbar(
                  'Success',
                  '${nameController.text.toUpperCase()} ${person == null ? "added" : "updated"}!',
                  backgroundColor: Colors.green.shade600,
                  colorText: Colors.white,
                );
              },
              child: Text(person == null ? 'Add User' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }
}
