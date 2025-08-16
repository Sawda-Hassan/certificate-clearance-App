import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../model/nameupload_model.dart';

class NameUploadService {
  // === Use your deployed backend ===
  final String baseUrl = 'https://automation-certificate.onrender.com';

  Future<bool> upload(NameUploadModel model) async {
    final uri = Uri.parse('$baseUrl/api/students/upload-correction-doc');
    final request = http.MultipartRequest('POST', uri);

    request.fields['studentId'] = model.studentId;
    request.fields['requestedName'] = model.requestedName;

    request.files.add(
      http.MultipartFile.fromBytes(
        'document',
        model.fileBytes,
        filename: model.documentName,
        contentType: MediaType('application', 'pdf'),
      ),
    );

    try {
      final response = await request.send();
      // Optional: final body = await response.stream.bytesToString();
      return response.statusCode == 200;
    } catch (e) {
      // print('❌ Upload exception: $e');
      return false;
    }
  }
}
