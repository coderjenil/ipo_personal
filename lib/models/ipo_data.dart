class IPO {
  final String id;
  final String name;
  final double investedAmount;
  final Map<String, PersonInvestment> persons;
  final String? listingDate;  // ✅ ADDED

  IPO({
    required this.id,
    required this.name,
    required this.investedAmount,
    this.persons = const {},
    this.listingDate,  // ✅ ADDED
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'investedAmount': investedAmount,
    'persons': persons.map((key, value) => MapEntry(key, value.toJson())),
    'listingDate': listingDate,  // ✅ ADDED
  };

  factory IPO.fromJson(Map<String, dynamic> json) => IPO(
    id: json['id'],
    name: json['name'],
    investedAmount: (json['investedAmount'] ?? 0.0).toDouble(),
    persons: (json['persons'] as Map<String, dynamic>?)
        ?.map((key, value) =>
        MapEntry(key, PersonInvestment.fromJson(value)))
        ?? {},
    listingDate: json['listingDate'],  // ✅ ADDED
  );
}
class PersonInvestment {
  final double invested;
  final double? withdrawn; // ✅ Optional now
  final String? bankName; // ✅ NEW
  final String status; // ✅ NEW: pending/allotted/not_allotted
  final bool instantChargePaid;

  double get profit => (withdrawn ?? 0) - invested;

  PersonInvestment({
    required this.invested,
    this.withdrawn,
    this.bankName,
    this.instantChargePaid = false,
    this.status = 'pending', // ✅ Default status
  });

  Map<String, dynamic> toJson() => {
    'invested': invested,
    'withdrawn': withdrawn,
    'bankName': bankName,
    'status': status,
    'instantChargePaid': instantChargePaid,
  };

  factory PersonInvestment.fromJson(Map<String, dynamic> json) => PersonInvestment(
    invested: (json['invested'] ?? 0.0).toDouble(),
    withdrawn: json['withdrawn'] != null ? (json['withdrawn'] as num).toDouble() : null,
    bankName: json['bankName'],
    status: json['status'] ?? 'pending',
    instantChargePaid: json['instantChargePaid'] ?? false,
  );
}


class Person {
  final String name;
  final String pan;
  final String? tpin;
  final String userType; // ✅ NEW: 'free', '10_percent', '30_percent', 'mixed'
  final bool instantChargePaid; // ✅ NEW: for types 2,3,4 (10%/30% instant charge)

  Person({
    required this.name,
    required this.pan,
    this.tpin,
    this.userType = 'free',
    this.instantChargePaid = false,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'pan': pan,
    'tpin': tpin,
    'userType': userType,
    'instantChargePaid': instantChargePaid,
  };

  factory Person.fromJson(Map<String, dynamic> json) => Person(
    name: json['name'],
    pan: json['pan'],
    tpin: json['tpin'],
    userType: json['userType'] ?? 'free',
    instantChargePaid: json['instantChargePaid'] ?? false,
  );
}


