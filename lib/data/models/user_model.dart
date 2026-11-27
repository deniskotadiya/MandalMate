class UserModel {
  final String id;
  final String email;
  final String name;
  final String phoneNumber;

  const UserModel({
    required this.id,
    this.email = '',
    required this.name,
    this.phoneNumber = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      name: json['name'] as String? ?? 'Member',
      phoneNumber: json['phoneNumber'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': name,
        'phoneNumber': phoneNumber,
      };
}
