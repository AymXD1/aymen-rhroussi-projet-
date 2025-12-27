import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  // For Windows/Localhost. If Android Emulator, use 'http://10.0.2.2:8000'
  static const String baseUrl = 'http://127.0.0.1:8000'; 

  Future<Map<String, dynamic>> predictDisease(List<String> symptoms) async {
    final url = Uri.parse('$baseUrl/predict');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'symptoms': symptoms}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to predict disease: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error connecting to AI service: $e');
    }
  }

  // Deprecated: Old prototype method
  Future<Map<String, dynamic>> getTreatmentRecommendation(String diseaseName) async {
    final url = Uri.parse('$baseUrl/recommend');
    
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'disease_name': diseaseName}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return {'error': 'Not found'};
      }
    } catch (e) {
      return {'error': e.toString()};
    }
  }
}
