import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';
import 'package:path_provider/path_provider.dart';

class DatasetService {
  static const rootFolderName = 'WasteNet_Dataset';
  late Directory _root;

  Future<void> initialize() async {
    final documents = await getApplicationDocumentsDirectory();
    _root = Directory('${documents.path}/$rootFolderName');
    await _root.create(recursive: true);
    for (final category in ['PLASTIC', 'PAPER', 'METAL', 'ORGANIC']) {
      await Directory('${_root.path}/$category').create(recursive: true);
    }
  }

  Directory categoryDirectory(String category) =>
      Directory('${_root.path}/$category');

  Future<int> countFor(String category) async {
    final dir = categoryDirectory(category);
    if (!await dir.exists()) return 0;
    return dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.jpg'))
        .length;
  }

  Future<int> totalCount() async {
    var total = 0;
    for (final category in ['PLASTIC', 'PAPER', 'METAL', 'ORGANIC']) {
      total += await countFor(category);
    }
    return total;
  }

  Future<File> savePhoto({
    required String category,
    required List<int> bytes,
  }) async {
    final dir = categoryDirectory(category);
    await dir.create(recursive: true);
    final next = (await countFor(category)) + 1;
    final filename = '${category.toLowerCase()}_${next.toString().padLeft(6, '0')}.jpg';
    final file = File('${dir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<String?> exportZip() async {
    final archive = Archive();
    for (final category in ['PLASTIC', 'PAPER', 'METAL', 'ORGANIC']) {
      final dir = categoryDirectory(category);
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(recursive: false)) {
        if (entity is File && entity.path.toLowerCase().endsWith('.jpg')) {
          final bytes = await entity.readAsBytes();
          final filename = entity.uri.pathSegments.last;
          archive.addFile(ArchiveFile(
            '$rootFolderName/$category/$filename',
            bytes.length,
            bytes,
          ));
        }
      }
    }

    if (archive.isEmpty) return null;

    final encoded = ZipEncoder().encode(archive);
    if (encoded == null || encoded.isEmpty) {
      throw Exception('The ZIP file could not be created.');
    }

    final temp = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final zip = File('${temp.path}/WasteNet_Dataset_$stamp.zip');
    await zip.writeAsBytes(encoded, flush: true);

    final params = SaveFileDialogParams(
      sourceFilePath: zip.path,
      fileName: 'WasteNet_Dataset_$stamp.zip',
    );
    return FlutterFileDialog.saveFile(params: params);
  }
}
