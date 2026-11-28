import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class FileStorageService {
  final String baseDir;
  final Uuid _uuid = const Uuid();

  FileStorageService({this.baseDir = 'uploads/cvs'});

  // Salva i byte su disco e restituisce il percorso relativo salvato
  Future<String> saveCv(List<int> bytes, String originalFileName) async {
    final dir = Directory(baseDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }

    final ext = p.extension(originalFileName).toLowerCase();
    final safeExt = ext.isNotEmpty ? ext : '.pdf';
    final fileName = '${_uuid.v4()}$safeExt';
    final fullPath = p.join(baseDir, fileName);

    final file = File(fullPath);
    await file.writeAsBytes(bytes, flush: true);

    return fullPath;
  }

  // Legge i byte del CV dal disco, restituendo null se il file non esiste
  Future<List<int>?> readCv(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return null;
    }
    return file.readAsBytes();
  }

  // Elimina il file CV dal disco se presente
  Future<void> deleteCv(String filePath) async {
    if (filePath.trim().isEmpty) return;
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }
}