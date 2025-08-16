import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:get_storage/get_storage.dart';

class NameCorrectionService {
  static const String baseUrl = 'https://automation-certificate.onrender.com';

  /// Returns true ONLY when backend says the student can re-upload
  /// (i.e., current status is "Rejected").
  static Future<bool> canReupload() async {
    final box = GetStorage();
    final studentId = box.read('studentId'); // human-readable (e.g., CS2407…)
    final token = box.read('token');

    if (studentId == null || token == null) return false;

    final url = Uri.parse(
      '$baseUrl/api/students/name-correction/can-reupload/$studentId',
    );

    try {
      final res = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        return data['canReupload'] == true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
