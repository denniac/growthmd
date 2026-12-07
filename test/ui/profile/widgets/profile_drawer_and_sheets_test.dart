import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:growthmd/data/services/app_build_info.dart';
import 'package:growthmd/ui/shell/custom_scaffold.dart';
import 'package:growthmd/ui/shell/user_profile_badge.dart';
import 'package:growthmd/ui/profile/widgets/user_profile_drawer.dart';
import 'package:growthmd/data/repositories/profile_local_device_repository.dart';
import 'package:growthmd/data/services/profile_photo_picker.dart';
import 'package:growthmd/ui/profile/widgets/about_growthmd_sheet.dart';
import 'package:growthmd/ui/profile/widgets/edit_profile_sheet.dart';
import 'package:growthmd/ui/profile/widgets/privacy_policy_sheet.dart';
import 'package:growthmd/ui/profile/widgets/profile_photo_action_sheet.dart';
import 'package:growthmd/ui/profile/view_models/profile_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../support/fake_local_store.dart';

class _FakePhotoPicker implements ProfilePhotoPicker {
  _FakePhotoPicker({this.pickedFilePath});

  String? pickedFilePath;
  ProfilePhotoSource? lastSource;
  final List<String> deleted = [];

  @override
  Future<String?> pickAndPersistPhoto(ProfilePhotoSource source) async {
    lastSource = source;
    return pickedFilePath;
  }

  @override
  Future<void> deletePhoto(String path) async {
    deleted.add(path);
  }
}

Future<void> _pumpScaffold(
  WidgetTester tester,
  ProfileViewModel viewModel,
) async {
  await tester.pumpWidget(
    ChangeNotifierProvider<ProfileViewModel>.value(
      value: viewModel,
      child: const MaterialApp(home: CustomScaffold(body: SizedBox.shrink())),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.byType(UserProfileBadge));
  await tester.pumpAndSettle();
}

List<String> _mockClipboard(WidgetTester tester) {
  final copied = <String>[];
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final args = call.arguments as Map<dynamic, dynamic>;
          copied.add(args['text'] as String);
        }
        return null;
      });
  addTearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });
  return copied;
}

void main() {
  group('Profile drawer and customization sheets', () {
    testWidgets(
      'drawer shows only wired entries and no placeholder user data',
      (tester) async {
        final store = FakeLocalStore();
        final viewModel = ProfileViewModel(
          ProfileLocalDeviceRepository(store: store),
          _FakePhotoPicker(),
        );
        await viewModel.loadProfile();

        await _pumpScaffold(tester, viewModel);
        await _openDrawer(tester);

        expect(find.byType(UserProfileDrawer), findsOneWidget);
        expect(find.text('Profesional sin configurar'), findsOneWidget);
        expect(find.text('Toca para personalizar tu perfil'), findsOneWidget);
        expect(find.text('Editar perfil'), findsOneWidget);
        expect(find.text('Actualizar foto de perfil'), findsOneWidget);
        expect(find.text('Acerca de GrowthMD'), findsOneWidget);
        expect(find.text('Política de privacidad'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Política de privacidad')).dy,
          greaterThan(tester.getTopLeft(find.text('Acerca de GrowthMD')).dy),
        );
        final footerFinder = find.byKey(const Key('profile_drawer_footer'));
        expect(footerFinder, findsOneWidget);
        expect(
          find.text('GrowthMD · v${AppBuildInfo.appVersion}'),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(footerFinder).dy,
          greaterThan(
            tester.getBottomLeft(find.text('Política de privacidad')).dy,
          ),
        );

        expect(find.text('Nombre del usuario'), findsNothing);
        expect(find.text('usuario@email.com'), findsNothing);
        expect(find.text('Plan y suscripción'), findsNothing);
        expect(find.text('Cerrar sesión'), findsNothing);
        expect(find.text('Configuración'), findsNothing);

        expect(
          find.descendant(
            of: find.byType(UserProfileDrawer),
            matching: find.byType(Divider),
          ),
          findsNothing,
        );

        final cardMaterials = tester
            .widgetList<Material>(
              find.descendant(
                of: find.descendant(
                  of: find.byType(UserProfileDrawer),
                  matching: find.byType(ListView),
                ),
                matching: find.byType(Material),
              ),
            )
            .where((material) => material.shape is RoundedRectangleBorder)
            .toList();

        expect(cardMaterials, hasLength(5));
        for (final card in cardMaterials) {
          final shape = card.shape! as RoundedRectangleBorder;
          expect(shape.borderRadius, BorderRadius.circular(16));
          expect(shape.side.color, const Color(0xFFE1E7EC));
        }
      },
    );

    testWidgets('editing profile updates drawer and app bar badge initials', (
      tester,
    ) async {
      final store = FakeLocalStore();
      final viewModel = ProfileViewModel(
        ProfileLocalDeviceRepository(store: store),
        _FakePhotoPicker(),
      );
      await viewModel.loadProfile();

      await _pumpScaffold(tester, viewModel);
      await _openDrawer(tester);

      await tester.tap(find.text('Editar perfil'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileSheet), findsOneWidget);
      await tester.tap(find.text('Guardar perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Ingresa el nombre del profesional.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('profile_name_field')),
        'Camila Torres',
      );
      await tester.enterText(
        find.byKey(const Key('profile_subtitle_field')),
        'Pediatría · RM 12345',
      );
      await tester.tap(find.text('Guardar perfil'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileSheet), findsNothing);
      expect(viewModel.profile.fullName, 'Camila Torres');
      expect(viewModel.profile.subtitle, 'Pediatría · RM 12345');

      // Initials appear on the app bar badge immediately.
      expect(
        find.descendant(
          of: find.byType(UserProfileBadge),
          matching: find.text('CT'),
        ),
        findsOneWidget,
      );

      // Reopen drawer to verify updated name and subtitle.
      await _openDrawer(tester);
      expect(find.text('Camila Torres'), findsOneWidget);
      expect(find.text('Pediatría · RM 12345'), findsOneWidget);
    });

    testWidgets('photo action sheet updates and removes local photo', (
      tester,
    ) async {
      final store = FakeLocalStore();
      const simulatedPhotoPath = '/tmp/non_existent_growthmd_avatar.png';
      final picker = _FakePhotoPicker(pickedFilePath: simulatedPhotoPath);
      final viewModel = ProfileViewModel(
        ProfileLocalDeviceRepository(store: store),
        picker,
      );
      await viewModel.loadProfile();

      await _pumpScaffold(tester, viewModel);
      await _openDrawer(tester);

      await tester.tap(find.byKey(const Key('profile_drawer_avatar_button')));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePhotoActionSheet), findsOneWidget);
      expect(find.text('Eliminar foto'), findsNothing);

      await tester.tap(find.text('Elegir de la galería'));
      await tester.pumpAndSettle();

      expect(picker.lastSource, ProfilePhotoSource.gallery);
      expect(viewModel.profile.photoPath, simulatedPhotoPath);

      // Reopen action sheet: Eliminar foto is now offered.
      await _openDrawer(tester);
      await tester.tap(find.text('Actualizar foto de perfil'));
      await tester.pumpAndSettle();

      expect(find.text('Eliminar foto'), findsOneWidget);
      await tester.tap(find.text('Eliminar foto'));
      await tester.pumpAndSettle();

      expect(viewModel.profile.photoPath, isNull);
      expect(picker.deleted, [simulatedPhotoPath]);
    });

    testWidgets(
      'Acerca de GrowthMD opens clinical info, licenses, and capped sheet',
      (tester) async {
        final copied = _mockClipboard(tester);
        final viewModel = ProfileViewModel(
          ProfileLocalDeviceRepository(store: FakeLocalStore()),
          _FakePhotoPicker(),
        );
        await viewModel.loadProfile();

        await _pumpScaffold(tester, viewModel);
        await _openDrawer(tester);

        await tester.tap(find.text('Acerca de GrowthMD'));
        await tester.pumpAndSettle();

        expect(find.byType(AboutGrowthMdSheet), findsOneWidget);
        expect(
          find.text('Percentiles OMS de 0 a 5 años · v0.1.0'),
          findsOneWidget,
        );
        expect(find.text('Uso previsto'), findsOneWidget);
        expect(find.text('Aviso clínico'), findsOneWidget);
        expect(find.text('Referencias y atribución OMS'), findsOneWidget);
        expect(find.text('Desarrollador y licencias'), findsOneWidget);
        expect(find.textContaining('0–60 meses'), findsNothing);

        final viewportHeight =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        final sheetSize = tester.getSize(find.byType(AboutGrowthMdSheet));
        expect(sheetSize.height, lessThanOrEqualTo(viewportHeight * 0.80));

        final emailRow = find.byKey(const Key('about_copy_email'));
        await tester.ensureVisible(emailRow);
        await tester.tap(emailRow);
        await tester.pumpAndSettle();
        expect(copied, ['denilson.anachury@gmail.com']);
        expect(find.text('Copiado'), findsOneWidget);

        final licensesButton = find.byKey(
          const Key('about_open_licenses_button'),
        );
        await tester.ensureVisible(licensesButton);
        await tester.tap(licensesButton);
        await tester.pumpAndSettle();

        expect(find.byType(LicensePage), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(AboutGrowthMdSheet), findsOneWidget);
        await tester.tap(find.byKey(const Key('about_sheet_close_icon')));
        await tester.pumpAndSettle();

        expect(find.byType(AboutGrowthMdSheet), findsNothing);
      },
    );

    testWidgets(
      'Política de privacidad caps height, stays dismissible, and copies info',
      (tester) async {
        AppBuildInfo.setBuildDateForTesting(DateTime.utc(2026, 12, 7));
        addTearDown(AppBuildInfo.resetForTesting);

        final copied = _mockClipboard(tester);
        final viewModel = ProfileViewModel(
          ProfileLocalDeviceRepository(store: FakeLocalStore()),
          _FakePhotoPicker(),
        );
        await viewModel.loadProfile();

        await _pumpScaffold(tester, viewModel);
        await _openDrawer(tester);

        await tester.tap(find.text('Política de privacidad'));
        await tester.pumpAndSettle();

        expect(find.byType(PrivacyPolicySheet), findsOneWidget);
        expect(
          find.text('Actualizada el 7 de diciembre de 2026'),
          findsOneWidget,
        );

        final viewportHeight =
            tester.view.physicalSize.height / tester.view.devicePixelRatio;
        final sheetSize = tester.getSize(find.byType(PrivacyPolicySheet));
        final sheetTop = tester.getTopLeft(find.byType(PrivacyPolicySheet)).dy;
        expect(sheetSize.height, lessThanOrEqualTo(viewportHeight * 0.80));
        expect(sheetTop, greaterThan(40));

        final closeIcon = find.byKey(const Key('privacy_sheet_close_icon'));
        final closeButton = find.descendant(
          of: find.byType(PrivacyPolicySheet),
          matching: find.text('Cerrar'),
        );
        expect(closeIcon, findsOneWidget);
        expect(closeButton, findsOneWidget);

        expect(
          find.text('Almacenamiento local sin servidores'),
          findsOneWidget,
        );
        expect(find.text('Qué no recopila'), findsOneWidget);
        expect(find.text('Retención y eliminación'), findsOneWidget);
        expect(
          find.text('Responsabilidad profesional y aviso clínico'),
          findsOneWidget,
        );
        expect(find.textContaining('Denilson Anachury'), findsOneWidget);
        expect(
          find.textContaining('denilson.anachury@gmail.com'),
          findsOneWidget,
        );
        expect(
          find.textContaining('https://denniac.github.io/growthmd/privacy/'),
          findsOneWidget,
        );

        final emailRow = find.byKey(const Key('privacy_copy_email'));
        await tester.ensureVisible(emailRow);
        await tester.tap(emailRow);
        await tester.pumpAndSettle();
        expect(copied, ['denilson.anachury@gmail.com']);
        expect(find.text('Copiado'), findsOneWidget);

        final urlRow = find.byKey(const Key('privacy_copy_url'));
        await tester.ensureVisible(urlRow);
        await tester.tap(urlRow);
        await tester.pumpAndSettle();
        expect(copied, [
          'denilson.anachury@gmail.com',
          'https://denniac.github.io/growthmd/privacy/',
        ]);

        // Tapping the barrier above the capped sheet dismisses it.
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyPolicySheet), findsNothing);

        // Reopen and dismiss via pinned bottom Cerrar without scrolling.
        await _openDrawer(tester);
        await tester.tap(find.text('Política de privacidad'));
        await tester.pumpAndSettle();
        await tester.tap(closeButton);
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyPolicySheet), findsNothing);

        // Reopen and dismiss via pinned top close icon.
        await _openDrawer(tester);
        await tester.tap(find.text('Política de privacidad'));
        await tester.pumpAndSettle();
        await tester.tap(closeIcon);
        await tester.pumpAndSettle();
        expect(find.byType(PrivacyPolicySheet), findsNothing);
      },
    );

    testWidgets(
      'Política de privacidad falls back to app version when build date is null',
      (tester) async {
        AppBuildInfo.setBuildDateForTesting(null);
        addTearDown(AppBuildInfo.resetForTesting);

        final viewModel = ProfileViewModel(
          ProfileLocalDeviceRepository(store: FakeLocalStore()),
          _FakePhotoPicker(),
        );
        await viewModel.loadProfile();

        await _pumpScaffold(tester, viewModel);
        await _openDrawer(tester);

        await tester.tap(find.text('Política de privacidad'));
        await tester.pumpAndSettle();

        expect(find.text('Actualizada en la versión 0.1.0'), findsOneWidget);
      },
    );
  });
}
