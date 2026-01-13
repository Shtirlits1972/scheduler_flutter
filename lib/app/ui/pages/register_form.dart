import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../routes/app_routes.dart';

class RegisterForm extends StatefulWidget {
  const RegisterForm({super.key});

  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usersNameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usersNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(
          size: 36,
          color: Colors.white,
        ),
        title: const Text(
          'Регистрация',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _usersNameController,
                decoration: const InputDecoration(
                  labelText: 'Имя пользователя',
                  labelStyle: TextStyle(fontSize: 24),
                ),
                style: const TextStyle(fontSize: 24),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите имя';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  labelStyle: TextStyle(fontSize: 24),
                ),
                style: const TextStyle(fontSize: 24),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Введите email';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Пароль',
                  labelStyle: TextStyle(fontSize: 24),
                ),
                style: const TextStyle(fontSize: 24),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Введите пароль';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Obx(() {
                return ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.blue,
                    disabledForegroundColor: Colors.white,
                  ),
                  onPressed: authController.isLoading.value
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;
                          try {
                            await authController.register(
                              email: _emailController.text.trim(),
                              password: _passwordController.text,
                              usersName: _usersNameController.text.trim(),
                            );
                          } catch (e) {
                            Get.snackbar('Ошибка', e.toString());
                          }
                        },
                  child: authController.isLoading.value
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Зарегистрироваться',
                          style: TextStyle(fontSize: 36),
                        ),
                );
              }),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Get.offNamed(AppRoutes.login),
                child: const Text(
                  'Уже есть аккаунт? Войти',
                  style: TextStyle(fontSize: 24),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
