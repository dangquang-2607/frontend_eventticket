import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'package:event_ticket_app/features/shared/global_controllers/favorite_controller.dart';
import 'package:event_ticket_app/features/shared/global_controllers/user_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();

  // Khởi tạo FavoriteController - GetX
  Get.put<FavoriteController>(FavoriteController(), permanent: true);

  // Khởi tạo UserController - GetX (quản lý thông tin người dùng)
  Get.put<UserController>(UserController(), permanent: true);

  runApp(const EventTicketApp());
}

class EventTicketApp extends StatelessWidget {
  const EventTicketApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Event Ticket App',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.login,
      getPages: AppPages.pages,
      theme: AppTheme.lightTheme,
    );
  }
}
