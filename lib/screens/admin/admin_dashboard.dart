import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/screens/case_detail_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/pressable.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Dashboard — sunny storybook welcome banner, Total Users / Total Reports /
/// Open Cases / Animals Rescued KPI cards, and recent reports.
class AdminDashboard extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenShelters;

  const AdminDashboard({
    super.key,
    required this.user,
    this.onOpenReports,
    this.onOpenShelters,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirestoreService _db = FirestoreService();
  late final Stream<List<AnimalCase>> _casesStream = _db.casesStream();
  late final Stream<List<AppUser>> _usersStream = _db.usersStream();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpace.md),
      children: [
        // Hero sunny-yellow admin banner.
        StorybookCard(
          color: AppColors.primary,
          padding: const EdgeInsets.all(AppSpace.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, ${widget.user.name}!',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Monitor stray reports, dispatch rescues & track shelters.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _bannerButton(
                          'Manage Reports →',
                          widget.onOpenReports,
                        ),
                        _bannerButton('Shelters', widget.onOpenShelters),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset(
                'assets/auth/hero_pets.png',
                width: 124,
                height: 92,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        StreamBuilder<List<AppUser>>(
          stream: _usersStream,
          builder: (context, usersSnap) {
            final totalUsers = usersSnap.data?.length;
            return StreamBuilder<List<AnimalCase>>(
              stream: _casesStream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const StorybookCard(
                    padding: EdgeInsets.all(AppSpace.xl),
                    child: Text('Could not reach the database.'),
                  );
                }
                if (!snap.hasData) {
                  return const Center(
                    heightFactor: 6,
                    child: CircularProgressIndicator(),
                  );
                }
                final cases = snap.data!;
                final rescued = cases
                    .where((c) => c.status == 'Rescued')
                    .length;
                final open = cases.where((c) => c.status != 'Rescued').length;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = box.maxWidth >= 780 ? 4 : 2;
                        final itemW = (box.maxWidth - (cols - 1) * 12) / cols;
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            SizedBox(
                              width: itemW,
                              child: _stat(
                                'Total Users',
                                totalUsers?.toString() ?? '—',
                                Icons.group_rounded,
                                AppColors.ink,
                                AppColors.primarySoft,
                              ),
                            ),
                            SizedBox(
                              width: itemW,
                              child: _stat(
                                'Total Reports',
                                '${cases.length}',
                                Icons.report_rounded,
                                AppColors.ink,
                                AppColors.primarySoft,
                              ),
                            ),
                            SizedBox(
                              width: itemW,
                              child: _stat(
                                'Open Cases',
                                '$open',
                                Icons.pending_actions_rounded,
                                AppColors.ink,
                                AppColors.amberSoft,
                              ),
                            ),
                            SizedBox(
                              width: itemW,
                              child: _stat(
                                'Animals Rescued',
                                '$rescued',
                                Icons.volunteer_activism_rounded,
                                AppColors.success,
                                AppColors.successSoft,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Row(
                      children: [
                        const AnimalFace(animalType: 'Other', size: 22),
                        const SizedBox(width: AppSpace.sm),
                        const Expanded(
                          child: Text(
                            'Recent Reports',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        if (widget.onOpenReports != null)
                          GestureDetector(
                            onTap: widget.onOpenReports,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: AppColors.ink,
                                  width: 1.4,
                                ),
                              ),
                              child: const Text(
                                'See all →',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.md),
                    if (cases.isEmpty)
                      const StorybookCard(
                        padding: EdgeInsets.all(AppSpace.xl),
                        child: Center(
                          child: Text(
                            'No reports yet.',
                            style: TextStyle(color: AppColors.inkSoft),
                          ),
                        ),
                      )
                    else
                      _RecentCasesSection(cases: cases.take(8).toList()),
                  ],
                );
              },
            );
          },
        ),
        const SizedBox(height: AppSpace.lg),
      ],
    );
  }

  Widget _bannerButton(String label, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.ink, width: 1.5),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }

  Widget _stat(
    String label,
    String value,
    IconData icon,
    Color color,
    Color soft,
  ) => StorybookCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        StorybookIconBadge(
          color: soft,
          size: 40,
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 12),
        Text(
          value,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: color,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.inkSoft,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _RecentCasesSection extends StatelessWidget {
  final List<AnimalCase> cases;
  const _RecentCasesSection({required this.cases});

  static const TextStyle _headerStyle = TextStyle(
    fontWeight: FontWeight.w900,
    color: AppColors.ink,
    fontSize: 12,
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        if (box.maxWidth >= 680) {
          return StorybookCard(
            child: Column(
              children: [
                Container(
                  color: AppColors.primarySoft,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: const Row(
                    children: [
                      Expanded(flex: 3, child: Text('USER', style: _headerStyle)),
                      Expanded(
                        flex: 2,
                        child: Text('ANIMAL', style: _headerStyle),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('CATEGORY', style: _headerStyle),
                      ),
                      Expanded(flex: 2, child: Text('DATE', style: _headerStyle)),
                      Expanded(
                        flex: 3,
                        child: Text('STATUS', style: _headerStyle),
                      ),
                      SizedBox(width: 72),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.ink),
                for (var i = 0; i < cases.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.line),
                  _tableRow(context, cases[i]),
                ],
              ],
            ),
          );
        }

        // Compact phone cards.
        return Column(
          children: [
            for (final c in cases)
              PressableCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CaseDetailScreen(caseId: c.id, allowEdit: false),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      StorybookIconBadge(
                        size: 48,
                        borderRadius: 14,
                        child: AnimalFace(animalType: c.animalType, size: 32),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${c.animalType} · ${c.category}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            ReporterNameText(
                              userId: c.userId,
                              fallback: c.username,
                              prefix: 'By ',
                              suffix:
                                  ' · ${DateFormat('dd/MM/yy HH:mm').format(c.reportedAt.toDate())}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedStatusPill(status: c.status),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _tableRow(BuildContext context, AnimalCase c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ReporterNameText(
                userId: c.userId,
                fallback: c.username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              children: [
                AnimalFace(animalType: c.animalType, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    c.animalType,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13.5),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              c.category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              DateFormat('dd/MM/yy HH:mm').format(c.reportedAt.toDate()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
            ),
          ),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedStatusPill(status: c.status),
              ),
            ),
          ),
          SizedBox(
            width: 72,
            child: Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CaseDetailScreen(caseId: c.id, allowEdit: false),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: const BorderSide(color: AppColors.ink, width: 1.3),
                ),
                child: const Text('View', style: TextStyle(fontSize: 12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
