import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'bindings/initial_binding.dart';
import 'constants/colors.dart';
import 'firebase_options.dart';
import 'api/firebase_api.dart';
import 'routes/app_pages.dart';
import 'socket_service.dart';

import 'modules/auth/controllers/auth_controller.dart';
import 'modules/welcomeScreen/views/studentwelcomescreen.dart';
import 'modules/auth/views/login_screen.dart';
import 'package:clearance_app/modules/home/views/onboarding_screen.dart';

// 🔔 Local notifications instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase and local storage
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await GetStorage.init();

  // 📦 Check onboarding flag
  final box = GetStorage();
  final bool seenOnboarding = box.read('seenOnboarding') == true;

  // 🔑 Register a SINGLE permanent AuthController and hydrate from storage
  final auth = Get.put(AuthController(), permanent: true);
  await auth.loadFromStorage();

  // 🟢 Determine login state
  final bool isLoggedIn = auth.loggedInStudent.value != null;

  // 🏠 Decide the first screen ONCE
  final Widget initialHome = !seenOnboarding
      ? const OnboardingScreen()
      : (isLoggedIn && auth.loggedInStudent.value != null)
          ? StudentWelcomeScreen(
              studentName: auth.loggedInStudent.value!.fullName,
              gender: auth.loggedInStudent.value!.gender,
            )
          : const LoginScreen();

  // 🚀 Launch app
  runApp(ClearanceApp(initialHome: initialHome));

  // ⏳ Continue background setup
  unawaited(_postBootInit());
}

Future<void> _postBootInit() async {
  try {
    // 🔹 FCM background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 🔹 Local notifications setup
    await _setupNotificationChannel();
    await _initLocalNotifications();

    // 🔹 Request notification permission if needed
    if (await Permission.notification.isDenied) {
      unawaited(Permission.notification.request());
    }

    // 🔹 FCM initialization
    await FirebaseApi()
        .intiNotifications()
        .timeout(const Duration(seconds: 6), onTimeout: () => null);

    // 🔹 Cold start push tap
    final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMsg != null) _routeFromMessage(initialMsg);

    // 🔹 Foreground push tap
    FirebaseMessaging.onMessageOpenedApp.listen(_routeFromMessage);

    // 🔹 Initialize socket (single instance)
    if (!Get.isRegistered<SocketService>()) {
      Get.put(SocketService(), permanent: true);
    }
  } catch (e) {
    debugPrint('Startup init error: $e');
  }
}

void _routeFromMessage(RemoteMessage msg) {
  final route = msg.data['route'] ?? '/notifications';
  if (Get.currentRoute != route) {
    
    Get.toNamed(route, arguments: msg.data);
  }
}

Future<void> _setupNotificationChannel() async {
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

Future<void> _initLocalNotifications() async {
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidSettings);
  await flutterLocalNotificationsPlugin.initialize(initSettings);
}

class ClearanceApp extends StatelessWidget {
  final Widget initialHome;
  const ClearanceApp({super.key, required this.initialHome});

  @override
  Widget build(BuildContext context) {
    // IMPORTANT: do NOT fetch AuthController here for initial-home logic
    return ScreenUtilInit(
      designSize: const Size(393, 851),
      builder: (_, __) => GetMaterialApp(
        title: 'Certificate Clearance',
        debugShowCheckedModeBanner: false,
        initialBinding: InitialBinding(),
        home: initialHome, // use the precomputed home
        getPages: AppPages.pages,
        theme: ThemeData(
          scaffoldBackgroundColor: AppColors.background,
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSwatch().copyWith(
            primary: AppColors.primary,
            secondary: AppColors.secondary,
          ),
        ),
      ),
    );
  }
}
