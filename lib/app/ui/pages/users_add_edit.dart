import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/user_item.dart';
import '../../repositories/users_repository.dart';
import '../../services/auth_service.dart';

class UsersAddEditForm extends StatefulWidget {
  const UsersAddEditForm({super.key});

  @override
  State<UsersAddEditForm> createState() => _UsersAddEditFormState();
}

class _UsersAddEditFormState extends State<UsersAddEditForm> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usersNameController = TextEditingController();

  UserItem? _editingUser;
  String _role = 'user';
  bool _isAppruved = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is UserItem) {
      _editingUser = args;
      _emailController.text = args.email;
      _passwordController.text = args.password;
      _usersNameController.text = args.usersName;
      _role = args.role.isNotEmpty ? args.role : 'user';
      _isAppruved = args.isAppruved;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usersNameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final usersName = _usersNameController.text.trim();

    if (!GetUtils.isEmail(email)) {
      _showError('Некорректный email');
      return;
    }
    if (password.length < 3) {
      _showError('Пароль должен быть не короче 3 символов');
      return;
    }
    if (usersName.length < 3) {
      _showError('Имя должно быть не короче 3 символов');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }

      final editingUser = _editingUser;
      if (editingUser != null) {
        await Get.find<UsersRepository>().updateUser(
          userId: editingUser.id,
          token: token,
          email: email,
          password: password,
          role: _role,
          usersName: usersName,
          isAppruved: _isAppruved,
        );
      } else {
        await Get.find<UsersRepository>().addUser(
          token: token,
          email: email,
          password: password,
          role: _role,
          usersName: usersName,
          isAppruved: _isAppruved,
        );
      }

      if (!mounted) return;
      Get.back(result: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ошибка сохранения: $error',
            style: TextStyle(fontSize: 24),
          ),
        ),
      );
    }
  }

  void _cancel() {
    if (_isSaving) return;
    Get.back(result: false);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, style: TextStyle(fontSize: 24))),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue,
        centerTitle: true,
        iconTheme: const IconThemeData(size: 36, color: Colors.white),
        title: const Text(
          'Users',
          style: TextStyle(fontSize: 36, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'email',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordController,
                  obscureText: false,
                  decoration: const InputDecoration(
                    labelText: 'пароль',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usersNameController,
                  decoration: const InputDecoration(
                    labelText: 'имя пользователя',
                    labelStyle: TextStyle(fontSize: 24),
                  ),
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(height: 16),
                const Text('роль', style: TextStyle(fontSize: 24)),
                RadioGroup<String>(
                  groupValue: _role,
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _role = value);
                  },
                  child: Row(
                    children: const [
                      Expanded(
                        child: RadioListTile<String>(
                          value: 'user',
                          title: Text('user', style: TextStyle(fontSize: 24)),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          value: 'admin',
                          title: Text('admin', style: TextStyle(fontSize: 24)),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 24, color: Colors.grey[400]),
                SwitchListTile(
                  title: const Text('одобрен', style: TextStyle(fontSize: 24)),
                  value: _isAppruved,
                  onChanged: (value) {
                    setState(() => _isAppruved = value);
                  },
                ),
                Divider(height: 24, color: Colors.grey[400]),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        IconButton(
                          onPressed: _isSaving ? null : _save,
                          icon: const Icon(Icons.save),
                          color: Colors.green,
                          iconSize: 36,
                        ),
                        const Text(
                          'сохранить',
                          style: TextStyle(color: Colors.green, fontSize: 24),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        IconButton(
                          onPressed: _isSaving ? null : _cancel,
                          icon: const Icon(Icons.close),
                          color: Colors.red,
                          iconSize: 36,
                        ),
                        const Text(
                          'отмена',
                          style: TextStyle(color: Colors.red, fontSize: 24),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
