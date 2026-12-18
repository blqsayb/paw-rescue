import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Shelters / rescue partners — admin add, edit, delete.
class AdminShelters extends StatefulWidget {
  const AdminShelters({super.key});

  @override
  State<AdminShelters> createState() => _AdminSheltersState();
}

class _AdminSheltersState extends State<AdminShelters> {
  final FirestoreService _db = FirestoreService();
  late final Stream<List<Shelter>> _sheltersStream = _db.sheltersStream();

  Future<void> _edit({Shelter? existing}) async {
    final saved = await showDialog<Shelter>(
      context: context,
      builder: (_) => _ShelterDialog(existing: existing),
    );
    if (saved == null) return;
    if (existing == null) {
      await _db.addShelter(saved);
    } else {
      await _db.updateShelter(
        Shelter(
          id: existing.id,
          name: saved.name,
          phone: saved.phone,
          address: saved.address,
          location: saved.location,
          createdAt: existing.createdAt,
        ),
      );
    }
  }

  Future<void> _delete(Shelter s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete shelter?'),
        content: Text('${s.name} will be removed.'),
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
    if (ok == true) await _db.deleteShelter(s.id);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const StorybookIconBadge(
                size: 36,
                child: Icon(
                  Icons.home_work_outlined,
                  color: AppColors.ink,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Shelters & Partners',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  boxShadow: const [
                    BoxShadow(color: AppColors.ink, offset: Offset(0, 2)),
                  ],
                ),
                child: FilledButton.icon(
                  onPressed: () => _edit(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Add Shelter',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Expanded(
            child: StreamBuilder<List<Shelter>>(
              stream: _sheltersStream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const StorybookCard(
                    padding: EdgeInsets.all(AppSpace.xl),
                    child: Center(child: Text('Could not reach the database.')),
                  );
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final shelters = snap.data!;
                if (shelters.isEmpty) {
                  return const StorybookCard(
                    padding: EdgeInsets.all(AppSpace.xl),
                    child: Center(
                      child: Text(
                        'No shelters registered yet.',
                        style: TextStyle(color: AppColors.inkSoft),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: shelters.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final s = shelters[i];
                    return StorybookCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          const StorybookIconBadge(
                            color: AppColors.primary,
                            size: 46,
                            borderRadius: 14,
                            child: Icon(
                              Icons.home_work_rounded,
                              color: AppColors.ink,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.paper,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: AppColors.fieldBorder,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Text(
                                        s.phone,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                        ),
                                      ),
                                    ),
                                    if (s.address.isNotEmpty)
                                      Text(
                                        s.address,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.inkSoft,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Edit',
                            onPressed: () => _edit(existing: s),
                            icon: const StorybookIconBadge(
                              color: AppColors.primarySoft,
                              size: 34,
                              child: Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            onPressed: () => _delete(s),
                            icon: const StorybookIconBadge(
                              color: AppColors.rescueSoft,
                              size: 34,
                              child: Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: AppColors.rescueDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelterDialog extends StatefulWidget {
  final Shelter? existing;
  const _ShelterDialog({this.existing});

  @override
  State<_ShelterDialog> createState() => _ShelterDialogState();
}

class _ShelterDialogState extends State<_ShelterDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _phone = TextEditingController(text: widget.existing?.phone ?? '');
  late final _address = TextEditingController(
    text: widget.existing?.address ?? '',
  );

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add shelter' : 'Edit shelter'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppSpace.md),
              TextFormField(
                controller: _phone,
                decoration: const InputDecoration(labelText: 'Phone'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: AppSpace.md),
              TextFormField(
                controller: _address,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        StorybookDialogActions(
          confirmLabel: 'Save',
          onCancel: () => Navigator.pop(context),
          onConfirm: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              Shelter(
                id: '',
                name: _name.text.trim(),
                phone: _phone.text.trim(),
                address: _address.text.trim(),
                createdAt: widget.existing?.createdAt ?? Timestamp.now(),
              ),
            );
          },
        ),
      ],
    );
  }
}
