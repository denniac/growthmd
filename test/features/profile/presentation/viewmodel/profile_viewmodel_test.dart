import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/features/profile/application/profile_photo_picker.dart';
import 'package:growthmd/features/profile/application/profile_repository.dart';
import 'package:growthmd/features/profile/domain/professional_profile.dart';
import 'package:growthmd/features/profile/presentation/viewmodel/profile_viewmodel.dart';

class _FakeProfileRepository implements ProfileRepository {
  ProfessionalProfile stored = ProfessionalProfile.empty;
  Object? readError;
  Object? writeError;

  @override
  Future<ProfessionalProfile> getProfile() async {
    if (readError != null) throw readError!;
    return stored;
  }

  @override
  Future<ProfessionalProfile> saveProfile(ProfessionalProfile profile) async {
    if (writeError != null) throw writeError!;
    stored = profile;
    return stored;
  }
}

class _FakeProfilePhotoPicker implements ProfilePhotoPicker {
  String? nextPickedPath = '/tmp/photo_1.jpg';
  Object? pickError;
  final List<String> deletedPaths = [];

  @override
  Future<String?> pickAndPersistPhoto(ProfilePhotoSource source) async {
    if (pickError != null) throw pickError!;
    return nextPickedPath;
  }

  @override
  Future<void> deletePhoto(String path) async {
    deletedPaths.add(path);
  }
}

void main() {
  group('ProfileViewModel', () {
    test('loads, updates details, and preserves existing photoPath', () async {
      final repo = _FakeProfileRepository()
        ..stored = const ProfessionalProfile(
          fullName: 'Dr. Inicial',
          photoPath: '/tmp/existing.jpg',
        );
      final picker = _FakeProfilePhotoPicker();
      final vm = ProfileViewModel(repo, picker);

      await vm.loadProfile();
      expect(vm.profile.fullName, 'Dr. Inicial');
      expect(vm.profile.photoPath, '/tmp/existing.jpg');

      final saved = await vm.updateDetails(
        fullName: 'Dra. Ana Gómez',
        subtitle: 'Pediatría',
      );
      expect(saved, isTrue);
      expect(vm.profile.fullName, 'Dra. Ana Gómez');
      expect(vm.profile.subtitle, 'Pediatría');
      expect(vm.profile.photoPath, '/tmp/existing.jpg');
      expect(vm.errorMessage, isNull);
    });

    test(
      'updates photo, deletes previous photo, and removes photo cleanly',
      () async {
        final repo = _FakeProfileRepository()
          ..stored = const ProfessionalProfile(
            fullName: 'Dra. Ana Gómez',
            photoPath: '/tmp/old.jpg',
          );
        final picker = _FakeProfilePhotoPicker()
          ..nextPickedPath = '/tmp/new.jpg';
        final vm = ProfileViewModel(repo, picker);
        await vm.loadProfile();

        final updated = await vm.updatePhoto(ProfilePhotoSource.gallery);
        expect(updated, isTrue);
        expect(vm.profile.photoPath, '/tmp/new.jpg');
        expect(picker.deletedPaths, ['/tmp/old.jpg']);

        final removed = await vm.removePhoto();
        expect(removed, isTrue);
        expect(vm.profile.photoPath, isNull);
        expect(picker.deletedPaths, ['/tmp/old.jpg', '/tmp/new.jpg']);
      },
    );

    test('cancelling photo pick returns false without error', () async {
      final repo = _FakeProfileRepository();
      final picker = _FakeProfilePhotoPicker()..nextPickedPath = null;
      final vm = ProfileViewModel(repo, picker);

      final updated = await vm.updatePhoto(ProfilePhotoSource.camera);

      expect(updated, isFalse);
      expect(vm.errorMessage, isNull);
      expect(picker.deletedPaths, isEmpty);
    });

    test(
      'surfaces ProfilePhotoException and repository failures via errorMessage',
      () async {
        final repo = _FakeProfileRepository();
        final picker = _FakeProfilePhotoPicker()
          ..pickError = const ProfilePhotoException('Cámara no disponible.');
        final vm = ProfileViewModel(repo, picker);

        expect(await vm.updatePhoto(ProfilePhotoSource.camera), isFalse);
        expect(vm.errorMessage, 'Cámara no disponible.');

        vm.clearError();
        expect(vm.errorMessage, isNull);

        repo.writeError = StateError('disk');
        expect(await vm.updateDetails(fullName: 'Ana', subtitle: ''), isFalse);
        expect(vm.errorMessage, 'No se pudo guardar el perfil.');
      },
    );
  });
}
