import 'dart:io';

void main() {
  final dir = Directory('d:/code/demo_LTDD/eventticket/lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
  
  final regex = RegExp(r'ScaffoldMessenger\.of\(\s*context\s*,?\s*\)\.showSnackBar\(\s*(?:const\s+)?SnackBar\(\s*content:\s*Text\((.*?)\)(?:,\s*backgroundColor:\s*.*?)?\s*\),?\s*\);?', multiLine: true, dotAll: true);

  for (final file in files) {
    if (file.path.contains('snackbar_util.dart')) continue;
    String content = file.readAsStringSync();
    bool modified = false;

    if (regex.hasMatch(content)) {
      content = content.replaceAllMapped(regex, (match) {
        String msg = match.group(1)!;
        String title = "'Thông báo'";
        
        // Remove emoji prefixes from msg and determine title
        if (msg.startsWith('"❌ ') || msg.startsWith("'❌ ")) {
           msg = msg.replaceFirst('❌ ', '');
           title = "'Lỗi'";
        } else if (msg.startsWith('"✅ ') || msg.startsWith("'✅ ")) {
           msg = msg.replaceFirst('✅ ', '');
           title = "'Thành công'";
        } else if (msg.startsWith('"⚠️ ') || msg.startsWith("'⚠️ ")) {
           msg = msg.replaceFirst('⚠️ ', '');
           title = "'Cảnh báo'";
        }

        return 'SnackbarUtil.show($title, $msg);';
      });
      modified = true;
    }

    if (modified) {
      if (!content.contains('snackbar_util.dart')) {
        final lines = content.split('\n');
        int lastImportIndex = -1;
        for (int i = 0; i < lines.length; i++) {
          if (lines[i].trim().startsWith('import ')) {
            lastImportIndex = i;
          }
        }
        if (lastImportIndex != -1) {
          lines.insert(lastImportIndex + 1, "import 'package:event_ticket_app/core/utils/snackbar_util.dart';");
          content = lines.join('\n');
        }
      }
      file.writeAsStringSync(content);
      print('Updated ${file.path}');
    }
  }
}
