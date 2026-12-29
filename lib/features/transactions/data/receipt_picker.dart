import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

final receiptPickerProvider = Provider((_) => ReceiptPicker());

final interruptedReceiptProvider = FutureProvider<bool>(
  (ref) => ref.watch(receiptPickerProvider).discardInterruptedPick(),
  retry: (_, _) => null,
);

class ReceiptPicker {
  ReceiptPicker({
    ImagePicker? picker,
    Future<Directory> Function()? temporaryDirectory,
  }) : _picker = picker ?? ImagePicker(),
       _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final ImagePicker _picker;
  final Future<Directory> Function() _temporaryDirectory;

  Future<bool> discardInterruptedPick() async {
    if (!Platform.isAndroid) return false;
    return discardLostSelection();
  }

  Future<bool> discardLostSelection() async {
    final response = await _picker.retrieveLostData();
    if (response.isEmpty) return false;

    // A restarted process no longer has the original owner and draft
    // context. Never preview or upload a recovered file from that picker.
    final cache = await (await _temporaryDirectory()).resolveSymbolicLinks();
    final single = response.file;
    for (final photo in response.files ?? [?single]) {
      await _discardCacheCopy(File(photo.path), cache);
    }
    return true;
  }

  Future<Uint8List?> pick({required bool camera}) async {
    final cache = await (await _temporaryDirectory()).resolveSymbolicLinks();
    final photo = await _picker.pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (photo == null) return null;
    final file = File(photo.path);
    try {
      if (await photo.length() > 10 * 1024 * 1024) {
        throw const FormatException();
      }
      final bytes = await photo.readAsBytes();
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      final png =
          bytes.length >= 8 &&
          String.fromCharCodes(bytes.take(8)) == '\x89PNG\r\n\x1a\n';
      if (!jpeg && !png) throw const FormatException();
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final info = await ui.ImageDescriptor.encoded(buffer);
        try {
          if (info.width * info.height > 20000000) {
            throw const FormatException();
          }
        } finally {
          info.dispose();
        }
      } finally {
        buffer.dispose();
      }
      return bytes;
    } finally {
      await _discardCacheCopy(file, cache);
    }
  }

  Future<void> _discardCacheCopy(File file, String cache) async {
    // Only discard the picker's temporary copy in the app's own cache.
    if (await file.exists() &&
        (await file.resolveSymbolicLinks()).startsWith('$cache/')) {
      await file.delete();
    }
  }
}
