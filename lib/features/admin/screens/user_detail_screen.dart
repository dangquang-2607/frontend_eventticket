import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:event_ticket_app/features/admin/services/admin_service.dart';
import 'package:event_ticket_app/core/network/api_client.dart';
import 'package:event_ticket_app/features/auth/models/user_model.dart';
import 'package:event_ticket_app/core/utils/snackbar_util.dart';

// UserDetailScreen — full CRUD detail view for a single user

class UserDetailScreen extends StatefulWidget {
  final UserModel user;

  const UserDetailScreen({super.key, required this.user});

  @override
  State<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends State<UserDetailScreen>
    with SingleTickerProviderStateMixin {
  final _box = GetStorage();
  late UserModel _user;
  late TabController _tabController;
  late String _currentUserName;

  // tab data
  List<dynamic> _tickets = [];  // tất cả đăng ký
  List<dynamic> _events = [];   // chỉ sự kiện đã kết thúc
  bool _isLoadingTickets = true;
  bool _isLoadingEvents = true;

  // action booleans
  bool _isTogglingLock = false;
  bool _isDeleting = false;
  bool _isUpdatingRole = false;
  bool _isUpdatingInfo = false;

  // tab error messages
  String? _ticketsError;
  String? _eventsError;

  static const _tabs = ['Hồ sơ', 'Lịch sử đăng ký', 'Sự kiện tham gia'];

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _currentUserName = ((_box.read('userName') as String?) ?? '').toLowerCase();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index == 1 && _isLoadingTickets) {
          _fetchTickets();
        } else if (_tabController.index == 2 && _isLoadingEvents) {
          _fetchEvents();
        }
      }
    });
    _fetchTickets();
    _fetchEvents();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool get _isSelf => _user.userName.toLowerCase() == _currentUserName;

  // ─── DATA ────────────────────────────────────────────────────────────────────

  Future<void> _fetchTickets() async {
    setState(() {
      _isLoadingTickets = true;
      _ticketsError = null;
    });
    try {
      final raw = await AdminService.getUserAttendedEvents(_user.userId);
      if (!mounted) return;
      setState(() {
        _tickets = raw; // tất cả đăng ký
        _isLoadingTickets = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingTickets = false;
        _ticketsError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingTickets = false;
        _ticketsError = 'Không thể tải lịch sử đăng ký.';
      });
    }
  }

  Future<void> _fetchEvents() async {
    setState(() {
      _isLoadingEvents = true;
      _eventsError = null;
    });
    try {
      final raw = await AdminService.getUserAttendedEvents(_user.userId);
      if (!mounted) return;
      final now = DateTime.now();
      // Lọc chỉ lấy sự kiện đã kết thúc:
      // status chứa 'đã kết' hoặc endTime < now
      final ended = raw.where((e) {
        final status = (e['eventStatus'] as String? ?? '').toLowerCase();
        if (status.contains('đã kết') || status.contains('ended') ||
            status.contains('completed') || status.contains('finish')) {
          return true;
        }
        final endRaw = e['eventEndTime'];
        if (endRaw != null) {
          try {
            final endDt = DateTime.parse(endRaw.toString()).toLocal();
            return endDt.isBefore(now);
          } catch (_) {}
        }
        return false;
      }).toList();
      setState(() {
        _events = ended;
        _isLoadingEvents = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingEvents = false;
        _eventsError = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingEvents = false;
        _eventsError = 'Không thể tải danh sách sự kiện.';
      });
    }
  }

  // ─── ACTIONS ─────────────────────────────────────────────────────────────────

  void _navigateBack() {
    Get.back(result: {'action': 'updated', 'user': _user});
  }

  Future<void> _toggleLock() async {
    if (_isSelf) return;
    setState(() => _isTogglingLock = true);
    try {
      if (_user.isLocked) {
        await AdminService.unlockUser(_user.userId);
      } else {
        await AdminService.lockUser(_user.userId);
      }
      if (!mounted) return;
      setState(() {
        _user = _user.copyWith(isLocked: !_user.isLocked);
        _isTogglingLock = false;
      });
      SnackbarUtil.show( 
        'Đã thực hiện',
        _user.isLocked
            ? 'Đã khóa tài khoản ${_user.userName}'
            : 'Đã mở khóa tài khoản ${_user.userName}',
        backgroundColor: _user.isLocked ? Colors.orange : Colors.green,
        colorText: Colors.white,
        
        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isTogglingLock = false);
      SnackbarUtil.show( 'Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isTogglingLock = false);
      SnackbarUtil.show( 'Lỗi', 'Không thể thay đổi trạng thái tài khoản.');
    }
  }

  Future<void> _updateRole(String newRole) async {
    setState(() => _isUpdatingRole = true);
    try {
      await AdminService.updateUserInfo(_user.userId, role: newRole);
      if (!mounted) return;
      setState(() {
        _user = _user.copyWith(role: newRole);
        _isUpdatingRole = false;
      });
      SnackbarUtil.show( 
        'Đã cập nhật',
        'Vai trò đã đổi thành $newRole',
        backgroundColor: Colors.deepPurple,
        colorText: Colors.white,
        
        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isUpdatingRole = false);
      SnackbarUtil.show( 'Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUpdatingRole = false);
      SnackbarUtil.show( 'Lỗi', 'Không thể cập nhật vai trò.');
    }
  }

  Future<void> _updateInfo({
    required String userName,
    required String email,
  }) async {
    setState(() => _isUpdatingInfo = true);
    try {
      await AdminService.updateUserInfo(
        _user.userId,
        userName: userName,
        email: email,
      );
      if (!mounted) return;
      setState(() {
        _user = _user.copyWith(userName: userName, email: email);
        _isUpdatingInfo = false;
      });
      SnackbarUtil.show( 
        'Đã cập nhật',
        'Thông tin tài khoản đã được cập nhật',
        backgroundColor: Colors.deepPurple,
        colorText: Colors.white,
        
        margin: const EdgeInsets.all(16),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isUpdatingInfo = false);
      SnackbarUtil.show( 'Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUpdatingInfo = false);
      SnackbarUtil.show( 'Lỗi', 'Không thể cập nhật thông tin.');
    }
  }

  void _showEditInfoDialog() {
    final formKey = GlobalKey<FormState>();
    final userNameCtrl = TextEditingController(text: _user.userName);
    final emailCtrl = TextEditingController(text: _user.email);
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(
        builder: (_, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Chỉnh sửa thông tin'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: userNameCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tên đăng nhập',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Vui lòng nhập tên đăng nhập';
                    }
                    if (v.trim().length < 3) return 'Tối thiểu 3 ký tự';
                    if (v.trim().contains(' ')) {
                      return 'Không được chứa khoảng trắng';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Vui lòng nhập email';
                    }
                    final re = RegExp(
                      r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$',
                    );
                    if (!re.hasMatch(v.trim())) return 'Email không hợp lệ';
                    return null;
                  },
                ),
              ],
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
                  : () {
                      if (!formKey.currentState!.validate()) return;
                      final newName = userNameCtrl.text.trim();
                      final newEmail = emailCtrl.text.trim();
                      if (newName == _user.userName &&
                          newEmail == _user.email) {
                        Get.back();
                        return;
                      }
                      setD(() => isSaving = true);
                      Get.back();
                      _updateInfo(userName: newName, email: newEmail);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: isSaving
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
        ),
      ),
      barrierDismissible: false,
    );
  }

  Future<void> _deleteUser() async {
    setState(() => _isDeleting = true);
    try {
      await AdminService.deleteUser(_user.userId);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      Get.back(result: {'action': 'deleted', 'userId': _user.userId});
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      SnackbarUtil.show( 'Lỗi', e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      SnackbarUtil.show( 'Lỗi', 'Không thể xóa tài khoản.');
    }
  }

  // ─── DIALOGS ──────────────────────────────────────────────────────────────────

  void _showLockDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              _user.isLocked ? Icons.lock_open : Icons.lock,
              color: _user.isLocked ? Colors.green : Colors.orange,
            ),
            const SizedBox(width: 8),
            Text(_user.isLocked ? 'Mở khóa?' : 'Khóa tài khoản?'),
          ],
        ),
        content: Text(
          _user.isLocked
              ? 'Mở khóa cho ${_user.userName}? Người dùng sẽ đăng nhập được lại.'
              : 'Khóa ${_user.userName}? Người dùng sẽ không thể đăng nhập.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _toggleLock();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _user.isLocked ? Colors.green : Colors.orange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(_user.isLocked ? 'Mở khóa' : 'Khóa'),
          ),
        ],
      ),
    );
  }

  void _showEditRoleDialog() {
    // Normalize to exact values backend accepts: 'user' or 'Organizer'
    String currentRole = _user.role.toLowerCase() == 'organizer'
        ? 'Organizer'
        : 'user';
    String selectedRole = currentRole;
    bool isSaving = false;

    Get.dialog(
      StatefulBuilder(
        builder: (_, setD) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Chỉnh sửa vai trò'),
          content: DropdownButtonFormField<String>(
            initialValue: selectedRole,
            decoration: const InputDecoration(
              labelText: 'Vai trò',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: const [
              DropdownMenuItem(value: 'user', child: Text('user')),
              DropdownMenuItem(value: 'Organizer', child: Text('organizer')),
            ],
            onChanged: (v) => setD(() => selectedRole = v ?? selectedRole),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Get.back(),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: (isSaving || selectedRole == currentRole)
                  ? null
                  : () async {
                      setD(() => isSaving = true);
                      Get.back();
                      await _updateRole(selectedRole);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: isSaving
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
        ),
      ),
      barrierDismissible: false,
    );
  }

  void _showDeleteDialog() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          '⚠️ Xóa tài khoản?',
          style: TextStyle(color: Colors.red),
        ),
        content: Text(
          'Bạn có chắc chắn muốn xóa tài khoản "${_user.userName}"?\n\nHành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _deleteUser();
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

  // ─── BUILD ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    const primaryAmethyst = Color(0xFF7C3AED);
    const textPrimary = Color(0xFF0F172A);
    const borderSlate = Color(0xFFE2E8F0);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _navigateBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: textPrimary, size: 18),
            onPressed: _navigateBack,
          ),
          title: Text(
            _user.userName,
            style: const TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          actions: [
            if (!_isSelf)
              _isUpdatingInfo
                  ? const Padding(
                      padding: EdgeInsets.all(14),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primaryAmethyst,
                        ),
                      ),
                    )
                  : IconButton(
                      icon: const Icon(
                        Icons.manage_accounts_outlined,
                        color: textPrimary,
                      ),
                      onPressed: _showEditInfoDialog,
                      tooltip: 'Chỉnh sửa thông tin',
                    ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Column(
              children: [
                TabBar(
                  controller: _tabController,
                  labelColor: primaryAmethyst,
                  unselectedLabelColor: const Color(0xFF64748B),
                  indicatorColor: primaryAmethyst,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                  tabs: _tabs.map((t) => Tab(text: t)).toList(),
                ),
                Container(color: borderSlate, height: 1),
              ],
            ),
          ),
        ),
        body: Column(
          children: [
            _buildProfileHeader(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildProfileTab(),
                  _buildTicketsTab(),
                  _buildEventsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────────────────────────

  Widget _buildProfileHeader() {
    const primaryAmethyst = Color(0xFF7C3AED);
    const textPrimary = Color(0xFF0F172A);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              _buildAvatarWithLock(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _user.userName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: textPrimary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_isSelf) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F3FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'Bạn',
                              style: TextStyle(
                                fontSize: 10,
                                color: primaryAmethyst,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _user.email,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _roleBadge(_user.role),
                        const SizedBox(width: 6),
                        _lockBadge(_user.isLocked),
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Toggle lock
                  if (!_isSelf)
                    _isTogglingLock
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: primaryAmethyst),
                          )
                        : IconButton(
                            onPressed: _showLockDialog,
                            icon: Icon(
                              _user.isLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                              color: _user.isLocked ? Colors.green.shade600 : Colors.orange.shade600,
                            ),
                            tooltip: _user.isLocked ? 'Mở khóa' : 'Khóa',
                          ),
                  // Edit role
                  _isUpdatingRole
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: primaryAmethyst),
                        )
                      : IconButton(
                          onPressed: _showEditRoleDialog,
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: primaryAmethyst,
                          ),
                          tooltip: 'Đổi vai trò',
                        ),
                  // Delete
                  if (!_isSelf)
                    _isDeleting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                          )
                        : IconButton(
                            onPressed: _showDeleteDialog,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.red.shade500,
                            ),
                            tooltip: 'Xóa tài khoản',
                          ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarWithLock() {
    const primaryAmethyst = Color(0xFF7C3AED);
    return Stack(
      children: [
        CircleAvatar(
          radius: 30,
          backgroundColor: const Color(0xFFF5F3FF),
          child: Text(
            _user.userName.isNotEmpty ? _user.userName[0].toUpperCase() : 'U',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: primaryAmethyst,
            ),
          ),
        ),
        if (_user.isLocked)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.lock_rounded, size: 12, color: Colors.red.shade600),
            ),
          ),
      ],
    );
  }

  Widget _roleBadge(String role) {
    final isOrg = role.toLowerCase() == 'organizer';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isOrg ? const Color(0xFFFFF7ED) : const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOrg ? const Color(0xFFFFEDD5) : const Color(0xFFDBEAFE),
        ),
      ),
      child: Text(
        role,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: isOrg ? const Color(0xFFEA580C) : const Color(0xFF2563EB),
        ),
      ),
    );
  }

  Widget _lockBadge(bool locked) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: locked ? Colors.red.shade50 : Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: locked ? Colors.red.shade100 : Colors.green.shade100,
        ),
      ),
      child: Text(
        locked ? 'Đã khóa' : 'Hoạt động',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: locked ? Colors.red.shade700 : Colors.green.shade700,
        ),
      ),
    );
  }

  // ─── PROFILE TAB ──────────────────────────────────────────────────────────────

  Widget _buildProfileTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _infoCard('Thông tin cơ bản', [
            _infoRow('Tên đăng nhập', _user.userName, Icons.person_outline_rounded),
            _divider(),
            _infoRow('Email', _user.email, Icons.email_outlined),
            _divider(),
            _infoRow('Vai trò', _user.role, Icons.badge_outlined),
            _divider(),
            _infoRow(
              'Trạng thái',
              _user.isLocked ? 'Đã khóa' : 'Hoạt động',
              _user.isLocked ? Icons.lock_outline_rounded : Icons.check_circle_outline_rounded,
            ),
          ]),
          const SizedBox(height: 16),
          _infoCard('Thời gian hoạt động', [
            _infoRow(
              'Ngày đăng ký',
              _fmtFull(_user.createdDate),
              Icons.calendar_today_rounded,
            ),
            _divider(),
            _infoRow(
              'Lần đăng nhập cuối',
              _user.lastLoginDate != null
                  ? _fmtFull(_user.lastLoginDate!)
                  : 'Chưa đăng nhập',
              Icons.access_time_rounded,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _infoCard(String title, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.deepPurple,
                letterSpacing: 0.3,
              ),
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[500]),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Divider _divider() =>
      Divider(height: 1, indent: 16, endIndent: 16, color: Colors.grey[100]);

  // ─── TICKETS TAB ──────────────────────────────────────────────────────────────

  Widget _buildTicketsTab() {
    if (_isLoadingTickets) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_ticketsError != null) {
      return _tabErrorState(_ticketsError!, _fetchTickets);
    }
    if (_tickets.isEmpty) {
      return _emptyState(
        Icons.confirmation_number_outlined,
        'Chưa có lịch sử đăng ký sự kiện',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _tickets.length,
      itemBuilder: (_, i) => _ticketCard(_tickets[i]),
    );
  }

  Widget _ticketCard(dynamic t) {
    final eventTitle = (t['eventTitle'] as String?) ?? 'Sự kiện không tên';
    final regId = t['registrationId'] ?? t['id'];
    final status = (t['eventStatus'] as String?) ?? '';
    final regDate = t['registrationDate'];
    final eventStart = t['eventStartTime'];
    final eventEnd = t['eventEndTime'];
    final location = (t['eventLocation'] as String?) ?? '';

    // Parse dates
    DateTime? regDt;
    DateTime? startDt;
    DateTime? endDt;
    if (regDate != null) {
      try { regDt = DateTime.parse(regDate.toString()).toLocal(); } catch (_) {}
    }
    if (eventStart != null) {
      try { startDt = DateTime.parse(eventStart.toString()).toLocal(); } catch (_) {}
    }
    if (eventEnd != null) {
      try { endDt = DateTime.parse(eventEnd.toString()).toLocal(); } catch (_) {}
    }

    String dynamicStatus = status;
    if (startDt != null && endDt != null) {
      final now = DateTime.now();
      if (now.isBefore(startDt)) {
        dynamicStatus = 'Sắp diễn ra';
      } else if (now.isAfter(endDt)) {
        dynamicStatus = 'Đã kết thúc';
      } else {
        dynamicStatus = 'Đang diễn ra';
      }
    }

    // Xác định màu theo trạng thái
    final statusLow = dynamicStatus.toLowerCase();
    final isUpcoming = statusLow.contains('sắp') || statusLow.contains('upcoming');
    final isOngoing = statusLow.contains('đang') || statusLow.contains('ongoing');
    Color accentColor;
    String statusLabel;
    IconData statusIcon;
    if (isUpcoming) {
      accentColor = const Color(0xFF3B82F6);
      statusLabel = 'Sắp diễn ra';
      statusIcon = Icons.schedule_rounded;
    } else if (isOngoing) {
      accentColor = const Color(0xFF10B981);
      statusLabel = 'Đang diễn ra';
      statusIcon = Icons.radio_button_checked_rounded;
    } else {
      accentColor = const Color(0xFF94A3B8);
      statusLabel = 'Đã kết thúc';
      statusIcon = Icons.check_circle_outline_rounded;
    }

    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            // ── TOP: calendar block + event info ──
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Calendar date block (bên trái)
                  Container(
                  width: 72,
                  color: accentColor,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (startDt != null) ...[
                        Text(
                          startDt.day.toString(),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            height: 1,
                          ),
                        ),
                        Text(
                          months[startDt.month - 1],
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          startDt.year.toString(),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white60,
                          ),
                        ),
                      ] else
                        const Icon(Icons.event, color: Colors.white, size: 28),
                    ],
                  ),
                ),
                // Event info (bên phải)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status badge
                        Row(
                          children: [
                            Icon(statusIcon, size: 11, color: accentColor),
                            const SizedBox(width: 4),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        // Tên sự kiện
                        Text(
                          eventTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        // Địa điểm
                        if (location.isNotEmpty)
                          _eventMetaSmall(Icons.location_on_outlined, location),
                        // Thời gian
                        if (startDt != null)
                          _eventMetaSmall(
                            Icons.access_time_rounded,
                            '${_fmtTime(startDt)}${endDt != null ? ' – ${_fmtTime(endDt)}' : ''}',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            ),
            // ── BOTTOM: registration info strip ──
            Container(
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.06),
                border: Border(
                  top: BorderSide(
                    color: accentColor.withValues(alpha: 0.15),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  // Ticket icon
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 14,
                    color: accentColor,
                  ),
                  const SizedBox(width: 6),
                  // Mã đăng ký
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '#${regId ?? 'N/A'}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Mã đăng ký',
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                  const Spacer(),
                  // Ngày đăng ký
                  Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(
                    regDt != null
                        ? 'ĐK: ${_fmtDate(regDt)} ${_fmtTime(regDt)}'
                        : 'Chưa rõ ngày đăng ký',
                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── EVENTS TAB ───────────────────────────────────────────────────────────────

  Widget _buildEventsTab() {
    if (_isLoadingEvents) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_eventsError != null) {
      return _tabErrorState(_eventsError!, _fetchEvents);
    }
    if (_events.isEmpty) {
      return _emptyState(
        Icons.event_busy_outlined,
        'Chưa có sự kiện đã kết thúc nào',
        subtitle: 'Những sự kiện user đã tham gia và đã kết thúc sẽ hiện thị tại đây',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _events.length,
      itemBuilder: (_, i) => _eventCard(_events[i]),
    );
  }

  Widget _eventCard(dynamic e) {
    final title = (e['eventTitle'] as String?) ?? 'Sự kiện không tên';
    final location = (e['eventLocation'] as String?) ?? '';
    final status = (e['eventStatus'] as String?) ?? '';
    final startTime = e['eventStartTime'];
    final endTime = e['eventEndTime'];
    // Parse start date for the calendar display
    DateTime? startDt;
    DateTime? endDt;
    if (startTime != null) {
      try { startDt = DateTime.parse(startTime.toString()).toLocal(); } catch (_) {}
    }
    if (endTime != null) {
      try { endDt = DateTime.parse(endTime.toString()).toLocal(); } catch (_) {}
    }

    String dynamicStatus = status;
    if (startDt != null && endDt != null) {
      final now = DateTime.now();
      if (now.isBefore(startDt)) {
        dynamicStatus = 'Sắp diễn ra';
      } else if (now.isAfter(endDt)) {
        dynamicStatus = 'Đã kết thúc';
      } else {
        dynamicStatus = 'Đang diễn ra';
      }
    }

    final isUpcoming = dynamicStatus.toLowerCase().contains('upcoming') ||
        dynamicStatus.toLowerCase().contains('sắp');
    final isOngoing = dynamicStatus.toLowerCase().contains('ongoing') ||
        dynamicStatus.toLowerCase().contains('đang');

    Color accentColor;
    String statusLabel;
    IconData statusIcon;
    if (isUpcoming) {
      accentColor = const Color(0xFF3B82F6); // blue
      statusLabel = 'Sắp diễn ra';
      statusIcon = Icons.schedule_rounded;
    } else if (isOngoing) {
      accentColor = const Color(0xFF10B981); // green
      statusLabel = 'Đang diễn ra';
      statusIcon = Icons.radio_button_checked_rounded;
    } else {
      accentColor = const Color(0xFF94A3B8); // grey
      statusLabel = 'Đã kết thúc';
      statusIcon = Icons.check_circle_outline_rounded;
    }

    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left: Calendar date block
            Container(
              width: 70,
              color: accentColor,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (startDt != null) ...[
                    Text(
                      startDt.day.toString(),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                    Text(
                      months[startDt.month - 1],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      startDt.year.toString(),
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.white60,
                      ),
                    ),
                  ] else
                    const Icon(Icons.event, color: Colors.white, size: 28),
                ],
              ),
            ),
            // Right: Event info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status badge + title
                    Row(
                      children: [
                        Icon(statusIcon, size: 12, color: accentColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: accentColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    // Thời gian
                    if (startDt != null)
                      _eventMetaSmall(
                        Icons.access_time_rounded,
                        '${_fmtTime(startDt)}${endDt != null ? ' – ${_fmtTime(endDt)}' : ''}',
                      ),
                    // Địa điểm
                    if (location.isNotEmpty)
                      _eventMetaSmall(Icons.location_on_outlined, location),
                    // Ngày kết thúc (nếu khác ngày)
                    if (endDt != null && startDt != null &&
                        (endDt.day != startDt.day || endDt.month != startDt.month))
                      _eventMetaSmall(
                        Icons.event_available_rounded,
                        'Kết thúc: ${_fmtDate(endDt)}',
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

  Widget _eventMetaSmall(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(icon, size: 12, color: Colors.grey[500]),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }


  // ─── HELPERS ──────────────────────────────────────────────────────────────────

  Widget _tabErrorState(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade300),
            const SizedBox(height: 12),
            Text(
              message,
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

  Widget _emptyState(IconData icon, String message, {String? subtitle}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey[400]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _fmtFull(DateTime d) {
    final months = [
      'Thg 1', 'Thg 2', 'Thg 3', 'Thg 4', 'Thg 5', 'Thg 6',
      'Thg 7', 'Thg 8', 'Thg 9', 'Thg 10', 'Thg 11', 'Thg 12',
    ];
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$hh:$mm • ${d.day} ${months[d.month - 1]} ${d.year}';
  }


  /// Định dạng chỉ ngày: "4 Thg 6 2026"
  String _fmtDate(DateTime d) {
    final months = [
      'Thg 1', 'Thg 2', 'Thg 3', 'Thg 4', 'Thg 5', 'Thg 6',
      'Thg 7', 'Thg 8', 'Thg 9', 'Thg 10', 'Thg 11', 'Thg 12',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  /// Định dạng chỉ giờ: "14:30"
  String _fmtTime(DateTime d) {
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
}
