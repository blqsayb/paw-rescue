import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Users — admin view of all registered users with report stats (full-width
/// responsive flex table on wide screens, cards on phones).
class AdminUsersTable extends StatefulWidget {
  const AdminUsersTable({super.key});

  @override
  State<AdminUsersTable> createState() => _AdminUsersTableState();
}

class _AdminUsersTableState extends State<AdminUsersTable> {
  final FirestoreService _db = FirestoreService();
  late final Stream<List<AppUser>> _usersStream = _db.usersStream();
  late final Stream<List<AnimalCase>> _casesStream = _db.casesStream();

  String? get _currentUid {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  Future<void> _openAddUser() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const _AddUserDialog(),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User created')),
      );
    }
  }

  Future<void> _deleteUser(AppUser u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete user?'),
        content: Text(
          'Remove ${u.name} (@${u.username}) from Paw Rescue users? This cannot be undone.',
        ),
        actions: [
          StorybookDialogActions(
            confirmLabel: 'Delete',
            destructive: true,
            onCancel: () => Navigator.pop(context, false),
            onConfirm: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _db.deleteUser(u);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deleted ${u.name}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete user. Try again.')),
        );
      }
    }
  }

  static const TextStyle _headerStyle = TextStyle(
    fontWeight: FontWeight.w900,
    color: AppColors.ink,
    fontSize: 12,
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: StreamBuilder<List<AppUser>>(
        stream: _usersStream,
        builder: (context, snap) {
          final count = snap.data?.length ?? 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const StorybookIconBadge(
                    size: 36,
                    child: Icon(
                      Icons.group_outlined,
                      color: AppColors.ink,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Registered Users',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (snap.hasData)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(color: AppColors.ink, width: 1.4),
                      ),
                      child: Text(
                        '$count users',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _openAddUser,
                    icon: const Icon(
                      Icons.person_add_alt_1_rounded,
                      size: 18,
                    ),
                    label: const Text('Add user'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.md),
              Expanded(
                child: Builder(
                  builder: (context) {
                    if (snap.hasError) {
                      return const StorybookCard(
                        padding: EdgeInsets.all(AppSpace.xl),
                        child: Center(
                          child: Text('Could not reach the database.'),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final users = snap.data!;
                    if (users.isEmpty) {
                      return const StorybookCard(
                        padding: EdgeInsets.all(AppSpace.xl),
                        child: Center(
                          child: Text(
                            'No users registered yet.',
                            style: TextStyle(color: AppColors.inkSoft),
                          ),
                        ),
                      );
                    }
                    return StreamBuilder<List<AnimalCase>>(
                      stream: _casesStream,
                      builder: (context, casesSnap) {
                        final hasLiveCases = casesSnap.hasData;
                        final reportsByUser = <String, int>{};
                        final rescuedByUser = <String, int>{};
                        if (hasLiveCases) {
                          for (final c in casesSnap.data!) {
                            reportsByUser.update(
                              c.userId,
                              (v) => v + 1,
                              ifAbsent: () => 1,
                            );
                            if (c.status == 'Rescued') {
                              rescuedByUser.update(
                                c.userId,
                                (v) => v + 1,
                                ifAbsent: () => 1,
                              );
                            }
                          }
                        }
                        int reportsFor(AppUser u) => hasLiveCases
                            ? (reportsByUser[u.uid] ?? 0)
                            : u.totalReports;
                        int rescuedFor(AppUser u) => hasLiveCases
                            ? (rescuedByUser[u.uid] ?? 0)
                            : u.animalsRescued;

                        return LayoutBuilder(
                          builder: (context, box) {
                            if (box.maxWidth >= 720) {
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
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              'NAME',
                                              style: _headerStyle,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 2,
                                            child: Text(
                                              'USERNAME',
                                              style: _headerStyle,
                                            ),
                                          ),
                                          Expanded(
                                            flex: 3,
                                            child: Text(
                                              'EMAIL',
                                              style: _headerStyle,
                                            ),
                                          ),
                                          SizedBox(
                                            width: 68,
                                            child: Text(
                                              'REPORTS',
                                              textAlign: TextAlign.center,
                                              style: _headerStyle,
                                            ),
                                          ),
                                          SizedBox(
                                            width: 68,
                                            child: Text(
                                              'RESCUED',
                                              textAlign: TextAlign.center,
                                              style: _headerStyle,
                                            ),
                                          ),
                                          SizedBox(
                                            width: 78,
                                            child: Text(
                                              'JOINED',
                                              style: _headerStyle,
                                            ),
                                          ),
                                          SizedBox(
                                            width: 72,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                'ROLE',
                                                style: _headerStyle,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            width: 60,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                'ACTIONS',
                                                style: _headerStyle,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(
                                      height: 1,
                                      color: AppColors.ink,
                                    ),
                                    Expanded(
                                      child: ListView.separated(
                                        itemCount: users.length,
                                        separatorBuilder: (_, _) =>
                                            const Divider(
                                              height: 1,
                                              color: AppColors.line,
                                            ),
                                        itemBuilder: (context, idx) {
                                          final u = users[idx];
                                          return _wideRow(
                                            u,
                                            reportsFor(u),
                                            rescuedFor(u),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }

                            // Phone card list.
                            return ListView.separated(
                              itemCount: users.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, idx) {
                                final u = users[idx];
                                return _phoneCard(
                                  u,
                                  reportsFor(u),
                                  rescuedFor(u),
                                );
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _wideRow(AppUser u, int reportsCount, int rescuedCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  StorybookIconBadge(
                    color: u.isAdmin ? AppColors.primary : AppColors.primarySoft,
                    size: 28,
                    child: Text(
                      u.name.isNotEmpty
                          ? u.name.characters.first.toUpperCase()
                          : '?',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      u.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                '@${u.username}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                u.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
              ),
            ),
          ),
          SizedBox(
            width: 68,
            child: Text(
              '$reportsCount',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          SizedBox(
            width: 68,
            child: Text(
              '$rescuedCount',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          SizedBox(
            width: 78,
            child: Text(
              u.createdAt.seconds > 0
                  ? DateFormat('dd/MM/yy').format(u.createdAt.toDate())
                  : '—',
              style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft),
            ),
          ),
          SizedBox(
            width: 72,
            child: Align(
              alignment: Alignment.centerRight,
              child: _rolePill(u.isAdmin),
            ),
          ),
          SizedBox(
            width: 60,
            child: Align(
              alignment: Alignment.centerRight,
              child: _deleteAction(u),
            ),
          ),
        ],
      ),
    );
  }

  Widget _deleteAction(AppUser u) {
    if (u.uid == _currentUid) {
      return const Text(
        'You',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: AppColors.inkSoft,
        ),
      );
    }
    return Tooltip(
      message: 'Delete user',
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _deleteUser(u),
        child: const StorybookIconBadge(
          color: AppColors.rescueSoft,
          size: 32,
          child: Icon(
            Icons.delete_outline,
            size: 16,
            color: AppColors.rescueDark,
          ),
        ),
      ),
    );
  }

  Widget _phoneCard(AppUser u, int reportsCount, int rescuedCount) {
    return StorybookCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          StorybookIconBadge(
            color: u.isAdmin ? AppColors.primary : AppColors.primarySoft,
            size: 46,
            child: Text(
              u.name.isNotEmpty ? u.name.characters.first.toUpperCase() : '?',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        u.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.ink,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _rolePill(u.isAdmin),
                    const SizedBox(width: 6),
                    _deleteAction(u),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '@${u.username} · ${u.email}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    _miniStat('$reportsCount Reports', AppColors.primarySoft),
                    _miniStat('$rescuedCount Rescued', AppColors.successSoft),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rolePill(bool isAdmin) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: isAdmin ? AppColors.primary : AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: isAdmin ? AppColors.ink : AppColors.fieldBorder,
          width: 1.2,
        ),
      ),
      child: Text(
        isAdmin ? 'admin' : 'user',
        style: TextStyle(
          color: isAdmin ? AppColors.ink : AppColors.inkSoft,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _miniStat(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.ink, width: 1.1),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class _AddUserDialog extends StatefulWidget {
  const _AddUserDialog();

  @override
  State<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<_AddUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  String _role = 'user';
  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await FirestoreService().adminCreateUser(
        name: _name.text,
        username: _username.text,
        email: _email.text,
        password: _password.text,
        role: _role,
      );
      if (mounted) Navigator.pop(context, true);
    } on UsernameTakenException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message;
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = e.message ?? 'Could not create user account.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not create user. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add user'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter full name' : null,
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _username,
                  decoration: const InputDecoration(
                    labelText: 'Username',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: AuthService.validateUsername,
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) => v == null || !v.contains('@')
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.length < 6
                      ? 'Minimum 6 characters'
                      : null,
                ),
                const SizedBox(height: AppSpace.md),
                const Text(
                  'Role',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                StorybookDropdown<String>(
                  label: 'Select role',
                  value: _role,
                  allowReset: false,
                  highlightSelected: false,
                  expand: true,
                  options: const [
                    StorybookDropdownOption(
                      value: 'user',
                      label: 'User',
                      leading: Icon(
                        Icons.person_outline,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ),
                    StorybookDropdownOption(
                      value: 'admin',
                      label: 'Admin',
                      leading: Icon(
                        Icons.admin_panel_settings_outlined,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _role = v);
                  },
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.md),
                  Text(
                    _error!,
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
      ),
      actions: [
        StorybookDialogActions(
          confirmLabel: 'Create',
          busy: _saving,
          onCancel: () => Navigator.pop(context, false),
          onConfirm: _submit,
        ),
      ],
    );
  }
}
