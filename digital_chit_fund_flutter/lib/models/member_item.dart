class MemberItem {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? phone;

  MemberItem({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
  });

  factory MemberItem.fromJson(Map<String, dynamic> json) {
    return MemberItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['email']?.toString().split('@').first ?? 'Member',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'member',
      phone: json['phone']?.toString(),
    );
  }
}
