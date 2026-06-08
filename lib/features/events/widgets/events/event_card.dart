import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/core/constants/app_colors.dart';
import 'package:event_ticket_app/core/constants/api_constants.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';
import 'package:event_ticket_app/features/shared/global_controllers/favorite_controller.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

/// Card sự kiện 2 cột — dùng cho HomeScreen (featured) và AllEventsScreen
class EventCard extends StatefulWidget {
  final Event event;
  final VoidCallback? onTap;
  final VoidCallback? onBookTap;

  const EventCard({super.key, required this.event, this.onTap, this.onBookTap});

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _heartCtrl;
  late Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    super.dispose();
  }

  void _toggleFavorite() async {
    _heartCtrl.forward(from: 0);
    try {
      final favoriteController = Get.find<FavoriteController>();
      final isFav = favoriteController.isFavorite(widget.event.id!);
      final success = await favoriteController.toggleFavorite(widget.event);
      if (!mounted) return;
      if (success) {
        final actionText = isFav ? "bỏ yêu thích" : "thêm vào yêu thích";
        SnackbarUtil.show(
          "Thành công",
          "Đã $actionText: ${widget.event.title}",
          backgroundColor: AppColors.primary,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      } else {
        SnackbarUtil.show(
          "Thất bại",
          "Không thể cập nhật danh sách yêu thích.",
          backgroundColor: Colors.redAccent,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint("Lỗi toggle favorite: $e");
    }
  }

  static String _formatPrice(double price) {
    if (price == 0) return 'Miễn phí';
    return 'Chỉ từ\n${NumberFormat('#,###', 'vi_VN').format(price.round())}đ';
  }

  static String _formatDate(DateTime dt) {
    const days = ['', 'T.Hai', 'T.Ba', 'T.Tư', 'T.Năm', 'T.Sáu', 'T.Bảy', 'CN'];
    return '${days[dt.weekday]}, '
        '${dt.day.toString().padLeft(2, '0')} '
        'Tháng ${dt.month}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final isFree = widget.event.price == 0;
    final priceText = _formatPrice(widget.event.price);

    return Card(
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      color: Colors.white,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner ────────────────────────────────────────────────
            Stack(
              children: [
                _EventBannerImage(imageUrl: widget.event.imageUrl),
                // Gradient overlay nhẹ
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.6],
                      ),
                    ),
                  ),
                ),
                // Nút yêu thích
                Positioned(
                  top: 6,
                  right: 6,
                  child: ScaleTransition(
                    scale: _heartScale,
                    child: GestureDetector(
                      onTap: _toggleFavorite,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Obx(() {
                          final favoriteController =
                              Get.find<FavoriteController>();
                          final isFavorite = favoriteController.isFavorite(
                            widget.event.id!,
                          );
                          return Icon(
                            isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 16,
                            color: isFavorite
                                ? Colors.redAccent
                                : Colors.grey.shade500,
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Nội dung ──────────────────────────────────────────────
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Badge đồng bộ với badge trên trang chi tiết sự kiện.
                    _StatusTag(status: widget.event.computedStatus),
                    const SizedBox(height: 5),

                    // Tên sự kiện
                    Text(
                      widget.event.title,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textDark,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),

                    // Ngày
                    _InfoRow(
                      icon: Icons.calendar_today_rounded,
                      text: _formatDate(widget.event.startTime),
                    ),
                    const SizedBox(height: 3),

                    // Địa điểm
                    _InfoRow(
                      icon: Icons.location_on_rounded,
                      text: widget.event.location,
                    ),

                    const Spacer(),

                    // Giá + nút đặt vé
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: isFree
                              ? Text(
                                  'Miễn phí',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade600,
                                  ),
                                )
                              : RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      color: AppColors.textDark,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: 'Chỉ từ\n',
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                      TextSpan(
                                        text: priceText.split('\n').last,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                        // Nút đặt vé
                        GestureDetector(
                          onTap: widget.onBookTap ?? widget.onTap,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.bookingBlue,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.bookingBlue.withValues(
                                    alpha: 0.30,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.confirmation_number_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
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
  }
}

// ── Tag trạng thái ───────────────────────────────────────────────────────────

class _StatusTag extends StatelessWidget {
  final String status;
  const _StatusTag({required this.status});

  @override
  Widget build(BuildContext context) {
    final Color color;
    switch (status) {
      case 'Đang diễn ra':
        color = Colors.green.shade600;
        break;
      case 'Đã kết thúc':
        color = Colors.red.shade600;
        break;
      default: // Sắp diễn ra
        color = Colors.orange.shade700;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
      ),
      child: Text(
        status.isEmpty ? 'Sự kiện' : status,
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

// ── Hàng icon + text ─────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 11, color: Colors.grey.shade500),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ── Banner ảnh sự kiện — network nếu có, asset nếu không ───────────────────────

class _EventBannerImage extends StatelessWidget {
  final String? imageUrl;
  const _EventBannerImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final fullUrl = imageUrl != null && imageUrl!.isNotEmpty
        ? '${AppConstants.baseStaticUrl}$imageUrl'
        : null;

    if (fullUrl != null) {
      return Image.network(
        fullUrl,
        height: 108,
        width: double.infinity,
        fit: BoxFit.cover,
        cacheHeight: 324, // 108 * 3 (pixel ratio)
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 108,
            color: Colors.grey.shade100,
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _defaultBanner(),
      );
    }
    return _defaultBanner();
  }

  Widget _defaultBanner() => Image.asset(
    'assets/images/events/event.png',
    height: 108,
    width: double.infinity,
    fit: BoxFit.cover,
    cacheHeight: 324,
    errorBuilder: (_, __, ___) => Container(
      height: 108,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image_not_supported_rounded, color: Colors.grey),
    ),
  );
}
