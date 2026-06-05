import 'dart:io';

void main() {
  final file = File('d:/code/demo_LTDD/eventticket/lib/features/events/screens/event_detail_screen.dart');
  String content = file.readAsStringSync();

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*const\s*SnackBar\(\s*content:\s*Text\('⚠️ Token không tồn tại\. Vui lòng đăng nhập lại\.'\),\s*\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Cảnh báo', 'Token không tồn tại. Vui lòng đăng nhập lại.');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*SnackBar\(content:\s*Text\('❌ Lỗi parse dữ liệu: \$parseError'\)\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Lỗi', 'Lỗi parse dữ liệu: \$parseError');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*SnackBar\(\s*content:\s*Text\('❌ Lỗi \$\{response\.statusCode\}: \$\{response\.body\}'\),\s*\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Lỗi', 'Lỗi \${response.statusCode}: \${response.body}');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(\s*context,\s*\)\.showSnackBar\(SnackBar\(content:\s*Text\('Lỗi: \$e'\)\)\);", multiLine: true),
    "SnackbarUtil.show('Lỗi', 'Lỗi: \$e');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(\s*context,\s*\)\.showSnackBar\(const\s*SnackBar\(content:\s*Text\('✅ Cập nhật thành công'\)\)\);", multiLine: true),
    "SnackbarUtil.show('Thành công', 'Cập nhật thành công');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(\s*context,\s*\)\.showSnackBar\(const\s*SnackBar\(content:\s*Text\('❌ Cập nhật thất bại'\)\)\);", multiLine: true),
    "SnackbarUtil.show('Lỗi', 'Cập nhật thất bại');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(\s*context,\s*\)\.showSnackBar\(const\s*SnackBar\(content:\s*Text\('✅ Sự kiện đã bị xóa'\)\)\);", multiLine: true),
    "SnackbarUtil.show('Thành công', 'Sự kiện đã bị xóa');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*SnackBar\(content:\s*Text\('❌ Lỗi khi xóa: \$\{response\.statusCode\}'\)\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Lỗi', 'Lỗi khi xóa: \${response.statusCode}');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*const\s*SnackBar\(\s*content:\s*Text\(\s*'❌ Vui lòng chọn cả ngày bắt đầu và kết thúc',\s*\),\s*backgroundColor:\s*Colors\.red,\s*\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Thông báo', 'Vui lòng chọn cả ngày bắt đầu và kết thúc');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*const\s*SnackBar\(\s*content:\s*Text\(\s*'❌ Ngày bắt đầu phải trước ngày kết thúc',\s*\),\s*backgroundColor:\s*Colors\.red,\s*\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Thông báo', 'Ngày bắt đầu phải trước ngày kết thúc');"
  );

  content = content.replaceAll(
    RegExp(r"ScaffoldMessenger\.of\(context\)\.showSnackBar\(\s*const\s*SnackBar\(\s*content:\s*Text\(\s*'❌ Ngày bắt đầu và kết thúc không được giống nhau',\s*\),\s*backgroundColor:\s*Colors\.red,\s*\),\s*\);", multiLine: true),
    "SnackbarUtil.show('Thông báo', 'Ngày bắt đầu và kết thúc không được giống nhau');"
  );

  if (!content.contains('snackbar_util.dart')) {
    final lines = content.split('\n');
    int lastImportIndex = -1;
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].trim().startsWith('import ')) {
        lastImportIndex = i;
      }
    }
    if (lastImportIndex != -1) {
      lines.insert(lastImportIndex + 1, "import '../../../core/utils/snackbar_util.dart';");
      content = lines.join('\n');
    }
  }

  file.writeAsStringSync(content);
  print('Updated event_detail_screen.dart');
}
