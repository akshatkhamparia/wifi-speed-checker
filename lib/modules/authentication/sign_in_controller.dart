import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../services/auth_service.dart';

class SignInController extends GetxController {
  SignInController(this._auth);

  final AuthService _auth;

  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final submitting = false.obs;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? validateName(String? v) => (v == null || v.trim().length < 2) ? 'Enter your name' : null;

  String? validateEmail(String? v) =>
      (v == null || !_emailPattern.hasMatch(v.trim())) ? 'Enter a valid email address' : null;

  Future<void> submit() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    submitting.value = true;
    await _auth.signIn(name: nameController.text, email: emailController.text);
    submitting.value = false;
    Get.back<void>();
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    super.onClose();
  }
}
