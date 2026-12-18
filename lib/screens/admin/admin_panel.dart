import 'package:flutter/material.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/screens/admin/admin_dashboard.dart';
import 'package:pawrescue/screens/admin/admin_manage_cases.dart';
import 'package:pawrescue/screens/admin/admin_shelters.dart';
import 'package:pawrescue/screens/admin/admin_users.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Admin panel — PAW RESCUE ADMIN PANEL, responsive in the warm storybook
/// pixel-art theme: wide screens get an outlined sidebar, phones get a
/// floating pill dock.
class AdminPanel extends StatefulWidget {
  final AppUser user;
  const AdminPanel({super.key, required this.user});

  @override
  State<AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> {
  int _index = 0;

  static const _destinations = [
    (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Dashboard'),
    (Icons.list_alt_outlined, Icons.list_alt_rounded, 'Reports'),
    (Icons.home_work_outlined, Icons.home_work_rounded, 'Shelters'),
    (Icons.group_outlined, Icons.group_rounded, 'Users'),
  ];

  Widget _page(int i) => switch (i) {
    0 => AdminDashboard(
      user: widget.user,
      onOpenReports: () => setState(() => _index = 1),
      onOpenShelters: () => setState(() => _index = 2),
    ),
    1 => const AdminManageCases(),
    2 => const AdminShelters(),
    _ => const AdminUsersTable(),
  };

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign back in any time.'),
        actions: [
          StorybookDialogActions(
            confirmLabel: 'Log out',
            onCancel: () => Navigator.pop(context, false),
            onConfirm: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (ok == true) {
      await AuthService().signOut();
    }
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool wide) {
    return AppBar(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.ink,
      centerTitle: false,
      titleSpacing: wide ? 20 : 16,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.5),
        child: Container(color: AppColors.ink, height: 1.5),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StorybookIconBadge(
            color: AppColors.primary,
            size: 36,
            child: Image.asset(
              'assets/auth/paw_logo.png',
              width: 24,
              height: 24,
              filterQuality: FilterQuality.medium,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Paw Rescue',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.ink, width: 1.3),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (wide) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.fieldBorder, width: 1.3),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 15,
                  color: AppColors.inkSoft,
                ),
                const SizedBox(width: 6),
                Text(
                  widget.user.name,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 38),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              foregroundColor: AppColors.rescueDark,
              side: const BorderSide(color: AppColors.rescueDark, width: 1.4),
            ),
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Log out', style: TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 16),
        ] else ...[
          IconButton(
            tooltip: 'Log out',
            onPressed: () => _confirmLogout(context),
            icon: const StorybookIconBadge(
              color: AppColors.rescueSoft,
              size: 34,
              child: Icon(
                Icons.logout,
                size: 17,
                color: AppColors.rescueDark,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      children: [
        const PawWatermarkLayer(),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOut,
          child: KeyedSubtree(key: ValueKey(_index), child: _page(_index)),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;

        if (wide) {
          return Scaffold(
            appBar: _buildAppBar(context, true),
            body: Row(
              children: [
                Container(
                  width: 224,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right: BorderSide(color: AppColors.ink, width: 1.6),
                    ),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          children: [
                            for (var i = 0; i < _destinations.length; i++)
                              _SidebarNavItem(
                                icon: i == _index
                                    ? _destinations[i].$2
                                    : _destinations[i].$1,
                                label: _destinations[i].$3,
                                selected: i == _index,
                                onTap: () => setState(() => _index = i),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: StorybookCard(
                          color: AppColors.paper,
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Image.asset(
                                'assets/auth/hero_pets.png',
                                width: 128,
                                height: 82,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.medium,
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Paw Rescue Admin',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: content),
              ],
            ),
          );
        }

        // Phone: cream storybook AppBar + floating pill bottom dock.
        return Scaffold(
          appBar: _buildAppBar(context, false),
          body: content,
          bottomNavigationBar: _AdminBottomDock(
            destinations: _destinations,
            selectedIndex: _index,
            onSelect: (i) => setState(() => _index = i),
          ),
        );
      },
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: selected
                  ? Border.all(color: AppColors.ink, width: 1.6)
                  : Border.all(color: Colors.transparent, width: 1.6),
              boxShadow: selected
                  ? const [BoxShadow(color: AppColors.ink, offset: Offset(0, 2))]
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? AppColors.ink : AppColors.inkSoft,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    color: selected ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AdminBottomDock extends StatelessWidget {
  final List<(IconData, IconData, String)> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  const _AdminBottomDock({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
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
          children: [
            for (var i = 0; i < destinations.length; i++)
              Expanded(
                flex: i == selectedIndex ? 14 : 10,
                child: GestureDetector(
                  onTap: () => onSelect(i),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? AppColors.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: i == selectedIndex
                          ? Border.all(color: AppColors.ink, width: 1.4)
                          : null,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          i == selectedIndex
                              ? destinations[i].$2
                              : destinations[i].$1,
                          size: 19,
                          color: i == selectedIndex
                              ? AppColors.ink
                              : AppColors.inkSoft,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            destinations[i].$3,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: i == selectedIndex
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: i == selectedIndex
                                  ? AppColors.ink
                                  : AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
