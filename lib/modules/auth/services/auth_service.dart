import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_messaging/firebase_messaging.dart';

class AuthService {
  // Use the SAME host as your sockets/web app:
  // final String baseUrl = 'http://10.47.126.142:5000/api/students';
  final String baseUrl = 'https://automation-certificate.onrender.com/api/students';


  Future<Map<String, dynamic>> login(String studentId, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'studentId': studentId, 'password': password}),
    );

    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body);
    } catch (_) {
      // Helpful error when the response isn’t JSON
      throw Exception(
          'Non-JSON response (${res.statusCode}): ${res.body.substring(0, 200)}');
    }

    if (res.statusCode == 200) {
      return {
        'success': true,
        'student': body['student'],
        'token': body['token']
      };
    } else {
      return {'success': false, 'message': body['message'] ?? 'Login failed'};
    }
  }

  Future<void> sendFcmTokenToBackend(String token, String studentId) async {
    final fcmToken = await FirebaseMessaging.instance.getToken();
    if (fcmToken == null) return;

    final res = await http.post(
      Uri.parse('$baseUrl/fcm-token/$studentId'), // stays under /api/students
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json'
      },
      body: jsonEncode({'token': fcmToken}),
    );
    if (res.statusCode == 200) {
      print('✅ FCM token saved successfully');
    } else {
      print('❌ Failed to save FCM token: ${res.body}');
    }
  }

  Future<Map<String, dynamic>?> getProfile(String token) async {
    final res = await http.get(
      Uri.parse('$baseUrl/me'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      print('❌ Profile fetch failed: ${res.body}');
      return null;
    }
  }
}
