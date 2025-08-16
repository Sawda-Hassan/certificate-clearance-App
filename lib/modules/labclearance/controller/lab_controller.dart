import 'dart:async';
import 'package:get/get.dart';
import '../service/LabService.dart';
import '../../../socket_service.dart';
import '../model/lab_model.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

class LabController extends GetxController {
  final _svc = LabService();

  final isLoading = false.obs;
  final status = ''.obs;
  final issues = ''.obs;
  final expectedItems = <String>[].obs;
  final returnedItems = <String>[].obs;

  LabModel? lab;
  IO.Socket? socket;
  String? groupId;

  Timer? _poller;
  Duration _interval = const Duration(seconds: 5);
  String? _lastChangeToken;
  bool _inFlight = false;

  @override
  void onInit() {
    super.onInit();
    loadStatus(silent: false);
    _startPolling();
    SocketService().on('labStatusChanged', _handleLabStatusChanged);
  }

  @override
  void onClose() {
    _stopPolling();
    socket?.disconnect();
    SocketService().off('labStatusChanged', _handleLabStatusChanged);
    super.onClose();
  }

  void connectSocket(String groupIdParam) {
    groupId = groupIdParam;
    socket?.disconnect();

    socket = IO.io('https://automation-certificate.onrender.com', <String, dynamic>{
      'transports': ['websocket'],
      'path': '/socket.io',
      'autoConnect': false,
    });

    socket!.connect();

    socket!.on('labStatusChanged', (data) {
      if (data is Map && data['groupId'] == groupId) {
        status.value = data['status'] ?? '';
        issues.value = data['issues'] ?? '';
        expectedItems.value = List<String>.from(data['expectedItems'] ?? []);
        returnedItems.value = List<String>.from(data['returnedItems'] ?? []);
      }
    });
  }

  void _handleLabStatusChanged(dynamic data) {
    if (data is Map<String, dynamic>) {
      final s = data['status']?.toString() ?? '';
      final i = data['issues']?.toString() ?? '';
      if (s.isNotEmpty) status.value = s;
      if (i.isNotEmpty) issues.value = i;
    }
    loadStatus(silent: true);
  }

  Future<void> loadStatus({bool silent = true}) async {
    if (_inFlight) return;
    _inFlight = true;

    if (!silent) isLoading.value = true;
    try {
      final res = await _svc.fetchLabStatus();

      final List<String> returned = (res['returnedItems'] is List)
          ? List<String>.from(res['returnedItems'])
              .map((e) => e.toString().trim().toLowerCase())
              .toList()
          : <String>[];
      returned.sort();

      final token = [
        (res['status'] ?? '').toString(),
        (res['issues'] ?? '').toString(),
        returned.join(','),
        (res['clearedAt'] ?? res['updatedAt'] ?? '').toString(),
      ].join('|');

      final changed = token != _lastChangeToken;
      _lastChangeToken = token;

      if (changed) {
        if (res['status'] == 'Approved' ||
            res['status'] == 'Pending' ||
            res['status'] == 'Rejected' ||
            res['status'] == 'Incomplete') {
          lab = LabModel.fromJson(res);
          expectedItems.value = lab?.expectedItems ?? [];
          returnedItems.value = lab?.returnedItems ?? [];
        }
        status.value = res['status'] ?? '';
        issues.value = res['issues'] ?? '';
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
