import '../models/user_model.dart';
import 'api_service.dart';

class AuthService {
 static Future<UserModel> login(
  String identifier,
  String password,
) async {
  final data = await ApiService.login(identifier, password);
    if (data['access_token'] == null) {
      throw Exception(data['detail'] ?? 'Login failed');
    }

    return UserModel.fromJson(data);
  }

  static Future<Map<String, dynamic>> register(
    Map<String, dynamic> userData,
  ) async {
    return await ApiService.register(userData);
  }
}