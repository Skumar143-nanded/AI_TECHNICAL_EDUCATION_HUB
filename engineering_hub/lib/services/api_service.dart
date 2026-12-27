
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import '../core/config/app_config.dart';

class ApiService {
  static const String baseUrl = AppConfig.apiBaseUrl;

  static Map<String, String> _headers(String? token) {
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty)
        'Authorization': 'Bearer $token',
    };
  }

  static dynamic _handleResponse(http.Response response) {
    final dynamic data = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : null;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    String message = 'Something went wrong';

    if (data is Map) {
      message = (data['detail'] ?? data['message'] ?? message).toString();
    }

    throw Exception(message);
  }

 // LOGIN - EMAIL OR MOBILE NUMBER
static Future<Map<String, dynamic>> login(
  String identifier,
  String password,
) async {
  final response = await http.post(
    Uri.parse('$baseUrl/auth/login'),
    headers: _headers(null),
    body: jsonEncode({
      'identifier': identifier.trim(),
      'password': password,
    }),
  );

  final data = _handleResponse(response);
  return Map<String, dynamic>.from(data);
}

  // REGISTER
  static Future<Map<String, dynamic>> register(
    Map<String, dynamic> data,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: _headers(null),
      body: jsonEncode(data),
    );

    final result = _handleResponse(response);
    return Map<String, dynamic>.from(result);
  }

  // GET API
  static Future<dynamic> getData(
    String endpoint, {
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers(token),
    );

    return _handleResponse(response);
  }

  // POST API
  static Future<dynamic> postData(
    String endpoint,
    Map<String, dynamic> data, {
    required String token,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers(token),
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

  // PUT API
  static Future<dynamic> putData(
    String endpoint,
    Map<String, dynamic> data, {
    required String token,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers(token),
      body: jsonEncode(data),
    );

    return _handleResponse(response);
  }

  // DELETE API
  static Future<dynamic> deleteData(
    String endpoint, {
    required String token,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers(token),
    );

    return _handleResponse(response);
  }

  // AUTHENTICATED PDF DOWNLOAD
  static Future<Uint8List> downloadPdf(
    String fileUrl, {
    required String token,
  }) async {
    final uri = Uri.parse(fileUrl);

    if (uri.pathSegments.length != 3 ||
        uri.pathSegments[0] != 'uploads' ||
        uri.pathSegments[1] != 'files' ||
        !uri.pathSegments[2].endsWith('.pdf')) {
      throw Exception('Invalid PDF URL');
    }

    final response = await http.get(
      Uri.parse('$baseUrl${uri.path}'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'PDF download failed: HTTP ${response.statusCode}',
      );
    }

    final contentType = response.headers['content-type'] ?? '';

    if (!contentType.contains('application/pdf') ||
        response.bodyBytes.length < 5 ||
        String.fromCharCodes(response.bodyBytes.take(5)) != '%PDF-') {
      throw Exception('Server did not return a valid PDF');
    }

    return response.bodyBytes;
  }

  // PDF UPLOAD API
  static Future<Map<String, dynamic>> uploadPdf(
    PlatformFile file, {
    required String token,
  }) async {
    final fileBytes = await file.readAsBytes();
    final fileSize = await file.length();

    if (fileSize == null || fileSize > 10 * 1024 * 1024) {
      throw Exception('PDF size must be less than 10 MB');
    }

    if (fileBytes.isEmpty) {
      throw Exception('Selected PDF is empty');
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/uploads/pdf'),
    );

    if (token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: file.name,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final result = _handleResponse(response);
    return Map<String, dynamic>.from(result);
  }
}
