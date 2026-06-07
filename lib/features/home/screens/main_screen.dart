import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import '../../../core/constants/app_colors.dart';
import 'package:event_ticket_app/features/shared/global_controllers/user_controller.dart';
import 'home_screen.dart';
import 'favorite_events_screen.dart';
import '../../profile/screens/my_tickets_screen.dart';
import '../../profile/screens/profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final box = GetStorage();

  late final String userRole;
  late final UserController _userCtrl;

  @override
  void initState() {
    super.initState();
    userRole = box.read("role") ?? "User";
    _userCtrl = Get.find<UserController>();

    // Tải profile lần đầu khi MainScreen khởi tạo
    _userCtrl.loadProfile();

    // Lắng nghe lifecycle để refresh khi app quay lại foreground
    // (VD: user mở link xác nhận email trên trình duyệt rồi quay lại app)
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Khi app resume từ background → reload profile để lấy email mới nhất
    if (state == AppLifecycleState.resumed) {
      _userCtrl.loadProfile();
    }
  }

  // Xử lý khi chọn tab
  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);

    // Mỗi khi chuyển sang tab Profile (index 3), reload dữ liệu từ API
    // để đảm bảo email và thông tin luôn là mới nhất từ DB
    if (index == 3) {
      _userCtrl.loadProfile();
    }
  }

  // Screens for User role bottom nav
  final List<Widget> _userScreens = const [
    HomeScreen(),
    FavoriteEventsScreen(),
    MyTicketsScreen(showBackButton: false),
    ProfileScreen(showBackButton: false),
  ];

  @override
  Widget build(BuildContext context) {
    // Organizer: hiển thị HomeScreen trực tiếp, không có bottom nav
    if (userRole.toLowerCase() == "organizer") {
      return const HomeScreen();
    }

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _userScreens),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowDark.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabTapped,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: "Trang chủ",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border_rounded),
              activeIcon: Icon(Icons.favorite_rounded),
              label: "Sự kiện yêu thích",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.mail_outline_rounded),
              activeIcon: Icon(Icons.mail_rounded),
              label: "Vé của tôi",
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_circle_outlined),
              activeIcon: Icon(Icons.account_circle_rounded),
              label: "Tài khoản",
            ),
          ],
        ),
      ),
    );
  }
}
