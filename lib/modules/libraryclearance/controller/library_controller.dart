import 'dart:async';
import 'package:get/get.dart';
import '../service/LibraryService.dart';
import '../../../socket_service.dart';
import '../model/library_model.dart';
import '../../auth/controllers/auth_controller.dart';

class LibraryController extends GetxController {
  final _svc = LibraryService();

  final isLoading = false.obs;
  final status = ''.obs;
  final remarks = ''.obs;

  LibraryModel? library;

  Timer? _poller;
  Duration _interval = const Duration(seconds: 5);
  bool _inFlight = false;
  String? _lastChangeToken;

  @override
  void onInit() {
    super.onInit();
    _joinGroupRoom();
    SocketService().on('libraryStatusChanged', _handleLibraryStatusChanged);
    SocketService().on('lab:new-eligible', _handleEligible);
    loadStatus(silent: false);
    _startPolling();
  }

  @override
  void onClose() {
    _stopPolling();
    SocketService().off('libraryStatusChanged', _handleLibraryStatusChanged);
    SocketService().off('lab:new-eligible', _handleEligible);
    super.onClose();
  }

  void _joinGroupRoom() {
    final student = Get.find<AuthController>().loggedInStudent.value;
    final groupId = student?.groupId?.toString();
    if (groupId != null && groupId.isNotEmpty) {
      print('[SOCKET] 🚀 Joining groupId room: $groupId');
      SocketService().emit('joinRoom', groupId);
    } else {
      print('[SOCKET] ⚠ No groupId available yet');
    }
  }

  void _handleLibraryStatusChanged(dynamic data) {
    print('[SOCKET] libraryStatusChanged => $data');
    if (data is Map<String, dynamic>) {
      final s = data['status']?.toString() ?? '';
      final r = data['remarks']?.toString() ?? '';
      if (s.isNotEmpty) status.value = s;
      if (r.isNotEmpty) remarks.value = r;
    }
    loadStatus(silent: true);
  }

  void _handleEligible(dynamic data) {
    print('[SOCKET] 🎯 Received lab:new-eligible → Reloading status...');
    loadStatus(silent: true);
  }

  Future<void> loadStatus({bool silent = true}) async {
    if (_inFlight) return;
    _inFlight = true;

    if (!silent) isLoading.value = true;
    try {
      final res = await _svc.fetchLibraryStatus();
      final token = [
        (res['status'] ?? '').toString(),
        (res['remarks'] ?? '').toString(),
        (res['updatedAt'] ?? res['clearedAt'] ?? '').toString(),
      ].join('|');

      final changed = token != _lastChangeToken;
      _lastChangeToken = token;

      if (changed) {
        if (res['status'] == 'Approved' ||
            res['status'] == 'Pending' ||
            res['status'] == 'Rejected' ||
            res['status'] == 'Incomplete') {
          library = LibraryModel.fromJson(res);
        }
        status.value = res['status'] ?? '';
        remarks.value = res['remarks'] ?? '';
      }
    } catch (_) {
    } finally {
      if (!silent) isLoading.value = false;
      _inFlight = false;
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
}
