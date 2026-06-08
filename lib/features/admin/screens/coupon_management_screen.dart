import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:event_ticket_app/features/admin/services/coupon_service.dart';
import 'package:event_ticket_app/features/admin/models/coupon_model.dart';
import 'package:event_ticket_app/core/network/api_client.dart';
import '../../../core/constants/app_colors.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class CouponManagementScreen extends StatefulWidget {
  const CouponManagementScreen({super.key});

  @override
  State<CouponManagementScreen> createState() => _CouponManagementScreenState();
}

class _CouponManagementScreenState extends State<CouponManagementScreen> {
  List<CouponModel> _allCoupons = [];
  List<CouponModel> _filteredCoupons = [];
  bool _isLoading = true;
  String? _errorMessage;
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all'; // 'all' | 'active' | 'inactive'
  final Set<int> _processingIds = {};

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_applyFilter);
    _fetchCoupons();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ─── DATA FETCHING ──────────────────────────────────────────────────

  Future<void> _fetchCoupons() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await CouponService.getCoupons();
      if (!mounted) return;
      setState(() {
        _allCoupons = result;
        _isLoading = false;
        _applyFilter();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Không thể tải danh sách mã giảm giá.';
      });
    }
  }

  void _applyFilter() {
    final q = _searchController.text.toUpperCase().trim();
    setState(() {
      _filteredCoupons = _allCoupons.where((c) {
        final matchStatus =
            _statusFilter == 'all' ||
            (_statusFilter == 'active' &&
                c.isActive &&
                c.endDate.isAfter(DateTime.now())) ||
            (_statusFilter == 'inactive' &&
                (!c.isActive || c.endDate.isBefore(DateTime.now())));

        final matchSearch =
            q.isEmpty ||
            c.code.toUpperCase().contains(q) ||
            c.discountType.toUpperCase().contains(q);

        return matchStatus && matchSearch;
      }).toList();
    });
  }

  // ─── ACTIONS ─────────────────────────────────────────────────────

  Future<void> _toggleActiveStatus(CouponModel coupon) async {
    setState(() => _processingIds.add(coupon.id));
    final updated = coupon.copyWith(isActive: !coupon.isActive);
    try {
      await CouponService.updateCoupon(coupon.id, updated);
      if (!mounted) return;
      setState(() {
        _processingIds.remove(coupon.id);
        final i = _allCoupons.indexWhere((c) => c.id == coupon.id);
        if (i != -1) _allCoupons[i] = updated;
        _applyFilter();
      });
      SnackbarUtil.show(
        'Đã cập nhật',
        updated.isActive
            ? 'Đã kích hoạt mã ${coupon.code}'
            : 'Đã vô hiệu hóa mã ${coupon.code}',
        backgroundColor: updated.isActive ? Colors.green : Colors.orange,
        colorText: Colors.white,

        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _processingIds.remove(coupon.id));
      SnackbarUtil.show('Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _processingIds.remove(coupon.id));
      SnackbarUtil.show('Lỗi', 'Không thể thay đổi trạng thái mã giảm giá.');
    }
  }

  Future<void> _deleteCoupon(CouponModel coupon) async {
    setState(() => _processingIds.add(coupon.id));
    try {
      await CouponService.deleteCoupon(coupon.id);
      if (!mounted) return;
      setState(() {
        _processingIds.remove(coupon.id);
        _allCoupons.removeWhere((c) => c.id == coupon.id);
        _applyFilter();
      });
      SnackbarUtil.show(
        'Thành công',
        'Đã xóa vĩnh viễn mã giảm giá ${coupon.code}',
        backgroundColor: Colors.red.shade600,
        colorText: Colors.white,

        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _processingIds.remove(coupon.id));
      SnackbarUtil.show('Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _processingIds.remove(coupon.id));
      SnackbarUtil.show('Lỗi', 'Không thể xóa mã giảm giá.');
    }
  }

  void _showDeleteDialog(CouponModel coupon) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Xóa mã giảm giá?'),
          ],
        ),
        content: Text(
          'Bạn có chắc chắn muốn xóa mã "${coupon.code}" không? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _deleteCoupon(coupon);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _showCouponFormDialog({CouponModel? coupon}) {
    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController(text: coupon?.code ?? '');
    final valueCtrl = TextEditingController(
      text: coupon != null ? coupon.value.toStringAsFixed(0) : '',
    );
    final minOrderCtrl = TextEditingController(
      text: coupon != null ? coupon.minOrderAmount.toStringAsFixed(0) : '0',
    );
    final maxDiscountCtrl = TextEditingController(
      text: coupon?.maxDiscountAmount != null
          ? coupon!.maxDiscountAmount!.toStringAsFixed(0)
          : '',
    );
    final usageLimitCtrl = TextEditingController(
      text: coupon?.usageLimit != null ? coupon!.usageLimit.toString() : '',
    );

    String discountType = coupon?.discountType ?? 'Percentage';
    if (discountType != 'Percentage' && discountType != 'Fixed') {
      discountType = 'Fixed';
    }
    DateTime startDate = coupon?.startDate ?? DateTime.now();
    DateTime endDate =
        coupon?.endDate ?? DateTime.now().add(const Duration(days: 30));
    bool isActive = coupon?.isActive ?? true;

    bool isSubmitting = false;

    Get.dialog(
      StatefulBuilder(
        builder: (context, setD) {
          final df = DateFormat('dd/MM/yyyy');

          Future<void> pickStartDate() async {
            final picked = await showDatePicker(
              context: context,
              initialDate: startDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: AppColors.primary,
                      onPrimary: Colors.white,
                      onSurface: AppColors.textPrimary,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setD(() {
                startDate = DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                  0,
                  0,
                  0,
                );
                if (endDate.isBefore(startDate)) {
                  endDate = startDate.add(const Duration(days: 1));
                }
              });
            }
          }

          Future<void> pickEndDate() async {
            final picked = await showDatePicker(
              context: context,
              initialDate: endDate,
              firstDate: startDate,
              lastDate: DateTime(2100),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: AppColors.primary,
                      onPrimary: Colors.white,
                      onSurface: AppColors.textPrimary,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setD(() {
                endDate = DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                  23,
                  59,
                  59,
                );
              });
            }
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              coupon == null ? '➕ Thêm mã giảm giá' : '✏️ Sửa mã giảm giá',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Code
                      TextFormField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Mã giảm giá (Ví dụ: SUMMERSALE) *',
                          prefixIcon: Icon(Icons.label_outline_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nhập mã giảm giá';
                          }
                          if (v.trim().contains(' ')) {
                            return 'Mã không được chứa khoảng trắng';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Discount Type Dropdown
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: discountType,
                        decoration: const InputDecoration(
                          labelText: 'Loại giảm giá',
                          prefixIcon: Icon(Icons.rule_rounded),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Percentage',
                            child: Text(
                              'Giảm theo phần trăm (%)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Fixed',
                            child: Text(
                              'Giảm số tiền cố định (đ)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setD(() {
                              discountType = val;
                              if (discountType == 'Fixed') {
                                maxDiscountCtrl.clear();
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),

                      // Value
                      TextFormField(
                        controller: valueCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: discountType == 'Percentage'
                              ? 'Mức giảm (%) *'
                              : 'Mức giảm (đ) *',
                          prefixIcon: const Icon(Icons.attach_money_rounded),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Nhập mức giảm';
                          final val = double.tryParse(v);
                          if (val == null || val <= 0) {
                            return 'Mức giảm phải lớn hơn 0';
                          }
                          if (discountType == 'Percentage' && val > 100) {
                            return 'Không vượt quá 100%';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Max Discount Amount (Only for Percentage)
                      if (discountType == 'Percentage') ...[
                        TextFormField(
                          controller: maxDiscountCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Số tiền giảm tối đa (đ) (Tùy chọn)',
                            prefixIcon: Icon(Icons.vertical_align_top_rounded),
                          ),
                          validator: (v) {
                            if (v != null && v.isNotEmpty) {
                              final val = double.tryParse(v);
                              if (val == null || val <= 0) {
                                return 'Số tiền tối đa phải lớn hơn 0';
                              }
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Min Order Amount
                      TextFormField(
                        controller: minOrderCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Đơn hàng tối thiểu (đ) *',
                          prefixIcon: Icon(Icons.shopping_bag_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Nhập đơn tối thiểu';
                          }
                          final val = double.tryParse(v);
                          if (val == null || val < 0) {
                            return 'Giá trị không hợp lệ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Usage Limit
                      TextFormField(
                        controller: usageLimitCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Giới hạn số lượt dùng (Tùy chọn)',
                          prefixIcon: Icon(Icons.people_outline_rounded),
                        ),
                        validator: (v) {
                          if (v != null && v.isNotEmpty) {
                            final val = int.tryParse(v);
                            if (val == null || val <= 0) {
                              return 'Số lượt phải lớn hơn 0';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Dates Selectors
                      const Text(
                        'Thời hạn áp dụng',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: pickStartDate,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Bắt đầu',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    df.format(startDate),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: pickEndDate,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'Kết thúc',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    df.format(endDate),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Active Switch
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Kích hoạt hoạt động',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Switch(
                            value: isActive,
                            activeThumbColor: AppColors.primary,
                            onChanged: (val) => setD(() => isActive = val),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSubmitting ? null : () => Get.back(),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: isSubmitting
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setD(() => isSubmitting = true);
                        try {
                          final data = CouponModel(
                            id: coupon?.id ?? 0,
                            code: codeCtrl.text.trim().toUpperCase(),
                            discountType: discountType,
                            value: double.parse(valueCtrl.text),
                            maxDiscountAmount: maxDiscountCtrl.text.isNotEmpty
                                ? double.parse(maxDiscountCtrl.text)
                                : null,
                            minOrderAmount: double.parse(minOrderCtrl.text),
                            startDate: startDate,
                            endDate: endDate,
                            usageLimit: usageLimitCtrl.text.isNotEmpty
                                ? int.parse(usageLimitCtrl.text)
                                : null,
                            usageCount: coupon?.usageCount ?? 0,
                            isActive: isActive,
                            createdAt: coupon?.createdAt ?? DateTime.now(),
                          );

                          CouponModel result;
                          if (coupon == null) {
                            result = await CouponService.createCoupon(data);
                          } else {
                            result = await CouponService.updateCoupon(
                              coupon.id,
                              data,
                            );
                          }

                          Get.back();
                          if (!mounted) return;
                          setState(() {
                            if (coupon == null) {
                              _allCoupons.insert(0, result);
                            } else {
                              final idx = _allCoupons.indexWhere(
                                (c) => c.id == coupon.id,
                              );
                              if (idx != -1) _allCoupons[idx] = result;
                            }
                            _applyFilter();
                          });

                          SnackbarUtil.show(
                            'Thành công',
                            coupon == null
                                ? 'Đã thêm mã giảm giá ${result.code}'
                                : 'Đã sửa mã giảm giá ${result.code}',
                            backgroundColor: Colors.green,
                            colorText: Colors.white,

                            margin: const EdgeInsets.all(16),
                          );
                        } on ApiException catch (e) {
                          setD(() => isSubmitting = false);
                          SnackbarUtil.show('Lỗi', e.message);
                        } catch (e) {
                          setD(() => isSubmitting = false);
                          SnackbarUtil.show(
                            'Lỗi',
                            'Không thể lưu mã giảm giá: $e',
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: isSubmitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Lưu'),
              ),
            ],
          );
        },
      ),
      barrierDismissible: false,
    );
  }

  // ─── UI COMPONENTS ─────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    const primaryAmethyst = AppColors.primary;
    const secondaryViolet = Color(0xFFC084FC);
    const textPrimary = AppColors.textPrimary;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(
            colors: [primaryAmethyst, secondaryViolet],
          ),
          boxShadow: [
            BoxShadow(
              color: primaryAmethyst.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () => _showCouponFormDialog(),
          backgroundColor: Colors.transparent,
          elevation: 0,
          highlightElevation: 0,
          icon: const Icon(Icons.add_box_outlined, color: Colors.white),
          label: const Text(
            'Thêm mã ưu đãi',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: textPrimary,
            size: 18,
          ),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Quản lý mã giảm giá',
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (_errorMessage != null) {
      return _buildErrorState();
    }
    return Column(
      children: [
        _buildStatsDashboard(),
        _buildSearchBar(),
        _buildStatusFilterChips(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchCoupons,
            color: AppColors.primary,
            child: _filteredCoupons.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 80),
                    itemCount: _filteredCoupons.length,
                    itemBuilder: (_, i) {
                      return _buildCouponCard(_filteredCoupons[i]);
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsDashboard() {
    final totalCount = _allCoupons.length;
    final activeCount = _allCoupons
        .where((c) => c.isActive && c.endDate.isAfter(DateTime.now()))
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem(
              title: 'Tổng số mã',
              value: totalCount.toString(),
              color: AppColors.primary,
              icon: Icons.local_offer_outlined,
            ),
          ),
          Container(width: 1, height: 40, color: AppColors.border),
          Expanded(
            child: _buildStatItem(
              title: 'Đang hoạt động',
              value: activeCount.toString(),
              color: Colors.green,
              icon: Icons.check_circle_outline_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: 'Tìm kiếm mã giảm giá...',
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Colors.grey,
            size: 20,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    size: 18,
                    color: Colors.grey,
                  ),
                  onPressed: () => _searchController.clear(),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          _statusChip('all', 'Tất cả', Icons.group_outlined),
          const SizedBox(width: 8),
          _statusChip('active', 'Đang áp dụng', Icons.check_circle_outline),
          const SizedBox(width: 8),
          _statusChip('inactive', 'Hết hạn / Tắt', Icons.lock_clock_outlined),
        ],
      ),
    );
  }

  Widget _statusChip(String value, String label, IconData icon) {
    final isSelected = _statusFilter == value;
    return FilterChip(
      selected: isSelected,
      showCheckmark: false,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ],
      ),
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      onSelected: (_) {
        setState(() => _statusFilter = value);
        _applyFilter();
      },
    );
  }

  Widget _buildCouponCard(CouponModel coupon) {
    final isProcessing = _processingIds.contains(coupon.id);
    final nf = NumberFormat('#,##0', 'vi_VN');
    final df = DateFormat('dd/MM/yyyy');

    final discountText = coupon.discountType == 'Percentage'
        ? '${coupon.value.toStringAsFixed(0)}%'
        : '${nf.format(coupon.value)}đ';

    final maxText =
        coupon.discountType == 'Percentage' && coupon.maxDiscountAmount != null
        ? ' (Tối đa ${nf.format(coupon.maxDiscountAmount)}đ)'
        : '';

    final minOrderText = coupon.minOrderAmount > 0
        ? 'Đơn từ ${nf.format(coupon.minOrderAmount)}đ'
        : 'Mọi đơn hàng';

    final validityText =
        'HSD: ${df.format(coupon.startDate)} - ${df.format(coupon.endDate)}';

    final isExpired = coupon.endDate.isBefore(DateTime.now());
    final displayActive = coupon.isActive && !isExpired;

    double progress = 0;
    if (coupon.usageLimit != null && coupon.usageLimit! > 0) {
      progress = (coupon.usageCount / coupon.usageLimit!).clamp(0.0, 1.0);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: displayActive
              ? AppColors.primary.withValues(alpha: 0.15)
              : AppColors.border,
          width: displayActive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            // Top Section
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badge style icon
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: displayActive
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.confirmation_number_rounded,
                      color: displayActive ? AppColors.primary : Colors.grey,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              coupon.code,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: displayActive
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (isExpired)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.red.shade100,
                                  ),
                                ),
                                child: Text(
                                  'Hết hạn',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.red.shade700,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Giảm $discountText$maxText',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$minOrderText • $validityText',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Active switch
                  if (isProcessing)
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  else
                    Switch(
                      value: coupon.isActive,
                      activeThumbColor: AppColors.primary,
                      onChanged: isExpired
                          ? null
                          : (_) => _toggleActiveStatus(coupon),
                    ),
                ],
              ),
            ),
            // Usage Progress
            if (coupon.usageLimit != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.grey.shade100,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            displayActive ? AppColors.primary : Colors.grey,
                          ),
                          minHeight: 6,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${coupon.usageCount}/${coupon.usageLimit}',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // Action buttons row
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(
                  top: BorderSide(color: AppColors.border, width: 0.8),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _showCouponFormDialog(coupon: coupon),
                    icon: const Icon(Icons.edit_rounded, size: 14),
                    label: const Text('Sửa', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _showDeleteDialog(coupon),
                    icon: const Icon(Icons.delete_outline_rounded, size: 14),
                    label: const Text('Xóa', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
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

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 64,
              color: Colors.red.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _fetchCoupons,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      children: [
        const SizedBox(height: 100),
        Center(
          child: Column(
            children: [
              Icon(
                Icons.local_offer_outlined,
                size: 64,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 16),
              Text(
                _searchController.text.isNotEmpty
                    ? 'Không tìm thấy kết quả.'
                    : 'Không có mã giảm giá nào.',
                style: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
