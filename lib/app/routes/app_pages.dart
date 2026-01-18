import 'package:get/get.dart';

import '../ui/pages/location_add_edit.dart';
import '../ui/pages/location_form.dart';
import '../ui/pages/login_form.dart';
import '../ui/pages/register_form.dart';
import '../ui/pages/scheduler_add_edit.dart';
import '../ui/pages/scheduler_form.dart';
import '../ui/pages/users_add_edit.dart';
import '../ui/pages/users_form.dart';
import 'app_routes.dart';
import 'auth_middleware.dart';

class AppPages {
  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginForm(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterForm(),
    ),
    GetPage(
      name: AppRoutes.scheduler,
      page: () => const SchedulerForm(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.schedulerAddEdit,
      page: () => const SchedulerAddEditForm(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.users,
      page: () => const UsersForm(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.usersAddEdit,
      page: () => const UsersAddEditForm(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.locationAddEdit,
      page: () => const LocationAddEditForm(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.location,
      page: () => const LocationForm(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
