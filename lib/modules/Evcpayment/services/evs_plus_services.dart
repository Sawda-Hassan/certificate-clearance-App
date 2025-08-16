import 'dart:convert';
import 'package:http/http.dart' as http;

class EvsPlusServices {
  static const String _baseUrl =
      'https://automation-certificate.onrender.com/api/finance/pay';

  /// Handles WaafiPay payment for graduation fees.
  Future<Map<String, dynamic>> payByWaafiPay({
    required String studentId,
    required String phone,
    required double amount,
  }) async {
    final Uri url = Uri.parse(_baseUrl);

    final Map<String, dynamic> payload = {
      'studentId': studentId,
      'phone': phone,
      'amount': amount,
      'description': 'Graduation Fee Payment',
    };

    final http.Response response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } else {
      throw Exception(
        'Payment failed [${response.statusCode}]: ${response.body}',
      );
    }
  }
}
