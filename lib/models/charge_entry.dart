class ChargeEntry {
  final String ipoName;
  final double profit;
  final double charge20Percent;

  ChargeEntry({
    required this.ipoName,
    required this.profit,
    required this.charge20Percent,
  });

  Map<String, dynamic> toJson() => {
    'ipoName': ipoName,
    'profit': profit,
    'charge20Percent': charge20Percent,
  };

  factory ChargeEntry.fromJson(Map<String, dynamic> json) => ChargeEntry(
    ipoName: json['ipoName'],
    profit: (json['profit'] ?? 0.0).toDouble(),
    charge20Percent: (json['charge20Percent'] ?? 0.0).toDouble(),
  );
}
