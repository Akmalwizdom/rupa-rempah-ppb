import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

Future<String?> saveExcelFile(String fileName, Uint8List bytes) =>
    FilePicker.platform.saveFile(
      dialogTitle: 'Simpan laporan Excel',
      fileName: fileName,
      bytes: bytes,
    );
