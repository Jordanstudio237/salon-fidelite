import 'package:material_ui/material_ui.dart';

import 'models/salon_models.dart';
import 'screens/login_screen.dart';
import 'screens/salon_shell.dart';
import 'screens/super_admin_screen.dart';
import 'state/app_controller.dart';
import 'theme/dynamic_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SalonFideliteApp());
}

class SalonFideliteApp extends StatefulWidget {
  const SalonFideliteApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<SalonFideliteApp> createState() => _SalonFideliteAppState();
}

class _SalonFideliteAppState extends State<SalonFideliteApp> {
  late final AppController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = AppController();
      _ownsController = true;
      _controller.load();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final salon = _controller.activeSalon;
        final brandColor = Color(salon.brandColorValue);

        final Widget home = switch (_controller.role) {
          UserRole.none => LoginScreen(controller: _controller),
          UserRole.superAdmin => SuperAdminScreen(controller: _controller),
          UserRole.salonManager => SalonShell(controller: _controller),
        };

        return MaterialApp(
          title: salon.name,
          debugShowCheckedModeBanner: false,
          theme: DynamicTheme.fromBrandColor(brandColor),
          home: home,
        );
      },
    );
  }
}
