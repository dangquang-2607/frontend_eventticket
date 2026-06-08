import 'package:get/get.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/events/screens/event_list_screen.dart';
import '../../features/home/screens/main_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/profile/screens/change_email_screen.dart';
import '../../features/profile/screens/change_password_screen.dart';
import '../../features/admin/screens/user_management_screen.dart';
import '../../features/admin/screens/ticket_management_screen.dart';
import '../../features/admin/screens/revenue_report_screen.dart';
import '../../features/admin/screens/coupon_management_screen.dart';
import '../../features/events/screens/all_events_screen.dart';
import '../../features/events/screens/event_create_screen.dart';
import '../../features/events/controllers/event_controller.dart';
import '../bindings/event_binding.dart';
import 'auth_middleware.dart';

class AppRoutes {
  static const login = '/login';
  static const home = '/home';
  static const events = '/events';
  static const eventCreate = '/event-create';
  static const profile = '/profile';
  static const register = '/register';
  static const changeEmail = '/change-email';
  static const changePassword = '/change-password';
  static const userManagement = '/user-management';
  static const ticketManagement = '/ticket-management';
  static const revenueReport = '/revenue-report';
  static const couponManagement = '/coupon-management';
  static const allEvents = '/all-events';
}

class AppPages {
  static final pages = [
    // --- Public routes (không cần đăng nhập) ---
    GetPage(name: AppRoutes.login, page: () => const LoginScreen()),
    GetPage(name: AppRoutes.register, page: () => const RegisterScreen()),

    // --- Protected routes (yêu cầu đăng nhập) ---
    GetPage(
      name: AppRoutes.home,
      page: () => const MainScreen(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.events,
      page: () => const EventListScreen(),
      binding: EventBinding(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.eventCreate,
      page: () => const EventCreateScreen(),
      binding: BindingsBuilder(() { Get.put(EventController()); }),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileScreen(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.changeEmail,
      page: () => const ChangeEmailScreen(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.changePassword,
      page: () => const ChangePasswordScreen(),
      middlewares: [AuthMiddleware()],
    ),

    GetPage(
      name: AppRoutes.allEvents,
      page: () => const AllEventsScreen(),
      binding: EventBinding(),
      middlewares: [AuthMiddleware()],
    ),

    // --- Admin routes (yêu cầu đăng nhập + role Organizer) ---
    GetPage(
      name: AppRoutes.userManagement,
      page: () => const UserManagementScreen(),
      middlewares: [AuthMiddleware(), RoleMiddleware()],
    ),
    GetPage(
      name: AppRoutes.ticketManagement,
      page: () => const TicketManagementScreen(),
      middlewares: [AuthMiddleware(), RoleMiddleware()],
    ),
    GetPage(
      name: AppRoutes.revenueReport,
      page: () => const RevenueReportScreen(),
      middlewares: [AuthMiddleware(), RoleMiddleware()],
    ),
    GetPage(
      name: AppRoutes.couponManagement,
      page: () => const CouponManagementScreen(),
      middlewares: [AuthMiddleware(), RoleMiddleware()],
    ),
  ];
}
