import 'dart:io';

import 'package:cakar/features/transactions/data/receipt_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _LostPicker extends ImagePicker {
  _LostPicker(this.response);

  final LostDataResponse response;

  @override
  Future<LostDataResponse> retrieveLostData() async => response;
}

void main() {
  test('discards only recovered copies inside the app cache', () async {
    final sandbox = await Directory.systemTemp.createTemp();
    addTearDown(() => sandbox.delete(recursive: true));
    final cache = await Directory('${sandbox.path}/cache').create();
    final scratch = await File('${cache.path}/photo.png').create();
    final source = await File('${sandbox.path}/original.png').create();
    final link = await Link('${cache.path}/link.png').create(source.path);

    final picker = ReceiptPicker(
      temporaryDirectory: () async => cache,
      picker: _LostPicker(
        LostDataResponse(
          files: [XFile(scratch.path), XFile(source.path), XFile(link.path)],
        ),
      ),
    );

    expect(await picker.discardLostSelection(), isTrue);
    expect(await scratch.exists(), isFalse);
    expect(await source.exists(), isTrue);
  });

  test('an ordinary startup leaves the cache untouched', () async {
    final picker = ReceiptPicker(
      temporaryDirectory: () async => throw StateError('unexpected cache IO'),
      picker: _LostPicker(LostDataResponse.empty()),
    );

    expect(await picker.discardLostSelection(), isFalse);
  });
}
