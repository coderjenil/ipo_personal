class PaymentEntry {
  final double amount;
  final String date;

  PaymentEntry({required this.amount, required this.date});

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'date': date,
  };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) => PaymentEntry(
    amount: (json['amount'] ?? 0.0).toDouble(),
    date: json['date'] ?? '',
  );
}
