import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../data/api/api_client.dart';
import '../../../data/models/event_model.dart';
import '../../../data/models/ticket_type_model.dart';
import '../../../data/services/event_service.dart';
import '../../../data/services/ticket_service.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

class TicketManagementScreen extends StatefulWidget {
  const TicketManagementScreen({super.key});

  @override
  State<TicketManagementScreen> createState() => _TicketManagementScreenState();
}

class _TicketManagementScreenState extends State<TicketManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Events list dùng cho dropdown filter
  List<Event> _events = [];
  Event? _selectedEvent;
  bool _isLoadingEvents = true;

  // TicketTypes
  List<TicketTypeModel> _ticketTypes = [];
  bool _isLoadingTypes = false;
  String? _typesError;

  // Statistics
  Map<String, dynamic> _stats = {};
  bool _isLoadingStats = false;
  String? _statsError;

  // Commission rate (%)
  double _commissionRate = 15.0;

  static const _tabs = ['Loại vé', 'Thống kê'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _tabController.index == 1 &&
          _stats.isEmpty) {
        _fetchStats();
      }
    });
    _loadEvents();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ─── DATA ─────────────────────────────────────────────────────────────────

  Future<void> _loadEvents() async {
    try {
      final list = await EventService.getEvents();
      if (!mounted) return;
      setState(() {
        _events = list;
        _isLoadingEvents = false;
        if (list.isNotEmpty) {
          _selectedEvent = list.first;
          _fetchTicketTypes();
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingEvents = false);
    }
  }

  Future<void> _fetchTicketTypes() async {
    if (_selectedEvent == null) return;
    setState(() {
      _isLoadingTypes = true;
      _typesError = null;
    });
    try {
      final list = await TicketService.getTicketTypesByEvent(
        _selectedEvent!.id!,
      );
      if (!mounted) return;
      setState(() {
        _ticketTypes = list;
        _isLoadingTypes = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingTypes = false;
        _typesError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingTypes = false;
        _typesError = 'Không thể tải danh sách loại vé.';
      });
    }
  }

  Future<void> _fetchStats() async {
    setState(() {
      _isLoadingStats = true;
      _statsError = null;
    });
    try {
      final data = _selectedEvent != null
          ? await TicketService.getEventRevenue(_selectedEvent!.id!)
          : await TicketService.getRevenue();
      if (!mounted) return;
      setState(() {
        _stats = data;
        _isLoadingStats = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingStats = false;
        _statsError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingStats = false;
        _statsError = 'Không thể tải thống kê.';
      });
    }
  }

  void _onEventChanged(Event? event) {
    setState(() {
      _selectedEvent = event;
      _ticketTypes = [];
      _stats = {};
    });
    _fetchTicketTypes();
    if (_tabController.index == 1) _fetchStats();
  }

  // ─── TICKET TYPE ACTIONS ───────────────────────────────────────────────────

  void _showCreateTicketTypeDialog() {
    if (_selectedEvent == null) {
      SnackbarUtil.show('Lưu ý', 'Vui lòng chọn sự kiện trước.');
      return;
    }
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    DateTime startDate = DateTime.now();
    DateTime endDate = _selectedEvent!.startTime.subtract(
      const Duration(days: 1),
    );
    bool isActive = true; // Set to true by default since we removed the toggle
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(
        builder: (_, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('➕ Thêm loại vé'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _textField(
                    nameCtrl,
                    'Tên loại vé *',
                    Icons.label_outline,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Bắt buộc' : null,
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    priceCtrl,
                    'Giá vé (VNĐ) *',
                    Icons.attach_money,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Giá phải > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    qtyCtrl,
                    'Số lượng *',
                    Icons.confirmation_number_outlined,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Số lượng phải > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _textField(descCtrl, 'Mô tả', Icons.description_outlined),
                  // Date picker and toggle removed
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Get.back(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setD(() => isSaving = true);
                      Get.back();
                      try {
                        final created = await TicketService.createTicketType(
                          _selectedEvent!.id!,
                          name: nameCtrl.text.trim(),
                          price: double.parse(priceCtrl.text.trim()),
                          quantity: int.parse(qtyCtrl.text.trim()),
                          description: descCtrl.text.trim(),
                          startSaleDate: startDate,
                          endSaleDate: endDate,
                          isActive: isActive,
                        );
                        if (!mounted) return;
                        _fetchTicketTypes();
                        SnackbarUtil.show(
                          'Thành công',
                          'Đã thêm loại vé mới.',
                          backgroundColor: Colors.green,
                          colorText: Colors.white,
                          margin: const EdgeInsets.all(16),
                        );
                      } on ApiException catch (e) {
                        SnackbarUtil.show('Lỗi', e.message);
                      }
                    },
              style: _purpleBtn(),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _showEditTicketTypeDialog(TicketTypeModel tt) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: tt.name);
    final priceCtrl = TextEditingController(text: tt.price.toString());
    final qtyCtrl = TextEditingController(text: tt.quantity.toString());
    final descCtrl = TextEditingController(text: tt.description);
    DateTime startDate = tt.startSaleDate;
    DateTime endDate = tt.endSaleDate;
    bool isActive = tt.isActive;
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(
        builder: (_, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('✏️ Sửa loại vé'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _textField(
                    nameCtrl,
                    'Tên loại vé *',
                    Icons.label_outline,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Bắt buộc' : null,
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    priceCtrl,
                    'Giá vé (VNĐ) *',
                    Icons.attach_money,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Giá phải > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _textField(
                    qtyCtrl,
                    'Số lượng *',
                    Icons.confirmation_number_outlined,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n <= 0) return 'Số lượng phải > 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _textField(descCtrl, 'Mô tả', Icons.description_outlined),
                  const SizedBox(height: 12),
                  // Removed date picker and toggle fields
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Get.back(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setD(() => isSaving = true);
                      Get.back();
                      try {
                        final updated = await TicketService.updateTicketType(
                          tt.id,
                          name: nameCtrl.text.trim(),
                          price: double.parse(priceCtrl.text.trim()),
                          quantity: int.parse(qtyCtrl.text.trim()),
                          description: descCtrl.text.trim(),
                        );
                        if (!mounted) return;

                        // Reload data to reflect backend auto-balance
                        _fetchTicketTypes();
                        SnackbarUtil.show(
                          'Thành công',
                          'Đã cập nhật loại vé.',
                          backgroundColor: Colors.green,
                          colorText: Colors.white,
                          margin: const EdgeInsets.all(16),
                        );
                      } on ApiException catch (e) {
                        SnackbarUtil.show('Lỗi', e.message);
                      }
                    },
              style: _purpleBtn(),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
      barrierDismissible: false,
    );
  }

  Future<void> _toggleTicketTypeStatus(TicketTypeModel tt) async {
    try {
      final updated = await TicketService.updateTicketType(
        tt.id,
        isActive: !tt.isActive,
      );
      if (!mounted) return;
      setState(() {
        final i = _ticketTypes.indexWhere((t) => t.id == tt.id);
        if (i != -1) _ticketTypes[i] = updated;
      });
      SnackbarUtil.show(
        'Đã cập nhật',
        updated.isActive ? 'Loại vé đang mở bán.' : 'Đã tắt bán loại vé.',
        backgroundColor: updated.isActive ? Colors.green : Colors.orange,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      SnackbarUtil.show('Lỗi', e.message);
    }
  }

  void _confirmDeleteTicketType(TicketTypeModel tt) {
    if (tt.quantitySold > 0) {
      Get.dialog(
        AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Không thể xóa',
            style: TextStyle(color: Colors.orange),
          ),
          content: Text(
            'Loại vé "${tt.name}" đã có ${tt.quantitySold} vé được bán.\n'
            'Không thể xóa loại vé đã có giao dịch.',
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Get.back(),
              child: const Text('Đóng'),
            ),
          ],
        ),
      );
      return;
    }
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '⚠️ Xóa loại vé?',
          style: TextStyle(color: Colors.red),
        ),
        content: Text(
          'Xóa loại vé "${tt.name}"? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () async {
              Get.back();
              try {
                await TicketService.deleteTicketType(tt.id);
                if (!mounted) return;
                _fetchTicketTypes();
                SnackbarUtil.show(
                  'Đã xóa',
                  'Loại vé đã được xóa.',
                  backgroundColor: Colors.red,
                  colorText: Colors.white,
                  margin: const EdgeInsets.all(16),
                );
              } on ApiException catch (e) {
                SnackbarUtil.show('Lỗi', e.message);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.black87,
            size: 18,
          ),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Quản lý vé',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.deepPurple,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.deepPurple,
          indicatorWeight: 3,
          tabs: _tabs.map((t) => Tab(text: t)).toList(),
        ),
      ),
      body: Column(
        children: [
          _buildEventSelector(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildTicketTypesTab(), _buildStatsTab()],
            ),
          ),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _tabController,
        builder: (_, __) {
          if (_tabController.index == 1) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: _showCreateTicketTypeDialog,
            backgroundColor: Colors.deepPurple,
            elevation: 4,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text(
              'Thêm loại vé',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── EVENT SELECTOR ───────────────────────────────────────────────────────

  Widget _buildEventSelector() {
    if (_isLoadingEvents) {
      return const LinearProgressIndicator(color: Colors.deepPurple);
    }
    if (_events.isEmpty) return const SizedBox.shrink();

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.event_rounded, size: 18, color: Colors.deepPurple),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Event>(
                value: _selectedEvent,
                isExpanded: true,
                style: const TextStyle(fontSize: 14, color: Colors.black87),
                items: _events
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(e.title, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: _onEventChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TICKET TYPES TAB ─────────────────────────────────────────────────────

  Widget _buildTicketTypesTab() {
    if (_isLoadingTypes) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.deepPurple),
      );
    }
    if (_typesError != null) {
      return _errorState(_typesError!, _fetchTicketTypes);
    }
    if (_ticketTypes.isEmpty) {
      return _emptyState(
        Icons.label_outline,
        'Chưa có loại vé nào cho sự kiện này',
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchTicketTypes,
      color: Colors.deepPurple,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: _ticketTypes.length,
        itemBuilder: (_, i) => _ticketTypeCard(_ticketTypes[i]),
      ),
    );
  }

  Widget _ticketTypeCard(TicketTypeModel tt) {
    final now = DateTime.now();
    final soldOut = tt.remaining <= 0;
    final saleStarted = now.isAfter(tt.startSaleDate);
    final saleEnded = now.isAfter(tt.endSaleDate);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Row ──
            Row(
              children: [
                Expanded(
                  child: Text(
                    tt.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (tt.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                tt.description,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            // ── Stats ──
            Row(
              children: [
                _statItem('Giá', _fmtPrice(tt.price), Colors.deepPurple),
                _statItem('Tổng', '${tt.quantity}', Colors.blue),
                _statItem('Đã bán', '${tt.quantitySold}', Colors.orange),
                _statItem(
                  'Còn lại',
                  '${tt.remaining}',
                  tt.remaining > 0 ? Colors.green : Colors.red,
                ),
              ],
            ),
            // ── Actions ──
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _showEditTicketTypeDialog(tt),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Sửa'),
                  style: TextButton.styleFrom(foregroundColor: Colors.blue),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _confirmDeleteTicketType(tt),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Xóa'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─── STATISTICS TAB ───────────────────────────────────────────────────────

  Widget _buildStatsTab() {
    if (_isLoadingStats) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.deepPurple),
      );
    }
    if (_statsError != null) {
      return _errorState(_statsError!, _fetchStats);
    }
    if (_stats.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.deepPurple.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                size: 52,
                color: Colors.deepPurple,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Chưa có dữ liệu thống kê',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Nhấn để tải thống kê cho sự kiện này',
              style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _fetchStats,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tải thống kê'),
              style: _purpleBtn(),
            ),
          ],
        ),
      );
    }

    // ── Tính số liệu từ TicketTypeModel ──
    final localTotalSold = _ticketTypes.fold<int>(
      0,
      (s, t) => s + t.quantitySold,
    );
    final localRevenue = _ticketTypes.fold<double>(
      0,
      (s, t) => s + t.price * t.quantitySold,
    );

    final apiTotalSold =
        (_stats['totalSold'] ?? _stats['totalTicketsSold'] ?? localTotalSold)
            as num;
    final apiRevenue =
        (_stats['totalRevenue'] ?? _stats['revenue'] ?? localRevenue) as num;

    final revenue = apiRevenue.toDouble();

    final byEvent =
        _stats['byEvent'] ?? _stats['events'] ?? _stats['eventStats'];
    final hasTicketBreakdown = _ticketTypes.isNotEmpty;

    return StatefulBuilder(
      builder: (context, setLocal) {
        final rate = _commissionRate / 100.0;
        final profit = revenue * rate;
        final payToOrganizer = revenue - profit;

        return RefreshIndicator(
          onRefresh: _fetchStats,
          color: Colors.deepPurple,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatsHeader(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildCommissionCard(setLocal),
                      const SizedBox(height: 20),
                      _sectionLabel('Tổng quan doanh thu'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _kpiCard(
                              label: 'Tổng vé đã bán',
                              value: '${apiTotalSold.toInt()} vé',
                              icon: Icons.confirmation_number_rounded,
                              color: const Color(0xFFF59E0B),
                              bgColor: const Color(0xFFFFFBEB),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _kpiCard(
                              label: 'Tổng doanh thu',
                              value: _fmtPrice(revenue),
                              icon: Icons.payments_rounded,
                              color: const Color(0xFF16A34A),
                              bgColor: const Color(0xFFF0FDF4),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _kpiCard(
                              label:
                                  'Lợi nhuận (${_commissionRate.toStringAsFixed(0)}%)',
                              value: _fmtPrice(profit),
                              icon: Icons.trending_up_rounded,
                              color: const Color(0xFF7C3AED),
                              bgColor: const Color(0xFFF5F3FF),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _kpiCard(
                              label: 'Trả cho BTC',
                              value: _fmtPrice(payToOrganizer),
                              icon: Icons.account_balance_rounded,
                              color: const Color(0xFF0284C7),
                              bgColor: const Color(0xFFF0F9FF),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _buildFormulaCard(revenue, profit, payToOrganizer),
                      const SizedBox(height: 24),
                      if (hasTicketBreakdown) ...[
                        _sectionLabel('Chi tiết từng loại vé'),
                        const SizedBox(height: 10),
                        ..._ticketTypes.map(_ticketTypeStatCard),
                      ] else if (byEvent is List && byEvent.isNotEmpty) ...[
                        _sectionLabel('Doanh thu theo sự kiện'),
                        const SizedBox(height: 10),
                        ...byEvent.map(_eventRevenueTile),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatsHeader() {
    final title = _selectedEvent != null
        ? _selectedEvent!.title
        : 'Tổng quan tất cả sự kiện';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.analytics_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'THỐNG KÊ VÉ',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildCommissionCard(StateSetter setLocal) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.percent_rounded,
                  color: Color(0xFF7C3AED),
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tỷ lệ hoa hồng (Commission)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      'Phần trăm hệ thống được hưởng',
                      style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C3AED),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_commissionRate.toStringAsFixed(0)}%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: const Color(0xFF7C3AED),
              inactiveTrackColor: const Color(0xFFEDE9FE),
              thumbColor: const Color(0xFF7C3AED),
              overlayColor: const Color(0xFF7C3AED).withValues(alpha: 0.1),
              trackHeight: 4,
            ),
            child: Slider(
              value: _commissionRate,
              min: 0,
              max: 50,
              divisions: 50,
              onChanged: (v) {
                setLocal(() => _commissionRate = v);
                setState(() => _commissionRate = v);
              },
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0%',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              Text(
                '25%',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
              Text(
                '50%',
                style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormulaCard(
    double revenue,
    double profit,
    double payToOrganizer,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.calculate_rounded, size: 16, color: Color(0xFF475569)),
              SizedBox(width: 6),
              Text(
                'Phân bổ doanh thu',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _formulaRow(
            label: 'Tổng doanh thu',
            value: _fmtPrice(revenue),
            color: const Color(0xFF16A34A),
            icon: Icons.payments_outlined,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Row(
              children: [
                Icon(Icons.remove_rounded, size: 14, color: Color(0xFF94A3B8)),
                SizedBox(width: 4),
                Text(
                  'Hoa hồng hệ thống',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ],
            ),
          ),
          _formulaRow(
            label: 'Lợi nhuận hệ thống',
            value: _fmtPrice(profit),
            color: const Color(0xFF7C3AED),
            icon: Icons.trending_up_outlined,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Divider(color: Color(0xFFE2E8F0)),
          ),
          _formulaRow(
            label: 'Tiền trả ban tổ chức',
            value: _fmtPrice(payToOrganizer),
            color: const Color(0xFF0284C7),
            icon: Icons.account_balance_outlined,
            isBold: true,
          ),
        ],
      ),
    );
  }

  Widget _formulaRow({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
    bool isBold = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isBold ? color.withValues(alpha: 0.06) : Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isBold
              ? color.withValues(alpha: 0.2)
              : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
                color: const Color(0xFF475569),
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 14 : 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
              height: 1.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color.withValues(alpha: 0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 16,
          decoration: BoxDecoration(
            color: Colors.deepPurple,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }

  /// Card thống kê dùng TicketTypeModel thay cho TicketModel cũ
  Widget _ticketTypeStatCard(TicketTypeModel t) {
    final soldRatio = t.quantity > 0 ? t.quantitySold / t.quantity : 0.0;
    final revenue = t.price * t.quantitySold;
    final now = DateTime.now();
    final isOngoing =
        t.isActive &&
        now.isAfter(t.startSaleDate) &&
        now.isBefore(t.endSaleDate);
    final isExpired = now.isAfter(t.endSaleDate);
    final isSoldOut = t.remaining <= 0;

    String badge;
    Color badgeColor;
    if (!t.isActive) {
      badge = 'Tắt';
      badgeColor = Colors.grey;
    } else if (isSoldOut) {
      badge = 'Hết vé';
      badgeColor = Colors.red;
    } else if (isExpired) {
      badge = 'Hết hạn';
      badgeColor = Colors.orange;
    } else if (isOngoing) {
      badge = 'Đang bán';
      badgeColor = Colors.green;
    } else {
      badge = 'Chưa mở';
      badgeColor = Colors.blue;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Stack(
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              FractionallySizedBox(
                widthFactor: soldRatio.clamp(0.0, 1.0),
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7C3AED), Color(0xFFA78BFA)],
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Đã bán: ${t.quantitySold}/${t.quantity}',
                style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
              ),
              Text(
                '${(soldRatio * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _miniStat(
                label: 'Giá vé',
                value: _fmtPrice(t.price),
                color: const Color(0xFF7C3AED),
              ),
              _miniStat(
                label: 'Đã bán',
                value: '${t.quantitySold}',
                color: Colors.orange,
              ),
              _miniStat(
                label: 'Còn lại',
                value: '${t.remaining}',
                color: t.remaining > 0 ? Colors.green : Colors.red,
              ),
              _miniStat(
                label: 'Doanh thu',
                value: _fmtPrice(revenue),
                color: const Color(0xFF16A34A),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat({
    required String label,
    required String value,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  Widget _eventRevenueTile(dynamic e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              (e['eventTitle'] ?? e['title'] ?? 'Sự kiện').toString(),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Bán: ${e['totalSold'] ?? e['sold'] ?? 0}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                _fmtPrice(
                  ((e['revenue'] ?? e['totalRevenue'] ?? 0) as num).toDouble(),
                ),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── HELPERS ─────────────────────────────────────────────────────────────

  Widget _textField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: validator,
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime date,
    required void Function(DateTime) onPick,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
          builder: (ctx, child) => Theme(
            data: ThemeData.light().copyWith(
              colorScheme: const ColorScheme.light(primary: Colors.deepPurple),
            ),
            child: child!,
          ),
        );
        if (picked != null) onPick(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today, size: 18),
          border: const OutlineInputBorder(),
          isDense: true,
        ),
        child: Text(_fmtDate(date), style: const TextStyle(fontSize: 14)),
      ),
    );
  }

  Widget _chip(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[500])),
        ],
      ),
    );
  }

  Widget _errorState(String msg, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
            const SizedBox(height: 12),
            Text(
              msg,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState(IconData icon, String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(msg, style: TextStyle(fontSize: 15, color: Colors.grey[600])),
        ],
      ),
    );
  }

  ButtonStyle _purpleBtn() => ElevatedButton.styleFrom(
    backgroundColor: Colors.deepPurple,
    foregroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
  );

  String _fmtPrice(double price) {
    final formatter = NumberFormat('#,###', 'vi_VN');
    return '${formatter.format(price)}đ';
  }

  String _fmtDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/'
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.year}';
}
