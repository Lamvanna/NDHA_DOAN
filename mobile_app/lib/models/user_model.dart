class UserModel {
  final int id;
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String role;
  final String? token;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.avatarUrl,
    required this.role,
    this.token,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String? token}) {
    DateTime? parsedCreatedAt;
    if (json['created_at'] is String) {
      parsedCreatedAt = DateTime.tryParse(json['created_at'] as String);
    }

    return UserModel(
      id: json['id'] ?? json['user_id'] ?? 0,
      fullName: json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'],
      avatarUrl: json['avatar_url'],
      role: json['role'] ?? 'user',
      token: token ?? json['access_token'],
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phone,
      'avatar_url': avatarUrl,
      'role': role,
      if (token != null) 'access_token': token,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}
