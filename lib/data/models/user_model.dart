class UserModel {
  final String id;
  final String phoneNumber;
  final String name;
  final String? upiId;

  const UserModel({
    required this.id,
    required this.phoneNumber,
    required this.name,
    this.upiId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      phoneNumber: json['phoneNumber'] as String,
      name: json['name'] as String,
      upiId: json['upiId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phoneNumber': phoneNumber,
        'name': name,
        'upiId': upiId,
      };
}
