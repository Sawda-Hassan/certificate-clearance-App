import 'package:clearance_app/socket_service.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../services/auth_service.dart';
import '../models/student_model.dart';

class AuthController extends GetxController {
  final AuthService _authService = AuthService();
  final box = GetStorage();

  Rxn<StudentModel> loggedInStudent = Rxn<StudentModel>();
  RxString token = ''.obs;

  String get studentId => loggedInStudent.value?.studentId ?? '';
  String get authToken => token.value;

  Future<bool> login(String studentId, String password) async {
    final result = await _authService.login(studentId, password);
    if (!result['success']) return false;

    final student = StudentModel.fromJson(result['student']);
    loggedInStudent.value = student;
    token.value = result['token'];

    // persist essentials
    box.write('token', result['token']);
    box.write('studentId', student.studentId);
    box.write('id', student.id);

    // ✅ persist groupId so sockets can rejoin across restarts
    final gid = student.groupId?.toString() ?? '';
    box.write('groupId', gid);

    // ✅ re-join all known rooms (mongo id, human id, group id)
    SocketService().joinFromStorage();

    // (optional) explicitly join group room right now
    if (gid.isNotEmpty) {
      SocketService().emit('joinRoom', gid);
    }

    // fetch full profile (refreshes any fields)
    await fetchProfile();

    // send FCM token to backend (using mongo _id)
    await _authService.sendFcmTokenToBackend(token.value, student.id);

    return true;
  }

  Future<void> loadFromStorage() async {
    final storedToken = box.read('token');
    final storedStudentId = box.read('studentId');

    if (storedToken != null && storedStudentId != null) {
      token.value = storedToken;

      // refresh profile (also writes id & groupId)
      await fetchProfile();

      // re-join after profile refresh
      SocketService().joinFromStorage();
    }
  }

  Future<void> fetchProfile() async {
    try {
      final result = await _authService.getProfile(token.value);
      if (result == null) return;

      final student = StudentModel.fromJson(result);
      loggedInStudent.value = student;

      // keep ids in storage fresh
      box.write('id', student.id);

      // ✅ also persist/refresh groupId on cold start or profile changes
      final gid = student.groupId?.toString() ?? '';
      box.write('groupId', gid);

      // ✅ re-join all rooms (covers reconnects)
      SocketService().joinFromStorage();

      // (optional) explicitly join group room
      if (gid.isNotEmpty) {
        SocketService().emit('joinRoom', gid);
      }
    } catch (e) {
      print('❌ Profile fetch failed: $e');
    }
  }

  void logout() {
    token.value = '';
    loggedInStudent.value = null;

    // clear all persisted fields
    box.remove('token');
    box.remove('studentId');
    box.remove('id');
    box.remove('groupId');
  }
}