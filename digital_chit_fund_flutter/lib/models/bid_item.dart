class BidItem {
  final String id;
  final String groupId;
  final String userId;
  final String userName;
  final int bidAmount;
  final int month;
  final String bidDate;
  final String status;

  BidItem({
    required this.id,
    required this.groupId,
    required this.userId,
    required this.userName,
    required this.bidAmount,
    this.month = 1,
    required this.bidDate,
    this.status = 'pending',
  });

  factory BidItem.fromJson(Map<String, dynamic> json, {String? fallbackName}) {
    final amount = (json['bidAmount'] ?? json['discountAmount'] ?? 0) is num
        ? (json['bidAmount'] ?? json['discountAmount'] ?? 0).toInt()
        : int.tryParse((json['bidAmount'] ?? json['discountAmount'] ?? 0).toString()) ?? 0;

    return BidItem(
      id: json['id']?.toString() ?? '',
      groupId: json['groupId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ??
          json['winnerName']?.toString() ??
          fallbackName ??
          'Bidder',
      bidAmount: amount,
      month: (json['month'] ?? 1) is num
          ? (json['month'] ?? 1).toInt()
          : int.tryParse(json['month']?.toString() ?? '1') ?? 1,
      bidDate: json['bidDate']?.toString() ?? DateTime.now().toIso8601String(),
      status: json['status']?.toString() ?? 'pending',
    );
  }
}
