import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/profile/adapter/device_profile_photo_picker.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  group('DeviceProfilePhotoPicker', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'growthmd_profile_photo_',
      );
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
      'copies picked image to timestamped file and deletes cleanly',
      () async {
        final sourceFile = File('${tempDir.path}/avatar.png');
        await sourceFile.writeAsBytes([10, 20, 30]);

        final picker = DeviceProfilePhotoPicker(
          directoryProvider: () async => tempDir,
          clock: () => DateTime.fromMillisecondsSinceEpoch(1700000000123),
          pickFile: (source) async {
            expect(source, ImageSource.gallery);
            return XFile(sourceFile.path);
          },
        );

        final path = await picker.pickAndPersistPhoto(
          ProfilePhotoSource.gallery,
        );

        expect(path, '${tempDir.path}/profile_photo_1700000000123.png');
        expect(await File(path!).readAsBytes(), [10, 20, 30]);

        await picker.deletePhoto(path);
        expect(await File(path).exists(), isFalse);
      },
    );

    test('returns null when the user cancels picking', () async {
      final picker = DeviceProfilePhotoPicker(
        directoryProvider: () async => tempDir,
        pickFile: (_) async => null,
      );

      final path = await picker.pickAndPersistPhoto(ProfilePhotoSource.camera);

      expect(path, isNull);
    });

    test('maps UnimplementedError to typed ProfilePhotoException', () async {
      final picker = DeviceProfilePhotoPicker(
        directoryProvider: () async => tempDir,
        pickFile: (_) async => throw UnimplementedError('no camera'),
      );

      await expectLater(
        () => picker.pickAndPersistPhoto(ProfilePhotoSource.camera),
        throwsA(
          isA<ProfilePhotoException>().having(
            (e) => e.message,
            'message',
            'La cámara no está disponible en este dispositivo.',
          ),
        ),
      );
    });
  });
}
