class TransactionItem {
  final String id;
  final String groupName;
  final int amount;
  final String date;
  final String status;
  final String? utr;

  TransactionItem({
    required this.id,
    required this.groupName,
    required this.amount,
    required this.date,
    required this.status,
    this.utr,
  });

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      id: json['id']?.toString() ?? '',
      groupName: json['groupName']?.toString() ?? json['group_name']?.toString() ?? 'Chit Payment',
      amount: (json['amount'] ?? 0) is num
          ? (json['amount'] ?? 0).toInt()
          : int.tryParse(json['amount']?.toString() ?? '0') ?? 0,
      date: json['date']?.toString() ?? json['created_at']?.toString() ?? '',
      status: json['status']?.toString() ?? 'completed',
      utr: json['utr']?.toString() ?? json['referenceId']?.toString(),
    );
  }
}
