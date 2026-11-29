import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // change this to your Hugging Face URL when deployed
  static const String baseUrl = 'http://127.0.0.1:8000';

  static Future<Map<String, dynamic>> analyzeUrl(String url) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'url': url}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Connection failed: $e');
    }
  }
}
