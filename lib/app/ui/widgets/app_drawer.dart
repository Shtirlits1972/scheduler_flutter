import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../routes/app_routes.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = Get.find<AuthController>();

    Future<void> goTo(String route) async {
      Navigator.of(context).pop();
      if (Get.currentRoute != route) {
        Get.offNamed(route);
      }
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.blue),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                'Меню',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.event),
            title: const Text('Scheduler'),
            onTap: () => goTo(AppRoutes.scheduler),
          ),
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Users'),
            onTap: () => goTo(AppRoutes.users),
          ),
          ListTile(
            leading: const Icon(Icons.place),
            title: const Text('Location'),
            onTap: () => goTo(AppRoutes.location),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Выйти'),
            onTap: () async {
              Navigator.of(context).pop();
              await authController.logout();
            },
          ),
        ],
      ),
    );
  }
}
