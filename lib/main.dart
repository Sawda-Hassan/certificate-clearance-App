import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

// App Imports
import 'bindings/initial_binding.dart';
import 'constants/colors.dart';
import 'firebase_options.dart';
import 'api/firebase_api.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'socket_service.dart';

// Controllers & Screens
import './modules/welcomeScreen/views/studentwelcomescreen.dart';
import 'modules/auth/controllers/auth_controller.dart';
import './modules/auth/views/login_screen.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// 🔁 Background FCM handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("📩 [Background] Notification: ${message.notification?.title}");
}

/// 📡 Setup Android notification channel
Future<void> setupNotificationChannel() async {
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Used for important notifications',
    importance: Importance.high,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);
}

/// 🔧 Initialize local notifications
Future<void> initializeLocalNotifications() async {
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);

  await flutterLocalNotificationsPlugin.initialize(initSettings);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // ✅ Notifications
  await setupNotificationChannel();
  await initializeLocalNotifications();

  // ✅ Request permission
  if (await Permission.notification.isDenied) {
    await Permission.notification.request();
  }

  // ✅ FCM Notifications
  await FirebaseApi().intiNotifications();

  // ✅ Storage
  await GetStorage.init();

  // ✅ AuthController
  final authController = Get.put(AuthController());
  await authController.loadFromStorage(); // load token + profile

  // ✅ Socket
  Get.put(SocketService());

  runApp(ClearanceApp(isLoggedIn: authController.loggedInStudent.value != null));
}

class ClearanceApp extends StatelessWidget {
  final bool isLoggedIn;

  const ClearanceApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    final student = Get.find<AuthController>().loggedInStudent.value;

    return GetMaterialApp(
      title: 'Certificate Clearance',
      debugShowCheckedModeBanner: false,
      initialBinding: InitialBinding(),
      home: isLoggedIn && student != null
          ? StudentWelcomeScreen(
              studentName: student.fullName,
              gender: student.gender,
            )
          : const LoginScreen(),
      getPages: AppPages.pages,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSwatch().copyWith(
          primary: AppColors.primary,
          secondary: AppColors.secondary,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      unknownRoute: GetPage(
        name: '/not-found',
        page: () => Scaffold(
          appBar: AppBar(title: const Text('Page Not Found')),
          body: const Center(child: Text('🚫 404 - Route not found')),
        ),
      ),
    );
  }
}
