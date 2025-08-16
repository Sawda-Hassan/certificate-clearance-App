import 'dart:async';
import 'package:get/get.dart';
import '../service/examination_service.dart';
import '../../../socket_service.dart';

class ExaminationController extends GetxController {
  // observables
  final isLoading = true.obs;
  final status = ''.obs;
  final remarks = ''.obs;
  final failedCourses = <String>[].obs;

  // polling
  Timer? _poller;
  Duration _interval = const Duration(seconds: 5);
  bool _inFlight = false;
  String? _lastChangeToken;

  @override
  void onInit() {
    super.onInit();

    // socket listeners (instant refresh)
    SocketService().on('examStatusChanged', _handleExamStatusChanged);
    SocketService().on('course:updated', _handleCourseUpdate);

    // initial load with spinner
    fetchExaminationStatus(silent: false);

    // start background polling (silent)
    _startPolling();
  }

  @override
  void onClose() {
    _stopPolling();
    SocketService().off('examStatusChanged', _handleExamStatusChanged);
    SocketService().off('course:updated', _handleCourseUpdate);
    super.onClose();
  }

  // Called when course record is updated in backend
  void _handleCourseUpdate(dynamic data) {
    // debug logs optional
    // final studentId = data?['studentId'];
    // final message = data?['message'] ?? '';
    // print('[SOCKET] 📚 Course Updated: $studentId → $message');
    fetchExaminationStatus(silent: true);
  }

  // Called when exam approval/rejection is emitted via socket
  void _handleExamStatusChanged(dynamic data) {
    // final newStatus = data?['status'];
    // print('[SOCKET] 🎓 Exam status update: $newStatus');
    fetchExaminationStatus(silent: true);
  }

  /// Fetch from API; silent:true means no spinner and suitable for polling
  Future<void> fetchExaminationStatus({bool silent = true}) async {
    if (_inFlight) return;
    _inFlight = true;

    if (!silent) isLoading.value = true;
    try {
      final data = await ExaminationService.getExaminationStatus();

      // Normalize fields from service
      final List<String> serverFailed = data?.failedCourses
              ?.map((e) => e.toString())
              .toList()
              .cast<String>() ??
          <String>[];
      final List<String> sortedFailed = List<String>.from(serverFailed)
        ..replaceRange(
            0, serverFailed.length, serverFailed.map((e) => e.trim()).toList())
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      final bool canProceed = data?.canProceed == true && sortedFailed.isEmpty;
      final String newStatus = sortedFailed.isNotEmpty
          ? 'Rejected'
          : (canProceed ? 'Approved' : 'Pending');

      final String newRemarks = sortedFailed.isNotEmpty
          ? 'You are not eligible for certificate collection. You failed ${sortedFailed.join(", ")}.'
          : (data?.message ?? '');

      // Build stable change token
      final token = [
        newStatus,
        newRemarks,
        sortedFailed.join(','),
      ].join('|');

      final changed = token != _lastChangeToken;
      _lastChangeToken = token;

      if (changed) {
        failedCourses.value = sortedFailed;
        status.value = newStatus;
        remarks.value = newRemarks;
      }
    } catch (e) {
      // Optional: log/backoff
      // print('❌ Exception in ExaminationController: $e');
      failedCourses.clear();
      status.value = 'Pending';
      remarks.value = '';
    } finally {
      if (!silent) isLoading.value = false;
      _inFlight = false;
    }
  }

void _startPolling() {
  _poller?.cancel();
  fetchExaminationStatus(silent: true); // kick once silently
  _poller = Timer.periodic(_interval, (timer) {
    fetchExaminationStatus(silent: true);
  });
}

  void _stopPolling() {
    _poller?.cancel();
    _poller = null;
  }
}
