import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/screens/admin/admin_panel.dart';
import 'package:pawrescue/screens/home_screen.dart';
import 'package:pawrescue/screens/login_screen.dart';
import 'package:pawrescue/screens/profile_screen.dart';
import 'package:pawrescue/screens/report_screen.dart';
import 'package:pawrescue/screens/rescue_map_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';

/// Root gate: login when signed out. Signed-in admins get the Admin
/// Panel (fully responsive — works on phone, tablet and desktop);
/// everyone else gets the mobile app shell with bottom navigation
/// (Home · Map · Report · Profile).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<User?> _authStream = AuthService().authState;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService.isSigningUp,
      builder: (context, signingUp, _) {
        if (signingUp) return const LoginScreen();
        return StreamBuilder<User?>(
          stream: _authStream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: AppColors.primary,
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/auth/paw_logo.png',
                        width: 108,
                        height: 108,
                        filterQuality: FilterQuality.medium,
                      ),
                      const SizedBox(height: 24),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            final user = snap.data;
            if (user == null) return const LoginScreen();
            return StreamBuilder<AppUser?>(
              stream: AuthService().userProfile(),
              builder: (context, profileSnap) {
                final profile =
                    profileSnap.data ??
                    AuthService().localProfile() ??
                    AppUser(
                      uid: user.uid,
                      name: user.displayName ?? 'Rescuer',
                      username: (user.email ?? 'user').split('@').first,
                      email: user.email ?? '',
                      createdAt: Timestamp.now(),
                    );
                if (profile.isAdmin) {
                  return AdminPanel(user: profile);
                }
                return MainShell(user: profile);
              },
            );
          },
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  final AppUser user;
  const MainShell({super.key, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  DateTime? _lastBackPress;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        user: widget.user,
        onReportTap: () => setState(() => _index = 2),
      ),
      const RescueMapScreen(),
      const ReportScreen(),
      ProfileScreen(user: widget.user),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPress == null ||
            now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
          _lastBackPress = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit'),
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: IndexedStack(index: _index, children: pages),
        bottomNavigationBar: _StorybookBottomDock(
          selectedIndex: _index,
          onSelect: (i) => setState(() => _index = i),
        ),
        floatingActionButton: _index == 0
            ? TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                builder: (context, scale, child) => Transform.scale(
                  scale: scale,
                  alignment: Alignment.bottomRight,
                  child: child,
                ),
                child: FloatingActionButton.extended(
                  backgroundColor: AppColors.rescue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(
                    side: BorderSide(color: AppColors.ink, width: 1.8),
                  ),
                  onPressed: () => setState(() => _index = 2),
                  icon: const Icon(Icons.sos, size: 20),
                  label: const Text(
                    'REPORT',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

class _StorybookBottomDock extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _StorybookBottomDock({
    required this.selectedIndex,
    required this.onSelect,
  });

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Home'),
    (Icons.map_outlined, Icons.map_rounded, 'Map'),
    (Icons.add_circle_outline, Icons.add_circle_rounded, 'Report'),
    (Icons.person_outline, Icons.person_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        height: 66,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.ink, width: 1.8),
          boxShadow: const [
            BoxShadow(color: AppColors.ink, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                flex: i == selectedIndex ? 14 : 10,
                child: _DockTab(
                  icon: i == selectedIndex ? _items[i].$2 : _items[i].$1,
                  label: _items[i].$3,
                  selected: i == selectedIndex,
                  onTap: () => onSelect(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DockTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DockTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: selected
              ? Border.all(color: AppColors.ink, width: 1.4)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.ink : AppColors.inkSoft,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.ink : AppColors.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
