import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../repositories/auth_repository.dart';
import '../repositories/locations_repository.dart';
import '../repositories/schedule_events_repository.dart';
import '../repositories/users_repository.dart';
import '../services/auth_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthRepository>(() => AuthRepository(), fenix: true);
    Get.lazyPut<LocationsRepository>(() => LocationsRepository(), fenix: true);
    Get.lazyPut<ScheduleEventsRepository>(
      () => ScheduleEventsRepository(),
      fenix: true,
    );
    Get.lazyPut<UsersRepository>(() => UsersRepository(), fenix: true);
    Get.lazyPut<AuthController>(
      () => AuthController(
        Get.find<AuthRepository>(),
        Get.find<AuthService>(),
      ),
      fenix: true,
    );
  }
}
