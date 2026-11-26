class MemberModel {
  final String id;
  final String mandalId;
  final String userId;
  final String name;
  final String phoneNumber;
  final int unitsCount; // e.g. 5 names
  final String role; // 'ADMIN', 'MEMBER'
  final double activeLoanPrincipal;
  final double totalContributed;
  final String? upiId;

  const MemberModel({
    required this.id,
    required this.mandalId,
    required this.userId,
    required this.name,
    required this.phoneNumber,
    required this.unitsCount,
    required this.role,
    this.activeLoanPrincipal = 0.0,
    this.totalContributed = 0.0,
    this.upiId,
  });

  bool get isAdmin => role == 'ADMIN';

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    return MemberModel(
      id: json['id'] as String,
      mandalId: json['mandalId'] as String,
      userId: json['userId'] as String,
      name: json['name'] as String,
      phoneNumber: json['phoneNumber'] as String,
      unitsCount: json['unitsCount'] as int? ?? 1,
      role: json['role'] as String? ?? 'MEMBER',
      activeLoanPrincipal: (json['activeLoanPrincipal'] as num?)?.toDouble() ?? 0.0,
      totalContributed: (json['totalContributed'] as num?)?.toDouble() ?? 0.0,
      upiId: json['upiId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mandalId': mandalId,
        'userId': userId,
        'name': name,
        'phoneNumber': phoneNumber,
        'unitsCount': unitsCount,
        'role': role,
        'activeLoanPrincipal': activeLoanPrincipal,
        'totalContributed': totalContributed,
        'upiId': upiId,
      };

  MemberModel copyWith({
    int? unitsCount,
    String? role,
    double? activeLoanPrincipal,
    double? totalContributed,
  }) {
    return MemberModel(
      id: id,
      mandalId: mandalId,
      userId: userId,
      name: name,
      phoneNumber: phoneNumber,
      unitsCount: unitsCount ?? this.unitsCount,
      role: role ?? this.role,
      activeLoanPrincipal: activeLoanPrincipal ?? this.activeLoanPrincipal,
      totalContributed: totalContributed ?? this.totalContributed,
      upiId: upiId,
    );
  }
}
