import 'package:growthmd/ui/shell/custom_app_bar.dart';
import 'package:growthmd/ui/profile/widgets/user_profile_drawer.dart';
import 'package:growthmd/data/services/profile_photo_picker.dart';
import 'package:growthmd/domain/models/professional_profile.dart';
import 'package:growthmd/ui/profile/widgets/about_growthmd_sheet.dart';
import 'package:growthmd/ui/profile/widgets/edit_profile_sheet.dart';
import 'package:growthmd/ui/profile/widgets/privacy_policy_sheet.dart';
import 'package:growthmd/ui/profile/widgets/profile_photo_action_sheet.dart';
import 'package:growthmd/ui/profile/view_models/profile_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CustomScaffold extends StatefulWidget {
  const CustomScaffold({
    super.key,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
  });

  final Widget body;

  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;

  @override
  State<CustomScaffold> createState() => _CustomScaffoldState();
}

class _CustomScaffoldState extends State<CustomScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  ProfileViewModel? _optionalProfileViewModel(BuildContext context) {
    try {
      return Provider.of<ProfileViewModel>(context, listen: true);
    } on ProviderNotFoundException {
      return null;
    }
  }

  ProfileViewModel? _readProfileViewModel(BuildContext context) {
    try {
      return context.read<ProfileViewModel>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _openEditProfile(
    BuildContext context,
    ProfessionalProfile profile,
  ) async {
    final viewModel = _readProfileViewModel(context);
    if (viewModel == null) return;

    viewModel.clearError();
    Navigator.of(context).pop();

    await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (_) => EditProfileSheet(
        initialName: profile.fullName,
        initialSubtitle: profile.subtitle,
      ),
    );
  }

  Future<void> _openPhotoActions(
    BuildContext context,
    ProfessionalProfile profile,
  ) async {
    final viewModel = _readProfileViewModel(context);
    if (viewModel == null) return;

    viewModel.clearError();
    Navigator.of(context).pop();

    final action = await showModalBottomSheet<ProfilePhotoAction>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (_) => ProfilePhotoActionSheet(
        hasPhoto: profile.photoPath?.isNotEmpty ?? false,
      ),
    );

    if (!context.mounted || action == null) return;

    final ok = switch (action) {
      ProfilePhotoAction.camera => await viewModel.updatePhoto(
        ProfilePhotoSource.camera,
      ),
      ProfilePhotoAction.gallery => await viewModel.updatePhoto(
        ProfilePhotoSource.gallery,
      ),
      ProfilePhotoAction.remove => await viewModel.removePhoto(),
    };

    if (!context.mounted || ok) return;

    if (viewModel.errorMessage case final message?) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _openAbout(BuildContext context) async {
    Navigator.of(context).pop();

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (_) => const AboutGrowthMdSheet(),
    );
  }

  Future<void> _openPrivacy(BuildContext context) async {
    Navigator.of(context).pop();

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      sheetAnimationStyle: AnimationStyle(
        duration: const Duration(milliseconds: 500),
        reverseDuration: const Duration(milliseconds: 250),
      ),
      builder: (_) => const PrivacyPolicySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile =
        _optionalProfileViewModel(context)?.profile ??
        ProfessionalProfile.empty;

    return Scaffold(
      key: _scaffoldKey,
      appBar: CustomAppBar(
        photoPath: profile.photoPath,
        initials: profile.initials,
        onBadgePressed: () {
          _scaffoldKey.currentState?.openEndDrawer();
        },
      ),
      endDrawer: UserProfileDrawer(
        profile: profile,
        onAvatarPressed: () => _openPhotoActions(context, profile),
        onEditProfilePressed: () => _openEditProfile(context, profile),
        onAboutPressed: () => _openAbout(context),
        onPrivacyPressed: () => _openPrivacy(context),
      ),
      body: widget.body,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}
