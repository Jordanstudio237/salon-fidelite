import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/salon_models.dart';
import 'screens/login_screen.dart';
import 'screens/salon_shell.dart';
import 'screens/super_admin_screen.dart';
import 'state/app_controller.dart';
import 'theme/dynamic_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('[Firebase] Init skipped (offline/local mode): $e');
  }
  try {
    // Keep offline persistence active so salons work even without internet.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  } catch (e) {
    debugPrint('[Firestore] Persistence setting skipped: $e');
  }
  runApp(const SalonFideliteApp());
}

class SalonFideliteApp extends StatefulWidget {
  const SalonFideliteApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<SalonFideliteApp> createState() => _SalonFideliteAppState();
}

class _SalonFideliteAppState extends State<SalonFideliteApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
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

        return MaterialApp(
          navigatorKey: _navigatorKey,
          title: salon.name,
          debugShowCheckedModeBanner: false,
          theme: DynamicTheme.fromBrandColor(brandColor),
          home: _RootRouter(controller: _controller),
        );
      },
    );
  }
}

/// Stable root router that switches spaces cleanly without causing
/// `_dependents.isEmpty` assertions when modal sheets close.
class _RootRouter extends StatelessWidget {
  const _RootRouter({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return switch (controller.role) {
      UserRole.none => LoginScreen(controller: controller),
      UserRole.superAdmin => SuperAdminScreen(controller: controller),
      UserRole.salonManager => SalonShell(controller: controller),
    };
  }
}
