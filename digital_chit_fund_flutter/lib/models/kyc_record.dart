class KycRecord {
  final String userId;
  final String userName;
  final String userEmail;
  final String userRole;
  final String status; // 'draft', 'pending', 'submitted', 'approved', 'rejected'
  final String? reviewNote;
  final String? itnNumber;
  final String? phone;
  final String? address;
  final Map<String, dynamic> documents;
  final String? submittedAt;
  final String? reviewedAt;
  final String? createdAt;

  KycRecord({
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.userRole,
    this.status = 'pending',
    this.reviewNote,
    this.itnNumber,
    this.phone,
    this.address,
    this.documents = const {},
    this.submittedAt,
    this.reviewedAt,
    this.createdAt,
  });

  bool get isApproved => status.toLowerCase() == 'approved';
  bool get isRejected => status.toLowerCase() == 'rejected';
  bool get isSubmitted =>
      status.toLowerCase() == 'submitted' || status.toLowerCase() == 'pending';

  factory KycRecord.fromJson(Map<String, dynamic> json) {
    final personal = json['personalDetails'] as Map<String, dynamic>? ?? {};
    final docs = json['documents'] as Map<String, dynamic>? ?? {};

    // Extract ITN (Identification Tax Number / ID number)
    String? itn = personal['itn']?.toString() ??
        personal['idNumber']?.toString() ??
        json['itnNumber']?.toString();

    if (itn == null || itn.isEmpty) {
      // Check documents for ID numbers
      for (final doc in docs.values) {
        if (doc is Map && doc['docNumber'] != null) {
          itn = doc['docNumber'].toString();
          break;
        }
      }
    }

    return KycRecord(
      userId: json['userId']?.toString() ?? '',
      userName: json['userName']?.toString() ??
          personal['fullName']?.toString() ??
          json['userEmail']?.toString().split('@').first ??
          'Member',
      userEmail: json['userEmail']?.toString() ?? '',
      userRole: json['userRole']?.toString() ?? 'member',
      status: json['status']?.toString() ?? 'submitted',
      reviewNote: json['reviewNote']?.toString(),
      itnNumber: itn,
      phone: personal['phone']?.toString() ?? json['phone']?.toString(),
      address: personal['address']?.toString(),
      documents: docs,
      submittedAt: json['submittedAt']?.toString() ?? json['updatedAt']?.toString(),
      reviewedAt: json['reviewedAt']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'userEmail': userEmail,
      'userRole': userRole,
      'status': status,
      'reviewNote': reviewNote,
      'personalDetails': {
        'itn': itnNumber,
        'fullName': userName,
        'phone': phone,
        'address': address,
      },
      'documents': documents,
      'submittedAt': submittedAt,
      'reviewedAt': reviewedAt,
      'createdAt': createdAt,
    };
  }
}
