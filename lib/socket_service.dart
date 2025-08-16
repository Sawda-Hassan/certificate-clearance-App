import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:get_storage/get_storage.dart';

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;

  late IO.Socket socket;

  SocketService._internal() {
    const baseUrl = 'https://automation-certificate.onrender.com';
    // const baseUrl = 'http://10.47.126.142:5000'; // ✅ same as web

    socket = IO.io(
      baseUrl,
      <String, dynamic>{
        'transports': ['websocket'],
        'path': '/socket.io',
        'autoConnect': true,
        'reconnection': true,
        'reconnectionAttempts': 20,
        'reconnectionDelay': 500,
        'timeout': 15000,
      },
    );

    socket.onConnect((_) {
      print('[SOCKET] ✅ Connected!');
      joinFromStorage(); // re-join every connect
    });

    socket.onConnectError((err) => print('[SOCKET] ❌ Connect Error: $err'));
    socket.onError((err) => print('[SOCKET] ❌ General Error: $err'));
    socket.onDisconnect((_) => print('[SOCKET] 🔌 Disconnected!'));

    // Debug while testing:
    // socket.onAny((event, data) => print('[SOCKET DEBUG] $event → $data'));

    socket.connect();
  }

  /// Join exactly ONE stable room: the student's Mongo _id.
  void joinFromStorage() {
    final box = GetStorage();
    final mongoId = box.read('id')?.toString(); // MUST be Mongo _id

    // 🔴 IMPORTANT: Only join the mongoId room (server emits to this)
    final rooms = [mongoId].where((id) => id != null && id.isNotEmpty).toList();

    void doJoin() {
      if (rooms.isNotEmpty) {
        emit('joinRooms', rooms);
        print('[SOCKET] 📌 Joined rooms: $rooms');
      } else {
        print('[SOCKET] ⚠ No room to join (missing Mongo _id in storage)');
      }
    }

    if (socket.connected) {
      doJoin();
    } else {
      socket.on('connect', (_) => doJoin()); // use 'connect' event; no once()
    }
  }

  /// Register listener (ensure only one handler per event).
  void waitUntilConnectedAndListen(
      String event, void Function(dynamic) handler) {
    on(event, handler); // attach now (handlers survive reconnects)
    if (!socket.connected) socket.connect();
  }

  void on(String event, void Function(dynamic) handler) {
    // ✅ remove ALL previous handlers for this event to avoid duplicates
    socket.off(event);
    socket.on(event, handler);
    print('[SOCKET] 🟢 Registered listener for $event');
  }

  void off(String event, [void Function(dynamic)? handler]) {
    if (handler != null) {
      socket.off(event, handler);
    } else {
      socket.off(event);
    }
  }

  void emit(String event, dynamic data) {
    print('[SOCKET] 🚀 Emitting $event with data: $data');
    socket.emit(event, data);
  }

  void disconnect() {
    print('[SOCKET] 🔌 Manually disconnecting socket');
    socket.disconnect();
  }
}
