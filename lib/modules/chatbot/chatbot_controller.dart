import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import './chat_message_model.dart';
import './chatbot_service.dart';
import '../../socket_service.dart';
import './chatbot_badge_controller.dart';

class ChatbotController extends GetxController {
  final departments =
      ['general', 'faculty', 'library', 'lab', 'finance', 'exam_office'].obs;
  final currentDepartment = 'general'.obs;

  final allMessages = <ChatMessage>[].obs;
  final currentMessages = <ChatMessage>[].obs;

  final isBotTyping = false.obs;
  final isUserTyping = false.obs;

  final textController = TextEditingController();
  final scrollController = ScrollController();
  final ChatbotService _service = ChatbotService();

  @override
  // void onInit() {
  //   super.onInit();
  //   SocketService().joinFromStorage();

  //   // ✅ Fetch initial messages
  //   fetchMessages();

  //   final box = GetStorage();
  //   final studentId = box.read('id'); // make sure it's 'id' not 'studentId'

  //   if (studentId == null) {
  //     print('❌ No studentId found in GetStorage');
  //     return;
  //   }

  //   // ✅ Listen to newMessage first
  //   SocketService().waitUntilConnectedAndListen('newMessage', handleNewMessage);
  //   print('📱 Listening to newMessage event...');

  //   // ✅ Clear badge
  //   Future.microtask(() {
  //     if (Get.isRegistered<ChatbotBadgeController>()) {
  //       Get.find<ChatbotBadgeController>().clear();
  //     }
  //   });
  // }
  @override
  void onInit() {
    super.onInit();

    SocketService().waitUntilConnectedAndListen('newMessage', handleNewMessage);
    SocketService().joinFromStorage();

    // 🔐 also join the single room explicitly so the server definitely sees it
    final mongoId = (GetStorage().read('id') ?? '').toString();
    if (mongoId.isNotEmpty) {
      SocketService().emit('joinRoom', mongoId);
    }

    fetchMessages();

    Future.microtask(() {
      if (Get.isRegistered<ChatbotBadgeController>()) {
        Get.find<ChatbotBadgeController>().clear();
      }
    });
  }

  void switchDepartment(String dept) {
    currentDepartment.value = dept;
    updateCurrentMessages();
    Future.delayed(const Duration(milliseconds: 100), scrollToBottom);
  }

  void updateCurrentMessages() {
    final filtered = allMessages
        .where((m) => m.department == currentDepartment.value)
        .toList();
    currentMessages
        .assignAll(filtered); // <- instead of currentMessages.value = ...
    print('📊 Updated currentMessages: ${currentMessages.length}');
  }

  void handleNewMessage(dynamic data) {
    try {
      final newMessage = ChatMessage.fromJson(data);
      print(
          '📨 Socket: ${newMessage.message} | Dept: ${newMessage.department} | From: ${newMessage.senderType}');

      final alreadyExists = allMessages.any((m) => m.id == newMessage.id);
      if (!alreadyExists) {
        allMessages.add(newMessage);
        allMessages.refresh();
        updateCurrentMessages();
        Future.delayed(const Duration(milliseconds: 100), scrollToBottom);

        final normalizedDept =
            newMessage.department.toLowerCase().replaceAll(" ", "_");
        if (normalizedDept != currentDepartment.value &&
            departments.contains(normalizedDept)) {
          currentDepartment.value = normalizedDept;
        }
      } else {
        print('🔁 Message already exists, skipped.');
      }
    } catch (e) {
      print('❌ Error in handleNewMessage: $e');
    }
  }

  void sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final department = currentDepartment.value;
    final localTempId = DateTime.now().microsecondsSinceEpoch.toString();

    // 1) Optimistic add
    final String senderMongoId = (GetStorage().read('id') ?? '').toString();
    final optimistic = ChatMessage(
      id: localTempId,
      senderId: senderMongoId,
      senderType: 'student',
      message: text,
      department: department,
      receiverId: null,
      isRead: false,
      timestamp: DateTime.now().toIso8601String(),
    );

    allMessages.add(optimistic);
    allMessages.refresh();
    updateCurrentMessages();
    scrollToBottom();

    textController.clear();
    isUserTyping.value = true;

    try {
      final response =
          await _service.sendRawMessage(text, department: department);
      if (response == null) return;

      ChatMessage? confirmedStudentMsg;
      ChatMessage? botMsg;

      // The API returns either { studentMessage, botResponse } or a single message object
      if (response is Map && response.containsKey('studentMessage')) {
        confirmedStudentMsg = ChatMessage.fromJson(response['studentMessage']);
        if (response['botResponse'] != null) {
          botMsg = ChatMessage.fromJson(response['botResponse']);
        }
      } else if (response is Map && response.containsKey('_id')) {
        confirmedStudentMsg = ChatMessage.fromJson(response);
      }

      // 2) Replace/remove optimistic and avoid dupes
      if (confirmedStudentMsg != null) {
        // Remove the optimistic bubble by temp id
        final tempIdx = allMessages.indexWhere((m) => m.id == localTempId);
        if (tempIdx != -1) {
          allMessages.removeAt(tempIdx);
        }

        // If the socket echo has already added the confirmed message, don't add again
        final hasConfirmed =
            allMessages.any((m) => m.id == confirmedStudentMsg!.id);
        if (!hasConfirmed) {
          allMessages.add(confirmedStudentMsg);
        }

        allMessages.refresh();
        updateCurrentMessages();
      }

      // 3) Append bot reply if any (but guard against socket duplicate)
      if (botMsg != null) {
        final hasBot = allMessages.any((m) => m.id == botMsg!.id);
        if (!hasBot) {
          isBotTyping.value = true;
          await Future.delayed(const Duration(milliseconds: 300));
          allMessages.add(botMsg);
          allMessages.refresh();
          updateCurrentMessages();
          isBotTyping.value = false;
        }
      }

      scrollToBottom();
    } catch (e) {
      print('❌ Error sending message: $e');
    } finally {
      isUserTyping.value = false;
    }
  }

  void goBackToGeneral() {
    sendMessage("resolved");
  }

  void scrollToBottom() {
    if (!scrollController.hasClients) return;
    final offset = scrollController.position.maxScrollExtent;
    scrollController.animateTo(
      offset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void fetchMessages() async {
    print('📥 Fetching messages...');
    final messages = await _service.getMessages();
    allMessages.clear();
    allMessages.addAll(messages);
    allMessages.refresh();
    updateCurrentMessages();
    print('✅ Loaded ${messages.length} messages');

    // Optional: log breakdown by dept
    final countsByDept = {
      for (var dept in departments)
        dept: messages.where((m) => m.department == dept).length
    };
    print('📊 Messages by dept: $countsByDept');
    scrollToBottom();
  }

  @override
  void onClose() {
    SocketService().off('newMessage', handleNewMessage);
    textController.dispose();
    scrollController.dispose();
    super.onClose();
  }
}
