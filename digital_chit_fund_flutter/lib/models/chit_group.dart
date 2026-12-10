class ChitGroup {
  final String id;
  final String name;
  final int totalAmount;
  final int monthlyContribution;
  final int duration;
  final int currentMonth;
  final int totalMembers;
  final String status;
  final String? nextBidDate;
  final String? organizerUpiId;
  final String? organizerName;
  final String inviteCode;

  ChitGroup({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.monthlyContribution,
    required this.duration,
    this.currentMonth = 1,
    this.totalMembers = 0,
    this.status = 'active',
    this.nextBidDate,
    this.organizerUpiId,
    this.organizerName,
    String? inviteCode,
  }) : inviteCode = inviteCode ??
            (id.replaceAll('-', '').length >= 6
                ? id.replaceAll('-', '').substring(0, 6).toUpperCase()
                : id.toUpperCase());

  factory ChitGroup.fromJson(Map<String, dynamic> json) {
    final idStr = json['id']?.toString() ?? '';
    final code = json['inviteCode']?.toString() ??
        json['code']?.toString() ??
        (idStr.replaceAll('-', '').length >= 6
            ? idStr.replaceAll('-', '').substring(0, 6).toUpperCase()
            : idStr.toUpperCase());

    return ChitGroup(
      id: idStr,
      name: json['name']?.toString() ?? 'Unnamed Chit',
      totalAmount: (json['totalAmount'] ?? json['total_amount'] ?? 0) is num
          ? (json['totalAmount'] ?? json['total_amount'] ?? 0).toInt()
          : int.tryParse(json['totalAmount']?.toString() ?? '0') ?? 0,
      monthlyContribution: (json['monthlyContribution'] ?? json['monthly_contribution'] ?? 0) is num
          ? (json['monthlyContribution'] ?? json['monthly_contribution'] ?? 0).toInt()
          : int.tryParse(json['monthlyContribution']?.toString() ?? '0') ?? 0,
      duration: (json['duration'] ?? 1) is num
          ? (json['duration'] ?? 1).toInt()
          : int.tryParse(json['duration']?.toString() ?? '1') ?? 1,
      currentMonth: (json['currentMonth'] ?? json['current_month'] ?? 1) is num
          ? (json['currentMonth'] ?? json['current_month'] ?? 1).toInt()
          : int.tryParse(json['currentMonth']?.toString() ?? '1') ?? 1,
      totalMembers: (json['totalMembers'] ?? json['total_members'] ?? 0) is num
          ? (json['totalMembers'] ?? json['total_members'] ?? 0).toInt()
          : int.tryParse(json['totalMembers']?.toString() ?? '0') ?? 0,
      status: json['status']?.toString() ?? 'active',
      nextBidDate: json['nextBidDate']?.toString(),
      organizerUpiId: json['organizerUpiId']?.toString(),
      organizerName: json['organizerName']?.toString(),
      inviteCode: code,
    );
  }
}
