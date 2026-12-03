import 'package:flutter/foundation.dart';
import 'package:growthmd/core/logging/app_logger.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:growthmd/features/profile/application/profile_repository.dart';
import 'package:growthmd/features/profile/domain/professional_profile.dart';

/// Holds and persists the pediatric professional's local profile and avatar.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._repository, this._photoPicker);

  final ProfileRepository _repository;
  final ProfilePhotoPicker _photoPicker;

  ProfessionalProfile _profile = ProfessionalProfile.empty;
  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  ProfessionalProfile get profile => _profile;

  bool get isLoading => _isLoading;

  bool get isSaving => _isSaving;

  String? get errorMessage => _errorMessage;

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadProfile({bool force = false}) async {
    if (_isLoading || (_hasLoaded && !force)) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.getProfile();
      _hasLoaded = true;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to load professional profile: $error',
        error: error,
        stackTrace: stackTrace,
      );
      _errorMessage = 'No se pudo cargar el perfil profesional.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateDetails({
    required String fullName,
    required String subtitle,
  }) async {
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = _profile.copyWith(
        fullName: fullName.trim(),
        subtitle: subtitle.trim(),
      );
      _profile = await _repository.saveProfile(updated);
      _hasLoaded = true;
      return true;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to save professional profile details: $error',
        error: error,
        stackTrace: stackTrace,
      );
      _errorMessage = 'No se pudo guardar el perfil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updatePhoto(ProfilePhotoSource source) async {
    if (_isSaving) return false;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    String? newPath;
    try {
      newPath = await _photoPicker.pickAndPersistPhoto(source);
      if (newPath == null) return false;

      final previousPath = _profile.photoPath;
      final updated = _profile.copyWith(photoPath: newPath);
      _profile = await _repository.saveProfile(updated);
      _hasLoaded = true;

      if (previousPath != null && previousPath != newPath) {
        await _photoPicker.deletePhoto(previousPath);
      }

      return true;
    } on ProfilePhotoException catch (error) {
      _errorMessage = error.message;
      return false;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to update profile photo: $error',
        error: error,
        stackTrace: stackTrace,
      );
      if (newPath != null) {
        await _photoPicker.deletePhoto(newPath);
      }
      _errorMessage = 'No se pudo actualizar la foto de perfil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> removePhoto() async {
    if (_isSaving) return false;

    final previousPath = _profile.photoPath;
    if (previousPath == null) return true;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = _profile.copyWith(clearPhoto: true);
      _profile = await _repository.saveProfile(updated);
      _hasLoaded = true;
      await _photoPicker.deletePhoto(previousPath);
      return true;
    } on Object catch (error, stackTrace) {
      logger.e(
        'Failed to remove profile photo: $error',
        error: error,
        stackTrace: stackTrace,
      );
      _errorMessage = 'No se pudo eliminar la foto de perfil.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
