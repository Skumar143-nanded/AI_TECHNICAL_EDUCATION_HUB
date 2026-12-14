
import 'api_service.dart';

class BranchService {
  static Future<List<Map<String, dynamic>>> getBranches({
    required String token,
  }) async {
    final response = await ApiService.getData(
      '/branches/',
      token: token,
    );

    if (response is List) {
      return response.map((branch) {
        return Map<String, dynamic>.from(branch);
      }).toList();
    }

    throw Exception('Invalid branches response');
  }
}
