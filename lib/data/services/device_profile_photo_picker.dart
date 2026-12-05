import 'dart:io';

import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

typedef PickProfileImageCallback = Future<XFile?> Function(ImageSource source);

/// Picks or captures a profile image with `image_picker` and persists a local
/// copy inside the application documents directory.
class DeviceProfilePhotoPicker implements ProfilePhotoPicker {
  DeviceProfilePhotoPicker({
    PickProfileImageCallback? pickFile,
    Future<Directory> Function()? directoryProvider,
    DateTime Function()? clock,
  }) : _pickFile = pickFile ?? _defaultPickFile,
       _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory,
       _clock = clock ?? DateTime.now;

  final PickProfileImageCallback _pickFile;
  final Future<Directory> Function() _directoryProvider;
  final DateTime Function() _clock;

  @override
  Future<String?> pickAndPersistPhoto(ProfilePhotoSource source) async {
    final imageSource = switch (source) {
      ProfilePhotoSource.camera => ImageSource.camera,
      ProfilePhotoSource.gallery => ImageSource.gallery,
    };

    try {
      final picked = await _pickFile(imageSource);
      if (picked == null) return null;

      final bytes = await picked.readAsBytes();
      final directory = await _directoryProvider();
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }

      final ext = _safeExtension(picked.name);
      final timestamp = _clock().millisecondsSinceEpoch;
      final file = File(
        '${directory.path}${Platform.pathSeparator}profile_photo_$timestamp$ext',
      );
      await file.writeAsBytes(bytes, flush: true);

      return file.path;
    } on UnimplementedError {
      throw ProfilePhotoException(_unavailableMessage(source));
    } on UnsupportedError {
      throw ProfilePhotoException(_unavailableMessage(source));
    } on ProfilePhotoException {
      rethrow;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to pick or persist profile photo: $error',
        error: error,
        stackTrace: stackTrace,
      );
      throw const ProfilePhotoException(
        'No se pudo actualizar la foto de perfil.',
      );
    }
  }

  @override
  Future<void> deletePhoto(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } on Object catch (error) {
      logger.w('Could not delete old profile photo at $path: $error');
    }
  }

  static Future<XFile?> _defaultPickFile(ImageSource source) {
    return ImagePicker().pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
  }

  static String _unavailableMessage(ProfilePhotoSource source) =>
      switch (source) {
        ProfilePhotoSource.camera =>
          'La cámara no está disponible en este dispositivo.',
        ProfilePhotoSource.gallery =>
          'La galería no está disponible en este dispositivo.',
      };

  static String _safeExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex <= 0 || dotIndex >= fileName.length - 1) return '.jpg';

    final ext = fileName.substring(dotIndex).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{2,5}$').hasMatch(ext) ? ext : '.jpg';
  }
}
