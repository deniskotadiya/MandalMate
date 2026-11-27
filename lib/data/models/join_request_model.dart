import 'mandal_model.dart';

class JoinRequestModel {
  final String id;
  final String mandalId;
  final String mandalName;
  final String userId;
  final String userName;
  final String userEmail;
  final int unitsCount;
  final String status; // 'PENDING', 'ACCEPTED', 'REJECTED'
  final String createdAt;
  final String? message;

  const JoinRequestModel({
    required this.id,
    required this.mandalId,
    required this.mandalName,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.unitsCount,
    required this.status,
    required this.createdAt,
    this.message,
  });

  bool get isPending => status == 'PENDING';
  bool get isAccepted => status == 'ACCEPTED';
  bool get isRejected => status == 'REJECTED';

  factory JoinRequestModel.fromJson(Map<String, dynamic> json) {
    return JoinRequestModel(
      id: json['id'] as String? ?? '',
      mandalId: json['mandalId'] as String? ?? '',
      mandalName: json['mandalName'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? 'Member',
      userEmail: json['userEmail'] as String? ?? '',
      unitsCount: json['unitsCount'] as int? ?? 1,
      status: json['status'] as String? ?? 'PENDING',
      createdAt: json['createdAt'] as String? ?? '',
      message: json['message'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'mandalId': mandalId,
        'mandalName': mandalName,
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'unitsCount': unitsCount,
        'status': status,
        'createdAt': createdAt,
        if (message != null) 'message': message,
      };
}

class JoinMandalResult {
  final String status; // 'PENDING' | 'ALREADY_MEMBER' | 'ALREADY_REQUESTED' | 'ACCEPTED'
  final String message;
  final JoinRequestModel? request;
  final MandalModel? mandal;

  const JoinMandalResult({
    required this.status,
    required this.message,
    this.request,
    this.mandal,
  });

  bool get isPending => status == 'PENDING';
  bool get isAlreadyMember => status == 'ALREADY_MEMBER';
  bool get isAlreadyRequested => status == 'ALREADY_REQUESTED';
}
