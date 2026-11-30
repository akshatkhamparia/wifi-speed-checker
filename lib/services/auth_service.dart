import 'package:get/get.dart';

import '../data/models/user.dart';

/// Authentication state.
///
/// DEMO IMPLEMENTATION: sign-in only stores the entered name/email in memory.
/// No account is created and nothing leaves the device. Replace with Firebase
/// Authentication + backend token verification (blueprint Phase 7).
class AuthService extends GetxService {
  final user = Rxn<AppUser>();

  bool get isSignedIn => user.value != null;

  Future<void> signIn({required String name, required String email}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    user.value = AppUser(id: 'demo-${email.hashCode.abs()}', name: name.trim(), email: email.trim());
  }

  void signOut() => user.value = null;
}
