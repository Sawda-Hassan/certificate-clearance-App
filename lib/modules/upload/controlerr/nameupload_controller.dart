import 'dart:io';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart';
import 'package:mime/mime.dart';

class NameUploadController extends GetxController {
  // Form state
  final RxString requestedName = ''.obs;
  final RxString selectedFileName = ''.obs;
  final Rx<File?> selectedFile = Rx<File?>(null);
  final RxBool isConfirmed = false.obs;
  final RxBool isLoading = false.obs;
  final RxString currentName = ''.obs;

  // Inline errors
  final RxString fileError = ''.obs;
  final RxString nameError = ''.obs; // <- NEW: for name validation feedback

  bool get _hasDifferentName =>
      requestedName.value.trim().isNotEmpty &&
      requestedName.value.trim() != currentName.value.trim();

  bool get isPdfSelected {
    final f = selectedFile.value;
    if (f == null) return false;
    final path = f.path.toLowerCase();
    final extOk = path.endsWith('.pdf');
    final mimeType = lookupMimeType(path);
    final mimeOk = mimeType == 'application/pdf';
    return extOk && mimeOk;
  }

  // Keep "form valid" focused on structural checks.
  // Name rules are enforced via nameError in submit path.
  bool get isFormStructurallyValid =>
      _hasDifferentName && isPdfSelected && isConfirmed.value;

  /// Validate name and set error message (call on submit and optionally on change)
  void validateName() {
    final name = requestedName.value.trim();

    if (name.isEmpty) {
      nameError.value = 'Please enter your name';
    } else if (name == currentName.value.trim()) {
      nameError.value = 'Please enter a name different from your current name';
    } else if (RegExp(r'\d').hasMatch(name)) {
      nameError.value = 'Name cannot contain numbers';
    } else {
      nameError.value = '';
    }
  }

  /// Pick **PDF only**
  Future<void> pickFile() async {
    fileError.value = '';
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );

    if (result == null || result.files.single.path == null) {
      return; // user canceled
    }

    final path = result.files.single.path!;
    final file = File(path);

    // Validate extension + MIME
    final extOk = path.toLowerCase().endsWith('.pdf');
    final mimeType = lookupMimeType(path);
    final mimeOk = mimeType == 'application/pdf';

    if (!extOk || !mimeOk) {
      selectedFile.value = null;
      selectedFileName.value = '';
      fileError.value =
          '❗ Only PDF files are allowed. Please upload your document in PDF format.';
      return;
    }

    selectedFile.value = file;
    selectedFileName.value = result.files.single.name;
    fileError.value = '';
  }

  /// Upload to server (PDF-only)
  Future<void> submit(String studentId) async {
    // Always validate name right before submit
    validateName();

    // Structural form checks (file, confirm, different from current)
    if (!isFormStructurallyValid) return;

    // Block submit if name has validation errors (e.g., contains numbers)
    if (nameError.value.isNotEmpty) return;

    isLoading.value = true;
    final uri =
        Uri.parse("http://10.0.2.2:5000/api/students/upload-correction-doc");
    final filePath = selectedFile.value!.path;

    // Defensive check: ensure PDF again right before upload
    if (!filePath.toLowerCase().endsWith('.pdf')) {
      fileError.value =
          '❗ Only PDF files are allowed. Please upload your document in PDF format.';
      isLoading.value = false;
      return;
    }

    try {
      final request = http.MultipartRequest('POST', uri)
        ..fields['studentId'] = studentId
        ..fields['requestedName'] = requestedName.value.trim()
        ..files.add(
          await http.MultipartFile.fromPath(
            'document',
            filePath,
            filename: basename(filePath),
            contentType: MediaType('application', 'pdf'),
          ),
        );

      final response = await request.send();
      final responseBody = await http.Response.fromStream(response);

      if (response.statusCode == 200) {
        Get.back(); // close page (you also show success dialog in the view)
      } else {
        // print("❌ Failed: ${response.statusCode} | ${responseBody.body}");
      }
    } catch (e) {
      // print('🚨 Exception: $e');
    } finally {
      isLoading.value = false;
    }
  }
}
