import 'dart:io';

void main() {
  final dir = Directory('d:/code/demo_LTDD/eventticket/lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));
  
  for (final file in files) {
    if (file.path.contains('snackbar_util.dart')) continue;
    String content = file.readAsStringSync();
    if (content.contains('Get.snackbar(snackPosition: SnackPosition.TOP,')) {
      content = content.replaceAll('Get.snackbar(snackPosition: SnackPosition.TOP,', 'SnackbarUtil.show(');
      
      if (!content.contains('snackbar_util.dart')) {
        // Find the last import and insert after it
        final lines = content.split('\n');
        int lastImportIndex = -1;
        for (int i = 0; i < lines.length; i++) {
          if (lines[i].trim().startsWith('import ')) {
            lastImportIndex = i;
          }
        }
        
        if (lastImportIndex != -1) {
          lines.insert(lastImportIndex + 1, "import 'package:eventticket/core/utils/snackbar_util.dart';");
          content = lines.join('\n');
        }
      }
      
      file.writeAsStringSync(content);
      print('Updated ${file.path}');
    }
  }
}
