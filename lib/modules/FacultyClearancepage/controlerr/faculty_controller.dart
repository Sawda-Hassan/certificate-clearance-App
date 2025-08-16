import 'dart:async';
import 'package:get/get.dart';
import '../service/faculty_service.dart';
import '../model/faculty_models.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../../socket_service.dart';

class FacultyController extends GetxController {
  final _svc = FacultyService();

  final isLoading = false.obs;
  final status = ''.obs;
  final rejectionReason = ''.obs;
  final steps = <ClearanceStep>[].obs;
  final message = ''.obs;

  String? groupId;

  Timer? _poller;
  Duration _interval = const Duration(seconds: 5);
  bool _inFlight = false;
  String? _lastChangeToken;

  @override
  void onInit() {
    super.onInit();
    final auth = Get.find<AuthController>();
    groupId = auth.loggedInStudent.value?.groupId;
    print('📥 Student groupId: $groupId');
    SocketService().on('facultyStatusChanged', _handleFacultyStatusChanged);
    loadStatus(silent: false);
    _startPolling();
  }

  @override
  void onClose() {
    _stopPolling();
    SocketService().off('facultyStatusChanged', _handleFacultyStatusChanged);
    super.onClose();
  }

  void _handleFacultyStatusChanged(dynamic data) {
    print('📡 facultyStatusChanged received: $data');
    if (data is Map && (groupId == null || data['groupId'] == groupId)) {
      final s = data['status']?.toString() ?? '';
      final r = data['rejectionReason']?.toString() ?? '';
      if (s.isNotEmpty) status.value = s;
      if (r.isNotEmpty) rejectionReason.value = r;
      steps.assignAll(buildSteps(status.value));
    }
    loadStatus(silent: true);
  }

  Future<void> loadStatus({bool silent = true}) async {
    if (_inFlight) return;
    _inFlight = true;

    if (!silent) isLoading.value = true;
    try {
      final result = await _svc.fetchFacultyStatus();

      final token = [
        (result['status'] ?? '').toString(),
        (result['rejectionReason'] ?? '').toString(),
        (result['updatedAt'] ?? result['clearedAt'] ?? '').toString(),
      ].join('|');

      final changed = token != _lastChangeToken;
      _lastChangeToken = token;

      if (changed) {
        status.value = result['status'] ?? '';
        rejectionReason.value = result['rejectionReason'] ?? '';
        steps.assignAll(buildSteps(status.value));

        message.value = status.value.isEmpty || status.value == 'NotStarted'
            ? 'No faculty clearance started yet'
            : status.value == 'Error'
                ? 'Failed to fetch faculty clearance status'
                : '';
        print('📊 Fetched status: ${status.value}, reason: ${rejectionReason.value}');
      }
    } catch (e) {
      print('❌ Error loading faculty status: $e');
      status.value = '';
      rejectionReason.value = '';
      message.value = 'Failed to fetch faculty status';
    } finally {
      if (!silent) isLoading.value = false;
      _inFlight = false;
      print('✅ Faculty status load complete');
    }
  }

  void _startPolling() {
    _poller?.cancel();
    loadStatus(silent: true);
    _poller = Timer.periodic(_interval, (timer) {
      loadStatus(silent: true);
    });
  }

  void _stopPolling() {
    _poller?.cancel();
    _poller = null;
  }

  List<ClearanceStep> buildSteps(String stat) {
    return [
      ClearanceStep(
        'Faculty',
        (stat == 'Approved')
            ? StepState.approved
            : (stat == 'Rejected' || stat == 'Incomplete')
                ? StepState.rejected
                : StepState.pending,
      ),
      ClearanceStep('Library', StepState.pending),
      ClearanceStep('Lab', StepState.pending),
      ClearanceStep('Finance', StepState.pending),
      ClearanceStep('Examination', StepState.pending),
    ];
  }

  int get approvedCount => steps.where((s) => s.state == StepState.approved).length;
  double get percent => steps.isEmpty ? 0 : approvedCount / steps.length;
  bool get allApproved => percent == 1.0;

  Future<void> startClearance() async {
    try {
      isLoading.value = true;
      print('🚀 Starting faculty clearance...');
      await _svc.startClearance();
      print('✅ Faculty clearance triggered. Now reloading status...');
      await loadStatus(silent: false);
    } catch (e) {
      print('❌ Error during startClearance(): $e');
    } finally {
      isLoading.value = false;
      print('✅ startClearance done');
    }
  }

  Future<Map<String, dynamic>> getMyGroupFaculty() async {
    try {
      final result = await _svc.getMyGroupFaculty();
      print('📘 getMyGroupFaculty result: $result');
      return result;
    } catch (e) {
      print('❌ Error in getMyGroupFaculty controller: $e');
      return {'ok': false, 'message': 'Unable to fetch faculty group'};
    }
  }
}
