import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';

class AdminUserListScreen extends StatefulWidget {
  const AdminUserListScreen({super.key});

  @override
  State<AdminUserListScreen> createState() => _AdminUserListScreenState();
}

// Enum cho các kiểu sắp xếp
enum UserSortType { roleAdminFirst, roleCustomerFirst, nameAZ, nameZA }

class _AdminUserListScreenState extends State<AdminUserListScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _users = [];

  // --- BIẾN MỚI CHO TÌM KIẾM & SẮP XẾP ---
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  UserSortType _currentSort = UserSortType.roleAdminFirst;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // 1. LẤY DANH SÁCH USER (Chỉ lấy dữ liệu, việc sắp xếp để UI lo)
  Future<void> _fetchUsers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final users = await _apiService.getAllUsers();
      if (mounted) setState(() => _users = users);
    } catch (e) {
      print("Lỗi load users: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- LOGIC LỌC VÀ SẮP XẾP ---
  List<Map<String, dynamic>> _getFilteredAndSortedUsers() {
    // 1. Lọc (Search)
    List<Map<String, dynamic>> filtered = _users.where((user) {
      final query = _searchQuery.toLowerCase();
      final name = (user['fullName'] ?? '').toString().toLowerCase();
      final email = (user['email'] ?? '').toString().toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();

    // 2. Sắp xếp (Sort)
    filtered.sort((a, b) {
      final roleA = a['role'] ?? 'Customer';
      final roleB = b['role'] ?? 'Customer';
      final nameA = (a['fullName'] ?? '').toString();
      final nameB = (b['fullName'] ?? '').toString();

      switch (_currentSort) {
        case UserSortType.nameAZ:
          return nameA.compareTo(nameB);
        case UserSortType.nameZA:
          return nameB.compareTo(nameA);
        case UserSortType.roleCustomerFirst:
        // Customer -> User -> Admin
          int score(String r) => (r == 'Admin') ? 2 : (r == 'User' ? 1 : 0);
          return score(roleA).compareTo(score(roleB));
        case UserSortType.roleAdminFirst:
        default:
        // Admin -> User -> Customer (Mặc định)
          int score(String r) => (r == 'Admin') ? 0 : (r == 'User' ? 1 : 2);
          int compare = score(roleA).compareTo(score(roleB));
          // Nếu cùng quyền thì xếp tên A-Z
          return compare != 0 ? compare : nameA.compareTo(nameB);
      }
    });

    return filtered;
  }

  // 2. XÓA USER (ĐỢI 5 GIÂY)
  Future<void> _deleteUser(String userId, String userName) async {
    final token = Provider.of<AuthProvider>(context, listen: false).user?.token;
    final currentUserId = Provider.of<AuthProvider>(context, listen: false).userId;

    if (userId == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Không thể xóa chính mình!")));
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _DeleteConfirmDialog(userName: userName),
    );

    if (confirm != true) return;

    if (!mounted) return;
    showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

    try {
      final success = await _apiService.deleteUser(userId, token);

      if (!mounted) return;
      Navigator.pop(context);

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã xóa thành công!"), backgroundColor: Colors.green));
        _fetchUsers();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi khi xóa!"), backgroundColor: Colors.red));
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi exception: $e")));
    }
  }

  // 3. SỬA QUYỀN (CẦN MẬT KHẨU)
  Future<void> _editUserRole(String userId, String currentRole, String userName) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.user?.token;
    final currentUserId = authProvider.userId;

    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi xác thực: Vui lòng đăng nhập lại!")));
      return;
    }

    if (userId == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Không thể tự sửa quyền chính mình!")));
      return;
    }

    final passController = TextEditingController();
    final bool? verified = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Xác thực Admin"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Nhập mật khẩu của bạn để tiếp tục:"),
            const SizedBox(height: 10),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Mật khẩu", border: OutlineInputBorder()),
            )
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text("Hủy")),
          FilledButton(
            onPressed: () async {
              if (passController.text.isEmpty) return;
              Navigator.pop(dialogContext, false);

              showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));

              bool ok = await _apiService.verifyPassword(passController.text, token);

              if (!mounted) return;
              Navigator.pop(context);

              if (ok) {
                _showRoleSelector(userId, currentRole, userName, token);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Mật khẩu sai!"), backgroundColor: Colors.red));
              }
            },
            child: const Text("Xác nhận"),
          )
        ],
      ),
    );
  }

  void _showRoleSelector(String userId, String currentRole, String userName, String token) {
    String? selected = currentRole;
    final parentContext = context;

    showDialog(
      context: parentContext,
      builder: (dialogContext) => StatefulBuilder(
        builder: (innerContext, setStateDialog) {
          return AlertDialog(
            title: Text("Cấp quyền: $userName"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: ["Admin", "User", "Customer"].map((r) {
                return RadioListTile<String>(
                  title: Text(r),
                  subtitle: Text(r == "Admin" ? "Quản trị viên" : (r == "User" ? "Nhân viên" : "Khách hàng")),
                  value: r,
                  groupValue: selected,
                  onChanged: (val) => setStateDialog(() => selected = val),
                );
              }).toList(),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Hủy")),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);

                  if (selected != null && selected != currentRole) {
                    if (!mounted) return;
                    showDialog(
                        context: parentContext,
                        barrierDismissible: false,
                        builder: (_) => const Center(child: CircularProgressIndicator())
                    );

                    try {
                      bool ok = await _apiService.updateUserRole(userId, selected!, token);

                      if (!mounted) return;
                      Navigator.pop(parentContext);

                      if (ok) {
                        ScaffoldMessenger.of(parentContext).showSnackBar(const SnackBar(content: Text("Cập nhật quyền thành công!"), backgroundColor: Colors.green));
                        _fetchUsers();
                      } else {
                        ScaffoldMessenger.of(parentContext).showSnackBar(const SnackBar(content: Text("Lỗi cập nhật quyền!"), backgroundColor: Colors.red));
                      }
                    } catch (e) {
                      if (mounted) Navigator.pop(parentContext);
                      if (mounted) ScaffoldMessenger.of(parentContext).showSnackBar(SnackBar(content: Text("Lỗi: $e"), backgroundColor: Colors.red));
                    }
                  }
                },
                child: const Text("Lưu"),
              )
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Lấy danh sách đã lọc & sắp xếp để hiển thị
    final displayUsers = _getFilteredAndSortedUsers();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Quản lý người dùng", style: TextStyle(fontWeight: FontWeight.bold)),
            if (!_isLoading) Text("${displayUsers.length} kết quả", style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
        actions: [
          // NÚT SẮP XẾP
          PopupMenuButton<UserSortType>(
            icon: const Icon(Icons.sort),
            tooltip: "Sắp xếp",
            onSelected: (val) => setState(() => _currentSort = val),
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: UserSortType.roleAdminFirst,
                child: Row(children: [Icon(Icons.admin_panel_settings, size: 18), SizedBox(width: 8), Text("Admin trước")]),
              ),
              const PopupMenuItem(
                value: UserSortType.roleCustomerFirst,
                child: Row(children: [Icon(Icons.person_outline, size: 18), SizedBox(width: 8), Text("Khách hàng trước")]),
              ),
              const PopupMenuItem(
                value: UserSortType.nameAZ,
                child: Row(children: [Icon(Icons.sort_by_alpha, size: 18), SizedBox(width: 8), Text("Tên: A -> Z")]),
              ),
              const PopupMenuItem(
                value: UserSortType.nameZA,
                child: Row(children: [Icon(Icons.sort_by_alpha, size: 18), SizedBox(width: 8), Text("Tên: Z -> A")]),
              ),
            ],
          )
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchUsers,
        child: Column(
          children: [
            // THANH TÌM KIẾM
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: "Tìm tên, email...",
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = "");
                      FocusScope.of(context).unfocus();
                    },
                  ) : null,
                  filled: true,
                  fillColor: isDark ? Colors.grey.withOpacity(0.1) : Colors.grey[200],
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
            ),

            // DANH SÁCH USER
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : displayUsers.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search_off, size: 60, color: Colors.grey.withOpacity(0.5)),
                    const SizedBox(height: 16),
                    Text(_searchQuery.isEmpty ? "Chưa có người dùng nào" : "Không tìm thấy kết quả"),
                  ],
                ),
              )
                  : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                itemCount: displayUsers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final user = displayUsers[index];
                  final String role = user['role'] ?? "Customer";
                  final bool isAdmin = role == "Admin";
                  final bool isUser = role == "User";

                  final String name = user['fullName'] ?? "Không tên";
                  final String email = user['email'] ?? "Không email";
                  final String id = user['id'];

                  Color roleColor = Colors.blue;
                  IconData roleIcon = Icons.person;
                  if (isAdmin) { roleColor = Colors.red; roleIcon = Icons.admin_panel_settings; }
                  else if (isUser) { roleColor = Colors.orange; roleIcon = Icons.badge; }

                  return Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: roleColor.withOpacity(0.1),
                        child: Icon(roleIcon, color: roleColor),
                      ),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(email, style: const TextStyle(fontSize: 12)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: roleColor, borderRadius: BorderRadius.circular(6)),
                            child: Text(role.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () => _editUserRole(id, role, name),
                            tooltip: "Sửa quyền",
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteUser(id, name),
                            tooltip: "Xóa tài khoản",
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Widget Dialog đếm ngược 5 giây
class _DeleteConfirmDialog extends StatefulWidget {
  final String userName;
  const _DeleteConfirmDialog({required this.userName});

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  int _countdown = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Xác nhận xóa"),
      content: Text("Bạn có chắc muốn xóa tài khoản '${widget.userName}'?\nHành động này không thể hoàn tác."),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Hủy"),
        ),
        FilledButton(
          onPressed: _countdown == 0 ? () => Navigator.pop(context, true) : null,
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          child: Text(_countdown > 0 ? "Đợi (${_countdown}s)" : "Xóa vĩnh viễn"),
        ),
      ],
    );
  }
}