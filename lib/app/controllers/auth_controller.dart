import 'package:get/get.dart';

import '../repositories/auth_repository.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';

class AuthController extends GetxController {
  AuthController(this._authRepository, this._authService);

  final AuthRepository _authRepository;
  final AuthService _authService;

  final RxBool isLoading = false.obs;

  Future<void> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    try {
      final token = await _authRepository.login(email: email, password: password);
      await _authService.setToken(token);
      Get.offAllNamed(AppRoutes.scheduler);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String usersName,
  }) async {
    isLoading.value = true;
    try {
      final token = await _authRepository.register(
        email: email,
        password: password,
        usersName: usersName,
      );
      await _authService.setToken(token);
      Get.offAllNamed(AppRoutes.scheduler);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _authService.logout();
    Get.offAllNamed(AppRoutes.login);
  }
}

