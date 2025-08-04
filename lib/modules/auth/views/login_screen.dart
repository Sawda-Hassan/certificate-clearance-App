import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../controllers/auth_controller.dart';
import 'package:clearance_app/modules/welcomeScreen/views/studentWelcomescreen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _obscurePassword = true;
  final _formKey = GlobalKey<FormState>();
  final TextEditingController idController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Get.find<AuthController>();
    final success = await auth.login(
      idController.text.trim(),
      passwordController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      Get.off(() => StudentWelcomeScreen(
            studentName: auth.loggedInStudent.value?.fullName ?? '',
            gender: auth.loggedInStudent.value?.gender ?? 'male',
          ));
    } else {
      Get.dialog(
        Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.r)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 1, 27, 77),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20.r),
                    topRight: Radius.circular(20.r),
                  ),
                ),
                child: Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 24.r,
                    child: Icon(Icons.close, color: const Color.fromARGB(255, 61, 82, 196), size: 28.w),
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 16.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(20.r),
                    bottomRight: Radius.circular(20.r),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      "Oops...",
                      style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      "Username or Password is Incorrect!",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14.sp, color: Colors.black87),
                    ),
                    SizedBox(height: 20.h),
                    SizedBox(
                      width: 100.w,
                      height: 40.h,
                      child: ElevatedButton(
                        onPressed: () => Get.back(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(255, 2, 50, 88),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30.r),
                          ),
                          elevation: 4,
                        ),
                        child: Text("Okay", style: TextStyle(color: Colors.white, fontSize: 14.sp)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  void _showContactSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.symmetric(vertical: 20.h, horizontal: 16.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Select Contact",
                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                )
              ],
            ),
            SizedBox(height: 12.h),
            _buildContactItem("Medicine and Health Science"),
            _buildContactItem("Computer and IT"),
            _buildContactItem("Engineering"),
            _buildContactItem("Economics and Business Management"),
          ],
        ),
      ),
    );
  }

  Widget _buildContactItem(String label) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 6.h),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: ListTile(
        leading: FaIcon(FontAwesomeIcons.whatsapp, color: Colors.green, size: 20.w),
        title: Text(label, style: TextStyle(fontSize: 14.sp)),
        onTap: () {
          Get.back();
          if (label.toLowerCase().contains("computer")) {
            _launchWhatsApp(
              "+252619240677",
              "Assalamu alaykum! I'm interested in Computer and IT.",
            );
          } else {
            Get.snackbar("Contact", "You selected: $label", snackPosition: SnackPosition.BOTTOM);
          }
        },
      ),
    );
  }

  void _launchWhatsApp(String phoneNumber, String message) async {
    final encodedMessage = Uri.encodeComponent(message);
    final url = "https://wa.me/${phoneNumber.replaceAll("+", "")}?text=$encodedMessage";
    try {
      final Uri uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch $url');
      }
    } catch (e) {
      Get.snackbar("Error", "WhatsApp not available: ${e.toString()}", snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: SingleChildScrollView(
            padding: EdgeInsets.only(
              left: 30.w,
              right: 30.w,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20.h,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  SizedBox(height: 40.h),
                  Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF1F2A66),
                        width: 5.w,
                      ),
                    ),
                    child: Icon(Icons.school_outlined, size: 50.w, color: const Color(0xFF1F2A66)),
                  ),
                  SizedBox(height: 43.h),
                  Text(
                    "Welcome To Certificate Clearance App",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "Please login to continue",
                    style: TextStyle(fontSize: 13.sp, color: const Color.fromARGB(255, 37, 25, 25)),
                  ),
                  SizedBox(height: 32.h),
                  // ID Field
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: TextFormField(
                      controller: idController,
                      keyboardType: TextInputType.text,
                      decoration: InputDecoration(
                        hintText: "ID",
                        hintStyle: TextStyle(fontSize: 14.sp),
                        prefixIcon: Icon(Icons.person_outline, size: 20.w),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
                      ),
                      style: TextStyle(fontSize: 14.sp),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Please enter your ID";
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 18.h),
                  // Password Field
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: TextFormField(
                      controller: passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        hintText: "Password",
                        hintStyle: TextStyle(fontSize: 14.sp),
                        prefixIcon: Icon(Icons.lock_outline, size: 20.w),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off, size: 20.w),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 18.h),
                      ),
                      style: TextStyle(fontSize: 14.sp),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "Please enter your password";
                        }
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: GestureDetector(
                      onTap: () => _showContactSheet(context),
                      child: Text(
                        "Don't have an account?",
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: Colors.grey,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 30.h),
                  Container(
                    width: 255.w,
                    height: 50.h,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.r),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1B2A58), Color(0xFF2E3F73)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          offset: Offset(0, 4.h),
                          blurRadius: 8.r,
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30.r),
                        ),
                      ),
                      child: Text(
                        'LOG IN',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15.sp,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 20.h),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}