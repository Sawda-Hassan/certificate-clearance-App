import 'dart:convert';
import 'package:http/http.dart' as http;
import '../model/clearance_step.dart';

class ClearanceService {
  static const String baseUrl = 'https://automation-certificate.onrender.com/api/clearance';

  static Future<List<ClearanceStep>> getClearanceSteps(String studentId) async {
    final url = Uri.parse('$baseUrl/$studentId');
    print('📡 Fetching from: $url');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body);
      final List steps = jsonData['clearanceSteps'];
      return steps.map((e) => ClearanceStep.fromJson(e)).toList();
    } else {
      print('❌ Backend Error: ${response.statusCode}');
      print('❌ Response Body: ${response.body}');
      throw Exception('Failed to load clearance steps');
    }
  }

  static Future<NameCorrectionResponse> getNameCorrectionStatus(String studentId) async {
    final url = Uri.parse('https://automation-certificate.onrender.com/api/student/$studentId/name-correction-status');
    print('📡 Fetching from: $url');

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body);
      return NameCorrectionResponse.fromJson(jsonData);
    } else {
      print('❌ Backend Error: ${response.statusCode}');
      throw Exception('Failed to load name correction status');
    }
  }
}

class NameCorrectionResponse {
  final String status;

  NameCorrectionResponse({required this.status});

  factory NameCorrectionResponse.fromJson(Map<String, dynamic> json) {
    return NameCorrectionResponse(status: json['status']);
  }
}
