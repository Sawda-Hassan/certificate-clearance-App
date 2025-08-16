// services/clearance_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class ClearanceService {
  static const String _baseUrl =
      'https://automation-certificate.onrender.com/api/clearance';

  /// Fetches the first clearance section that is not yet approved.
  /// Returns the section name (e.g., 'library') or `null` if all are approved or on error.
  static Future<String?> getCurrentClearanceStatus(String studentId) async {
    final Uri url = Uri.parse('$_baseUrl/$studentId');

    try {
      final http.Response res = await http.get(url);

      if (res.statusCode != 200) return null;

      final Map<String, dynamic> data = jsonDecode(res.body);

      const sections = ['faculty', 'library', 'lab', 'finance', 'examination'];

      for (final section in sections) {
        final sectionData = data[section];
        if (sectionData is Map && sectionData['status'] != 'Approved') {
          return section;
        }
      }
    } catch (e) {
      // Optionally log the error
      // debugPrint('Error fetching clearance status: $e');
    }

    return null;
  }
}
