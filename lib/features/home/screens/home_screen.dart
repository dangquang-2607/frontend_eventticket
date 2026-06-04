import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/routes/app_routes.dart';
import '../../../data/services/event_service.dart';
import '../../../data/models/event_model.dart';
import '../../../data/controllers/favorite_controller.dart';
import '../../profile/screens/profile_screen.dart';
import '../../events/screens/event_detail_screen.dart';
import '../../events/screens/all_events_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final box = GetStorage();
  String userName = "";
  String userRole = "";
  List<Event> events = [];
  List<Event> filteredEvents = [];
  bool isLoading = true;
  final TextEditingController searchController = TextEditingController();

  // PageController and Timer for Auto-scrolling Featured Banner
  late PageController _pageController;
  int _currentPage = 0;
  Timer? _carouselTimer;

  // FavoriteController - GetX
  late FavoriteController favoriteController;

  String selectedCategory = "Tất cả";
  final List<String> categories = [
    "Tất cả",
    "Nhạc hội",
    "Công nghệ",
    "Hội thảo",
  ];

  @override
  void initState() {
    super.initState();
    favoriteController = Get.find<FavoriteController>();
    _pageController = PageController(initialPage: 0, viewportFraction: 1.0);
    userName = box.read("userName") ?? "Người dùng";
    userRole = box.read("role") ?? "User";
    searchController.addListener(_applyFiltersAndSearch);
    fetchEvents();
  }

  @override
  void dispose() {
    _carouselTimer?.cancel();
    _pageController.dispose();
    searchController.dispose();
    super.dispose();
  }

  void _startAutoPlay(int length) {
    _carouselTimer?.cancel();
    if (length <= 1) return;
    _currentPage = 0;
    _carouselTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_pageController.hasClients) {
        _currentPage = (_currentPage + 1) % length;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  String _formatViDate(DateTime dt) {
    final weekdays = {
      DateTime.monday: "T.Hai",
      DateTime.tuesday: "T.Ba",
      DateTime.wednesday: "T.Tư",
      DateTime.thursday: "T.Năm",
      DateTime.friday: "T.Sáu",
      DateTime.saturday: "T.Bảy",
      DateTime.sunday: "CN",
    };
    final wd = weekdays[dt.weekday] ?? "";
    return "$wd, ${dt.day} Tháng ${dt.month}, ${dt.year}";
  }

  /// Xử lý thêm/xóa sự kiện vào danh sách yêu thích
  Future<void> _handleFavoriteToggle(Event event) async {
    if (!mounted) return;

    final eventId = event.id!;
    final wasFavorite = favoriteController.isFavorite(eventId);

    try {
      // Gọi controller để toggle favorite
      final success = await favoriteController.toggleFavorite(event);

      if (!mounted) return;

      if (!success) {
        Get.snackbar(
          "Thất bại",
          "Không thể cập nhật danh sách yêu thích. Vui lòng thử lại.",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      } else {
        final actionText = wasFavorite ? "bỏ yêu thích" : "thêm vào yêu thích";
        Get.snackbar(
          "Thành công",
          "Đã $actionText: ${event.title}",
          backgroundColor: AppColors.primary,
          colorText: Colors.white,
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('[HomeScreen] _handleFavoriteToggle() error: $e');
      Get.snackbar(
        "Lỗi",
        "Có lỗi xảy ra: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> fetchEvents() async {
    setState(() => isLoading = true);
    try {
      final result = await EventService.getEvents();

      if (!mounted) return;
      setState(() {
        events = result.where((e) => e.computedStatus != 'Đã kết thúc').toList();
        _applyFiltersAndSearch();
        isLoading = false;
      });

      // Start auto play for featured events
      final featuredCount = events.take(3).length;
      _startAutoPlay(featuredCount);
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      Get.snackbar(
        "Lỗi",
        "Có lỗi xảy ra khi tải dữ liệu: $e",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  void _applyFiltersAndSearch() {
    final query = searchController.text.toLowerCase().trim();
    final cat = selectedCategory.toLowerCase();

    setState(() {
      filteredEvents = events.where((e) {
        // Apply search query
        final matchesSearch =
            query.isEmpty ||
            e.title.toLowerCase().contains(query) ||
            e.location.toLowerCase().contains(query);

        // Apply category filter
        bool matchesCategory = true;
        if (cat != "tất cả") {
          if (cat == "nhạc hội") {
            matchesCategory =
                e.title.toLowerCase().contains("nhạc") ||
                e.title.toLowerCase().contains("concert") ||
                e.description.toLowerCase().contains("nhạc");
          } else if (cat == "công nghệ") {
            matchesCategory =
                e.title.toLowerCase().contains("công nghệ") ||
                e.title.toLowerCase().contains("tech") ||
                e.title.toLowerCase().contains("flutter") ||
                e.description.toLowerCase().contains("công nghệ");
          } else if (cat == "hội thảo") {
            matchesCategory =
                e.title.toLowerCase().contains("hội thảo") ||
                e.title.toLowerCase().contains("seminar") ||
                e.description.toLowerCase().contains("hội thảo");
          }
        }

        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final featured = events.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchEvents,
          color: AppColors.primary,
          backgroundColor: AppColors.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Profile
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Xin chào, $userName! 👋",
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Khám phá các sự kiện hot nhất",
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      GestureDetector(
                        onTap: () => Get.to(() => const ProfileScreen()),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary,
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.15),
                                blurRadius: 8,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: const CircleAvatar(
                            radius: 22,
                            backgroundImage: AssetImage(
                              'assets/images/avatar/user.png',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Sleek Search Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: AppColors.border, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.shadowDark.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: searchController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: "Tìm kiếm tên sự kiện, địa điểm...",
                        hintStyle: TextStyle(
                          color: AppColors.textSecondary.withValues(alpha: 0.6),
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.primary,
                        ),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () => searchController.clear(),
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Action Dashboard (Organizer only)
                if (userRole.toLowerCase() == "organizer") ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildSaaSAction(
                              icon: Icons.confirmation_number_outlined,
                              label: "Quản lý vé",
                              color: AppColors.primary,
                              onTap: () => Get.toNamed(AppRoutes.ticketManagement),
                            ),
                            _buildSaaSAction(
                              icon: Icons.people_outline_rounded,
                              label: "Quản lý User",
                              color: AppColors.primaryDark,
                              onTap: () => Get.toNamed(AppRoutes.userManagement),
                            ),
                            _buildSaaSAction(
                              icon: Icons.event_note_outlined,
                              label: "Sự kiện của tôi",
                              color: const Color(0xFF0D9488),
                              onTap: () => Get.toNamed(AppRoutes.events),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildSaaSAction(
                              icon: Icons.bar_chart_rounded,
                              label: "Doanh thu",
                              color: Colors.orange,
                              onTap: () => Get.toNamed(AppRoutes.revenueReport),
                            ),
                            _buildSaaSAction(
                              icon: Icons.local_offer_outlined,
                              label: "Mã giảm giá",
                              color: Colors.purple,
                              onTap: () => Get.toNamed(AppRoutes.couponManagement),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Featured Events (Carousel Slider)
                if (featured.isNotEmpty &&
                    searchController.text.isEmpty &&
                    selectedCategory == "Tất cả") ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 18,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          "Sự kiện nổi bật 🌟",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 240,
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        _currentPage = index;
                      },
                      itemCount: featured.length,
                      itemBuilder: (context, index) {
                        return _buildSaaSFeaturedCard(featured[index]);
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Khám phá sự kiện — title + Xem tất cả
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 18,
                            decoration: BoxDecoration(
                              color: AppColors.primaryDark,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            "Khám phá sự kiện 🎉",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () => Get.to(
                          () => const AllEventsScreen(title: 'Sự kiện'),
                        ),
                        child: const Text(
                          "Xem tất cả",
                          style: TextStyle(
                            color: Colors.deepPurple,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Main Events List
                if (isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  )
                else if (filteredEvents.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 40.0,
                        horizontal: 20,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.search_off_rounded,
                            size: 48,
                            color: AppColors.textSecondary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            "Không tìm thấy sự kiện nào phù hợp.",
                            style: TextStyle(
                              fontSize: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.61,
                        ),
                    itemCount: filteredEvents.length,
                    itemBuilder: (context, index) {
                      return _buildSaaSNormalGridCard(filteredEvents[index]);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSaaSAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowDark.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.1),
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaaSFeaturedCard(Event event) {
    final dateStr = "${event.startTime.day}/${event.startTime.month}";
    final priceStr = event.price > 0
        ? "${NumberFormat('#,##0', 'vi_VN').format(event.price)}đ"
        : "Free";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Event Image
            Image.asset("assets/images/events/event.png", fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.black.withValues(alpha: 0.0),
                    Colors.black.withValues(alpha: 0.4),
                    Colors.black.withValues(alpha: 0.85),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            // Tags (Date & Price)
            Positioned(
              top: 12,
              left: 12,
              child: Row(
                children: [
                  _buildTagBadge(dateStr, AppColors.primary),
                  const SizedBox(width: 8),
                  _buildTagBadge(priceStr, const Color(0xFF0D9488)),
                ],
              ),
            ),
            // Content (Bottom)
            Positioned(
              bottom: 16,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 14,
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          event.location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.border,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 36,
                    child: ElevatedButton(
                      onPressed: () => Get.to(
                        () => EventDetailScreen(
                          eventId: event.id!,
                          userRole: userRole,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "Chi tiết vé",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaaSNormalGridCard(Event event) {
    return Obx(() {
      final isFavorite = favoriteController.isFavorite(event.id!);
      final formattedPrice = event.price > 0
          ? "${NumberFormat('#,##0', 'vi_VN').format(event.price)}đ"
          : "Miễn phí";
      final dateStr = _formatViDate(event.startTime);
      final statusText = event.computedStatus;

      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadowDark.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Get.to(
            () => EventDetailScreen(eventId: event.id!, userRole: userRole),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image + Favorite Button
              Expanded(
                flex: 11,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                      child: Image.asset(
                        "assets/images/events/event.png",
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: GestureDetector(
                        onTap: () => _handleFavoriteToggle(event),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            size: 16,
                            color: isFavorite
                                ? Colors.red
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Details
              Expanded(
                flex: 15,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10.0,
                    vertical: 8.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Status Badge (Upcoming/Sắp diễn ra)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusText == 'Đã kết thúc'
                              ? Colors.grey.shade100
                              : AppColors.warningBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: statusText == 'Đã kết thúc'
                                ? Colors.grey.shade600
                                : AppColors.warning,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Title
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Date & Location Info
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  dateStr,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 11,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  event.location,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: AppColors.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Price + Ticket Icon Button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (event.price > 0)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Chỉ từ",
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  formattedPrice,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              "Miễn phí",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade600,
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: AppColors.bookingBlueDark,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.confirmation_number_outlined,
                              color: Colors.white,
                              size: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildTagBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.2), blurRadius: 4),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
