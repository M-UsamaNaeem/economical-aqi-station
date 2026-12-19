import 'package:flutter/material.dart';

import '../../state/aqi_controller.dart';
import 'admin/admin_dashboard_screen.dart';
import 'admin/admin_login_screen.dart';
import 'user/user_dashboard_screen.dart';

class HomeShell extends StatefulWidget {
  final AqiController controller;

  const HomeShell({super.key, required this.controller});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final adminPage = widget.controller.isAdminLoggedIn
            ? AdminDashboardScreen(controller: widget.controller)
            : AdminLoginScreen(controller: widget.controller);

        return Scaffold(
          extendBody: _tabIndex == 0,
          body: _tabIndex == 0
              ? UserDashboardScreen(
                  controller: widget.controller,
                  onOpenAdminTab: () => setState(() => _tabIndex = 1),
                )
              : adminPage,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: _tabIndex == 0
                  ? Colors.black.withOpacity(0.28)
                  : const Color(0xFF0B1120),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.1)),
              ),
            ),
            child: NavigationBar(
              height: 64,
              backgroundColor: Colors.transparent,
              indicatorColor: Colors.white.withOpacity(0.18),
              selectedIndex: _tabIndex,
              onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.air_outlined, color: Colors.white70),
                  selectedIcon: Icon(Icons.air_rounded, color: Colors.white),
                  label: 'User AQI',
                ),
                NavigationDestination(
                  icon: Icon(Icons.admin_panel_settings_outlined,
                      color: Colors.white70),
                  selectedIcon: Icon(Icons.admin_panel_settings_rounded,
                      color: Colors.white),
                  label: 'Admin Panel',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
