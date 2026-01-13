import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../models/user_item.dart';
import '../../repositories/users_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../widgets/app_drawer.dart';

class UsersForm extends StatefulWidget {
  const UsersForm({super.key});

  @override
  State<UsersForm> createState() => _UsersFormState();
}

class _UsersFormState extends State<UsersForm> {
  final List<UserItem> _users = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final users = await _loadUsers();
      if (!mounted) return;
      setState(() {
        _users
          ..clear()
          ..addAll(users);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<List<UserItem>> _loadUsers() async {
    final authService = Get.find<AuthService>();
    final token = authService.token.value;
    if (token == null || token.isEmpty) {
      throw Exception('Токен не найден. Выполните вход заново.');
    }
    return Get.find<UsersRepository>().fetchUsers(token: token);
  }

  Future<void> _openUserEditor({UserItem? user}) async {
    final result = await Get.toNamed(AppRoutes.usersAddEdit, arguments: user);
    if (!mounted) return;
    if (result == true) {
      _fetchUsers();
    }
  }

  Future<bool> _confirmDelete(UserItem user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Внимание!', style: TextStyle(fontSize: 30)),
        content: const Text('Хотите удалить?', style: TextStyle(fontSize: 24)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Нет', style: TextStyle(fontSize: 24)),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Да', style: TextStyle(fontSize: 24)),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return false;
    }

    try {
      final authService = Get.find<AuthService>();
      final token = authService.token.value;
      if (token == null || token.isEmpty) {
        throw Exception('Токен не найден. Выполните вход заново.');
      }
      await Get.find<UsersRepository>().deleteUser(
        userId: user.id,
        token: token,
      );
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления пользователя: $error')),
        );
      }
      return false;
    }
  }

  void _removeUser(UserItem user) {
    setState(() {
      _users.removeWhere((item) => item.id == user.id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'пользователь ${user.usersName} удалён',
          style: TextStyle(fontSize: 24),
        ),
      ),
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
        actions: [
          IconButton(
            onPressed: () async {
              await _openUserEditor();
            },
            icon: const Icon(
              Icons.add_circle_outlined,
              size: 36,
              color: Colors.white,
            ),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text('Ошибка загрузки пользователей: $_errorMessage'))
          : _users.isEmpty
          ? const Center(child: Text('Пользователи не найдены'))
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    itemCount: _users.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final user = _users[index];
                      final isApproved = user.isAppruved;

                      return Dismissible(
                        key: ValueKey(user.id),
                        direction: DismissDirection.startToEnd,
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        confirmDismiss: (_) => _confirmDelete(user),
                        onDismissed: (_) => _removeUser(user),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onLongPress: () => _openUserEditor(user: user),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue,
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                ),
                              ),
                            ),
                            title: Text(
                              user.usersName.isNotEmpty ? user.usersName : '-',
                              style: const TextStyle(fontSize: 24),
                            ),
                            subtitle: Text(
                              'роль: ${user.role}',
                              style: const TextStyle(fontSize: 24),
                            ),
                            trailing: Icon(
                              isApproved ? Icons.check_circle : Icons.close,
                              color: isApproved ? Colors.green : Colors.red,
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  12,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'email - ${user.email.isNotEmpty ? user.email : '-'}',
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'пароль - ${user.password.isNotEmpty ? user.password : '-'}',
                                      style: const TextStyle(fontSize: 24),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
