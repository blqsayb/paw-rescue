import 'package:flutter/material.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/screens/about_screen.dart';
import 'package:pawrescue/screens/case_detail_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/pressable.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';
import 'package:intl/intl.dart';

/// Profile — real name, username, report stats, my reports, logout.
class ProfileScreen extends StatefulWidget {
  final AppUser user;
  const ProfileScreen({super.key, required this.user});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final FirestoreService _db = FirestoreService();
  late final Stream<List<AnimalCase>> _myReportsStream = _db.myReportsStream();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          const PawWatermarkLayer(),
          StreamBuilder<List<AnimalCase>>(
            stream: _myReportsStream,
            builder: (context, snap) {
              final user = widget.user;
              final reports = snap.data;
              final totalReports = reports != null
                  ? reports.length
                  : user.totalReports;
              final animalsRescued = reports != null
                  ? reports.where((c) => c.status == 'Rescued').length
                  : user.animalsRescued;
              return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.md,
              AppSpace.md,
              AppSpace.md,
              AppSpace.xl,
            ),
            children: [
              StorybookCard(
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(
                        AppSpace.lg,
                        AppSpace.lg,
                        AppSpace.lg,
                        AppSpace.md,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        border: Border(
                          bottom: BorderSide(color: AppColors.ink, width: 1.5),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.ink,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name.characters.first.toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 30,
                                color: AppColors.ink,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpace.sm),
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              border: Border.all(
                                color: AppColors.ink,
                                width: 1.2,
                              ),
                            ),
                            child: Text(
                              '@${user.username}',
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          GestureDetector(
                            onTap: () => _editProfile(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.paper,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: AppColors.ink,
                                  width: 1.4,
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit,
                                    size: 14,
                                    color: AppColors.ink,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Edit profile',
                                    style: TextStyle(
                                      fontSize: 12.5,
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
                    Padding(
                      padding: const EdgeInsets.all(AppSpace.md),
                      child: Row(
                        children: [
                          Expanded(
                            child: _stat('Total Reports', totalReports),
                          ),
                          const SizedBox(width: AppSpace.md),
                          Expanded(
                            child: _stat('Animals Rescued', animalsRescued),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              StorybookCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: const StorybookIconBadge(
                        size: 38,
                        child: Icon(
                          Icons.pets,
                          color: AppColors.ink,
                          size: 18,
                        ),
                      ),
                      title: const Text(
                        'My Reports',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: AppColors.inkSoft,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MyReportsScreen(user: user),
                        ),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.line),
                    ListTile(
                      leading: const StorybookIconBadge(
                        size: 38,
                        child: Icon(
                          Icons.info_outline,
                          color: AppColors.ink,
                          size: 18,
                        ),
                      ),
                      title: const Text(
                        'About Paw Rescue',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right,
                        color: AppColors.inkSoft,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.md),
              Text(
                'Your latest report: ${reports != null && reports.isNotEmpty ? DateFormat('dd/MM/yyyy · HH:mm').format(reports.first.reportedAt.toDate()) : '—'}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkSoft, fontSize: 13),
              ),
              const SizedBox(height: AppSpace.lg),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.rescueDark,
                  side: const BorderSide(
                    color: AppColors.rescueDark,
                    width: 1.6,
                  ),
                ),
                onPressed: () async {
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
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('LOGOUT'),
              ),
              const SizedBox(height: AppSpace.md),
            ],
          );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final name = TextEditingController(text: widget.user.name);
    final username = TextEditingController(text: widget.user.username);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var saving = false;
        String? error;
        return StatefulBuilder(
          builder: (dialogContext, setDialog) => AlertDialog(
            title: const Text('Edit profile'),
            content: Form(
              key: formKey,
              child: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Full name',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Enter your name'
                          : null,
                    ),
                    const SizedBox(height: AppSpace.md),
                    TextFormField(
                      controller: username,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.alternate_email),
                      ),
                      validator: AuthService.validateUsername,
                    ),
                    if (error != null) ...[
                      const SizedBox(height: AppSpace.md),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: AppColors.rescueDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              StorybookDialogActions(
                confirmLabel: 'Save',
                busy: saving,
                onCancel: () => Navigator.pop(dialogContext),
                onConfirm: () async {
                  if (!formKey.currentState!.validate()) return;
                  setDialog(() {
                    saving = true;
                    error = null;
                  });
                  try {
                    await FirestoreService().updateProfile(
                      name: name.text,
                      username: username.text,
                    );
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext);
                    }
                  } on UsernameTakenException catch (e) {
                    setDialog(() {
                      saving = false;
                      error = e.message;
                    });
                  } catch (_) {
                    setDialog(() {
                      saving = false;
                      error = 'Could not update profile. Try again.';
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );

    name.dispose();
    username.dispose();
  }

  Widget _stat(String label, int value) => Container(
    padding: const EdgeInsets.all(AppSpace.md),
    decoration: BoxDecoration(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(AppRadius.field),
      border: Border.all(color: AppColors.ink, width: 1.4),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.inkSoft,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class MyReportsScreen extends StatelessWidget {
  final AppUser user;
  const MyReportsScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final db = FirestoreService();
    return Scaffold(
      appBar: AppBar(title: const Text('My Reports')),
      body: StreamBuilder<List<AnimalCase>>(
        stream: db.myReportsStream(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Could not load your reports.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final cases = snap.data!;
          if (cases.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AnimalFace(animalType: 'Other', size: 44),
                  const SizedBox(height: AppSpace.sm),
                  const Text(
                    'You have not reported any cases yet.',
                    style: TextStyle(color: AppColors.inkSoft),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppSpace.md),
            itemCount: cases.length,
            separatorBuilder: (context, error) =>
                const SizedBox(height: AppSpace.sm),
            itemBuilder: (context, i) {
              final c = cases[i];
              return PressableCard(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CaseDetailScreen(caseId: c.id),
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
                        size: 52,
                        borderRadius: 14,
                        child: AnimalFace(animalType: c.animalType, size: 36),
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
                                fontSize: 15,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              DateFormat('dd/MM/yyyy · HH:mm')
                                  .format(c.reportedAt.toDate()),
                              style: const TextStyle(
                                fontSize: 12.5,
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
              );
            },
          );
        },
      ),
    );
  }
}
