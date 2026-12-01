import 'package:growthmd/core/ui/widgets/custom_app_bar.dart';
import 'package:growthmd/core/ui/widgets/user_profile_drawer.dart';
import 'package:material_ui/material_ui.dart';

class CustomScaffold extends StatefulWidget {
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
  State<CustomScaffold> createState() => _CustomScaffoldState();
}

class _CustomScaffoldState extends State<CustomScaffold> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: CustomAppBar(
        onBadgePressed: () {
          _scaffoldKey.currentState?.openEndDrawer();
        },
      ),
      endDrawer: UserProfileDrawer(
        userName: widget.userName,
        email: widget.email,
        onProfilePressed: widget.onProfilePressed,
        onSettingsPressed: widget.onSettingsPressed,
        onLogoutPressed: widget.onLogoutPressed,
      ),
      body: widget.body,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}
