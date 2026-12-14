
class UserModel {
  final int? id;
  final String name;
  final String email;
  final String role;
  final String? token;

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.role,
    this.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    // Backend response मधील nested user object
    final Map<String, dynamic> userData =
        json['user'] is Map
            ? Map<String, dynamic>.from(json['user'])
            : json;

    return UserModel(
      id: userData['id'] as int?,
      name: (userData['full_name'] ??
              userData['name'] ??
              '')
          .toString(),
      email: (userData['email'] ?? '').toString(),
      role: (userData['role'] ?? 'student')
          .toString()
          .trim()
          .toLowerCase(),
      token: (json['access_token'] ??
              userData['access_token'] ??
              userData['token'])
          ?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'full_name': name,
      'email': email,
      'role': role,
      'access_token': token,
    };
  }
}
