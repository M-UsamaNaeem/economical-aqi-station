import 'package:flutter/material.dart';

import '../../state/aqi_controller.dart';
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_login_screen.dart';
import 'user/user_dashboard_screen.dart';

class HomeShell extends StatelessWidget {
  final AqiController controller;

  const HomeShell({super.key, required this.controller});

  void _openAdminPortal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _AdminPortalRoute(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return UserDashboardScreen(
          controller: controller,
          onOpenAdmin: () => _openAdminPortal(context),
        );
      },
    );
  }
}

class _AdminPortalRoute extends StatelessWidget {
  final AqiController controller;

  const _AdminPortalRoute({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return controller.isAdminLoggedIn
            ? AdminDashboardScreen(controller: controller)
            : AdminLoginScreen(controller: controller);
      },
    );
  }
}
