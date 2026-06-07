import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import 'package:event_ticket_app/features/events/services/event_service.dart';
import 'package:event_ticket_app/features/events/models/event_model.dart';
import '../widgets/events/event_card.dart';
import '../widgets/events/event_filter_sheet.dart';
import 'event_detail_screen.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

/// Màn hình xem tất cả sự kiện — GridView 2 cột + filter + pagination
class AllEventsScreen extends StatefulWidget {
  final String title;

  const AllEventsScreen({super.key, this.title = 'Sự kiện'});

  @override
  State<AllEventsScreen> createState() => _AllEventsScreenState();
}

class _AllEventsScreenState extends State<AllEventsScreen> {
  static const _pageSize = 12;

  List<Event> _allEvents = [];
  List<Event> _filtered = [];
  List<Event> _paged = [];

  bool _isLoading = true;
  int _currentPage = 1;
  int _totalPages = 1;
  EventFilterResult? _activeFilter;

  // ScrollController để scroll lên đầu khi đổi trang
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  // ── Load dữ liệu ──────────────────────────────────────────────────────────

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final result = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        _allEvents = result
            .where((e) => e.computedStatus != 'Đã kết thúc')
            .toList();
        _applyFilter();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      SnackbarUtil.show('Lỗi', 'Không thể tải sự kiện: $e');
    }
  }

  // ── Logic filter ──────────────────────────────────────────────────────────

  void _applyFilter() {
    List<Event> result = List.from(_allEvents);
    final f = _activeFilter;

    if (f != null && !f.isEmpty) {
      // Lọc theo tháng + năm
      if (f.selectedMonths.isNotEmpty) {
        result = result.where((e) {
          return e.startTime.year == f.year &&
              f.selectedMonths.contains(e.startTime.month);
        }).toList();
      }

      // Lọc theo trạng thái đăng ký
      if (f.selectedStatuses.isNotEmpty) {
        result = result
            .where(
              (e) => f.selectedStatuses.contains(e.registrationFilterStatus),
            )
            .toList();
      }

      // Lọc theo giá tối đa
      if (f.maxPrice > 0) {
        result = result.where((e) => e.price <= f.maxPrice).toList();
      }
    }

    _filtered = result;
    _totalPages = (_filtered.length / _pageSize).ceil().clamp(1, 9999);
    _currentPage = 1;
    _updatePage();
  }

  void _updatePage() {
    final start = (_currentPage - 1) * _pageSize;
    final end = (start + _pageSize).clamp(0, _filtered.length);
    setState(() {
      _paged = _filtered.sublist(start, end);
    });
  }

  // ── Đổi trang ─────────────────────────────────────────────────────────────

  void _changePage(int page) {
    if (page < 1 || page > _totalPages || page == _currentPage) return;
    setState(() => _currentPage = page);
    _updatePage();
    // Scroll lên đầu mượt
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // ── Mở filter ─────────────────────────────────────────────────────────────

  Future<void> _openFilter() async {
    final result = await showEventFilterSheet(
      context,
      initialFilter: _activeFilter,
    );
    if (result != null) {
      setState(() {
        _activeFilter = result.isEmpty ? null : result;
        _applyFilter();
      });
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final hasFilter = _activeFilter != null && !_activeFilter!.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _FilterIconButton(
              hasActiveFilter: hasFilter,
              onTap: _openFilter,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Thanh hiển thị filter đang áp dụng
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: hasFilter
                      ? _ActiveFilterBar(
                          filter: _activeFilter!,
                          resultCount: _filtered.length,
                          onClear: () => setState(() {
                            _activeFilter = null;
                            _applyFilter();
                          }),
                        )
                      : const SizedBox.shrink(),
                ),

                Expanded(
                  child: _filtered.isEmpty
                      ? const _EmptyState()
                      : RefreshIndicator(
                          onRefresh: _loadEvents,
                          child: CustomScrollView(
                            controller: _scrollCtrl,
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            slivers: [
                              // Grid sự kiện
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  14,
                                  14,
                                  8,
                                ),
                                sliver: SliverGrid(
                                  delegate: SliverChildBuilderDelegate(
                                    (_, i) => EventCard(
                                      event: _paged[i],
                                      onTap: () {
                                        Get.to(
                                          () => EventDetailScreen(
                                            eventId: _paged[i].id!,
                                            userRole: 'user',
                                          ),
                                        );
                                      },
                                    ),
                                    childCount: _paged.length,
                                  ),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.60,
                                      ),
                                ),
                              ),

                              // Phân trang
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    8,
                                    16,
                                    28,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        'Hiển thị ${_paged.length} / ${_filtered.length} sự kiện',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade500,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      PaginationWidget(
                                        currentPage: _currentPage,
                                        totalPages: _totalPages,
                                        onPageChanged: _changePage,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

// ── Filter icon button ────────────────────────────────────────────────────────

class _FilterIconButton extends StatelessWidget {
  final bool hasActiveFilter;
  final VoidCallback onTap;

  const _FilterIconButton({required this.hasActiveFilter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: hasActiveFilter
              ? AppColors.bookingBlue.withValues(alpha: 0.10)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasActiveFilter
                ? AppColors.bookingBlue.withValues(alpha: 0.40)
                : Colors.transparent,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(
              Icons.filter_alt_rounded,
              color: hasActiveFilter
                  ? AppColors.bookingBlue
                  : Colors.grey.shade600,
              size: 22,
            ),
            if (hasActiveFilter)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Active filter bar ─────────────────────────────────────────────────────────

class _ActiveFilterBar extends StatelessWidget {
  final EventFilterResult filter;
  final int resultCount;
  final VoidCallback onClear;

  const _ActiveFilterBar({
    required this.filter,
    required this.resultCount,
    required this.onClear,
  });

  String _summary() {
    final parts = <String>[];
    if (filter.selectedMonths.isNotEmpty) {
      final months = filter.selectedMonths.map((m) => 'T$m').join(', ');
      parts.add('$months/${filter.year}');
    }
    if (filter.selectedStatuses.isNotEmpty) {
      parts.add(filter.selectedStatuses.join(', '));
    }
    if (filter.maxPrice > 0) {
      parts.add(
        '≤ ${NumberFormat('#,###', 'vi_VN').format(filter.maxPrice.round())}đ',
      );
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.tune_rounded,
            size: 15,
            color: AppColors.bookingBlue,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _summary(),
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.bookingBlue,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '$resultCount kết quả',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onClear,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 14,
                color: Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy_rounded,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              'Không tìm thấy sự kiện',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Thử thay đổi bộ lọc hoặc kiểm tra lại sau.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Pagination widget ─────────────────────────────────────────────────────────

class PaginationWidget extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  const PaginationWidget({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  });

  // Tạo danh sách trang để hiển thị: < 1 2 3 ... 10 >
  List<_PageItem> _buildItems() {
    final items = <_PageItem>[];

    if (totalPages <= 7) {
      // Ít trang → hiển thị hết
      for (var i = 1; i <= totalPages; i++) {
        items.add(_PageItem.page(i));
      }
    } else {
      // Luôn có trang 1
      items.add(_PageItem.page(1));

      if (currentPage > 3) {
        items.add(_PageItem.ellipsis());
      }

      // Window xung quanh trang hiện tại
      final start = (currentPage - 1).clamp(2, totalPages - 1);
      final end = (currentPage + 1).clamp(2, totalPages - 1);
      for (var i = start; i <= end; i++) {
        items.add(_PageItem.page(i));
      }

      if (currentPage < totalPages - 2) {
        items.add(_PageItem.ellipsis());
      }

      // Luôn có trang cuối
      items.add(_PageItem.page(totalPages));
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 1) return const SizedBox.shrink();

    final items = _buildItems();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Nút Previous
        _NavArrow(
          icon: Icons.chevron_left_rounded,
          enabled: currentPage > 1,
          onTap: () => onPageChanged(currentPage - 1),
        ),
        const SizedBox(width: 4),

        // Các trang
        ...items.map((item) {
          if (item.isEllipsis) {
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('...', style: TextStyle(color: Colors.grey)),
            );
          }
          final isActive = item.page == currentPage;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: _PageButton(
              page: item.page!,
              isActive: isActive,
              onTap: () => onPageChanged(item.page!),
            ),
          );
        }),

        const SizedBox(width: 4),
        // Nút Next
        _NavArrow(
          icon: Icons.chevron_right_rounded,
          enabled: currentPage < totalPages,
          onTap: () => onPageChanged(currentPage + 1),
        ),
      ],
    );
  }
}

class _PageItem {
  final int? page;
  final bool isEllipsis;

  const _PageItem._({this.page, this.isEllipsis = false});
  factory _PageItem.page(int p) => _PageItem._(page: p);
  factory _PageItem.ellipsis() => _PageItem._(isEllipsis: true);
}

class _PageButton extends StatelessWidget {
  final int page;
  final bool isActive;
  final VoidCallback onTap;

  const _PageButton({
    required this.page,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: isActive ? AppColors.bookingBlue : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? AppColors.bookingBlue : Colors.grey.shade300,
          width: 1.2,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.bookingBlue.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: Text(
            '$page',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isActive ? Colors.white : Colors.grey.shade700,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _NavArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: enabled ? Colors.white : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled ? Colors.grey.shade300 : Colors.grey.shade200,
          ),
        ),
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: enabled ? Colors.grey.shade700 : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }
}
