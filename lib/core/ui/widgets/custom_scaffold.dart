import 'package:growthmd/core/ui/widgets/custom_app_bar.dart';
import 'package:growthmd/core/ui/widgets/user_profile_drawer.dart';
import 'package:material_ui/material_ui.dart';

class CustomScaffold extends StatelessWidget {
  const CustomScaffold({
    super.key,
    required this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.onProfilePressed,
    this.onSettingsPressed,
    this.onLogoutPressed,
  });

  // TODO: Get data from authenticated user session or state management solution
  final String userName = 'Nombre del usuario';
  final String email = 'usuario@email.com';
  final Widget body;

  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;

  final VoidCallback? onProfilePressed;
  final VoidCallback? onSettingsPressed;
  final VoidCallback? onLogoutPressed;

  @override
  Widget build(BuildContext context) {
    final scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        onBadgePressed: () {
          scaffoldKey.currentState?.openEndDrawer();
        },
      ),
      endDrawer: UserProfileDrawer(
        userName: userName,
        email: email,
        onProfilePressed: onProfilePressed,
        onSettingsPressed: onSettingsPressed,
        onLogoutPressed: onLogoutPressed,
      ),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
