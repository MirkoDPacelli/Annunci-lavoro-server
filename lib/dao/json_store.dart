import 'dart:convert';
import 'dart:io';

typedef JsonMap = Map<String, dynamic>;
typedef JsonList = List<JsonMap>;

class JsonStore {
  final String filePath;

  const JsonStore(this.filePath);

  Future<JsonList> readAll() async {
    final file = File(filePath);
    if (!await file.exists()) {
      return [];
    }

    final content = await file.readAsString();
    if (content.trim().isEmpty) {
      return [];
    }

    final decoded = jsonDecode(content);
    if (decoded is! List) {
      return [];
    }

    return decoded.cast<JsonMap>();
  }

  Future<void> writeAll(JsonList items) async {
    final file = File(filePath);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }

    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(items), flush: true);
  }
}
