import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/screens/case_detail_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/pressable.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Manage Reports — case status summary cards, search, filters, full-width
/// responsive table, and full CRUD.
class AdminManageCases extends StatefulWidget {
  const AdminManageCases({super.key});

  @override
  State<AdminManageCases> createState() => _AdminManageCasesState();
}

class _AdminManageCasesState extends State<AdminManageCases> {
  final FirestoreService _db = FirestoreService();
  final TextEditingController _search = TextEditingController();
  late final Stream<List<AnimalCase>> _casesStream = _db.casesStream();

  String? _filterType;
  String? _filterCategory;
  String? _filterStatus;
  DateTimeRange? _filterDate;

  static const TextStyle _headerStyle = TextStyle(
    fontWeight: FontWeight.w900,
    color: AppColors.ink,
    fontSize: 12,
  );

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<AnimalCase> applyFilters(List<AnimalCase> cases) {
    var out = cases;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      out = out
          .where(
            (c) =>
                c.username.toLowerCase().contains(q) ||
                c.animalType.toLowerCase().contains(q) ||
                c.category.toLowerCase().contains(q) ||
                c.description.toLowerCase().contains(q),
          )
          .toList();
    }
    if (_filterType != null) {
      out = out.where((c) => c.animalType == _filterType).toList();
    }
    if (_filterCategory != null) {
      out = out.where((c) => c.hasCategory(_filterCategory!)).toList();
    }
    if (_filterStatus != null) {
      out = out.where((c) => c.status == _filterStatus).toList();
    }
    if (_filterDate != null) {
      out = out
          .where((c) => isWithinDateRange(c.reportedAt.toDate(), _filterDate!))
          .toList();
    }
    return out;
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: today,
      initialDateRange: _filterDate ?? DateTimeRange(start: today, end: today),
    );
    if (picked != null) setState(() => _filterDate = picked);
  }

  Future<void> _updateStatus(AnimalCase c, String status) async {
    await _db.updateCase(c.id, {'status': status});
    await _db.syncUserReportCounts(c.userId);
  }

  Future<void> _delete(AnimalCase c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this case?'),
        content: Text(
          '${c.animalType} · ${c.category} reported by ${c.username}. This cannot be undone.',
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
    if (ok == true) await _db.deleteCase(c.id, userId: c.userId);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpace.md),
      child: StreamBuilder<List<AnimalCase>>(
        stream: _casesStream,
        builder: (context, snap) {
          final allCases = snap.data ?? const <AnimalCase>[];
          final newCount = allCases.where((c) => c.status == 'New').length;
          final progCount = allCases
              .where((c) => c.status == 'Rescue in Progress')
              .length;
          final rescuedCount = allCases
              .where((c) => c.status == 'Rescued')
              .length;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AnimalFace(animalType: 'Other', size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Animal Case Reports',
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
                      onPressed: () => showDialog(
                        context: context,
                        builder: (_) => const _AddCaseDialog(),
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text(
                        'Add Case',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4 Case Status KPI cards moved here from Dashboard.
              LayoutBuilder(
                builder: (context, box) {
                  final cols = box.maxWidth >= 720 ? 4 : 2;
                  final itemW = (box.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      SizedBox(
                        width: itemW,
                        child: _kpiCard(
                          'Total Reports',
                          allCases.length,
                          Icons.report_rounded,
                          AppColors.ink,
                          AppColors.primarySoft,
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _kpiCard(
                          'New Cases',
                          newCount,
                          Icons.notification_important_outlined,
                          AppColors.rescueDark,
                          AppColors.rescueSoft,
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _kpiCard(
                          'In Progress',
                          progCount,
                          Icons.pending_actions_rounded,
                          AppColors.ink,
                          AppColors.amberSoft,
                        ),
                      ),
                      SizedBox(
                        width: itemW,
                        child: _kpiCard(
                          'Rescued',
                          rescuedCount,
                          Icons.volunteer_activism_rounded,
                          AppColors.success,
                          AppColors.successSoft,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),

              // Search + filters
              StorybookCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText:
                            'Search user, animal, category, description…',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isNotEmpty
                            ? IconButton(
                                onPressed: () =>
                                    setState(() => _search.clear()),
                                icon: const Icon(Icons.close, size: 18),
                              )
                            : null,
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StorybookDropdown<String>(
                          label: 'Animal',
                          value: _filterType,
                          options: _animalOptions(),
                          leadingWhenEmpty: const Icon(
                            Icons.pets_rounded,
                            size: 15,
                            color: AppColors.inkSoft,
                          ),
                          onChanged: (v) => setState(() => _filterType = v),
                        ),
                        StorybookDropdown<String>(
                          label: 'Category',
                          value: _filterCategory,
                          options: _categoryOptions(),
                          leadingWhenEmpty: const Icon(
                            Icons.label_outline_rounded,
                            size: 15,
                            color: AppColors.inkSoft,
                          ),
                          onChanged: (v) =>
                              setState(() => _filterCategory = v),
                        ),
                        StorybookDropdown<String>(
                          label: 'Status',
                          value: _filterStatus,
                          options: _statusOptions(),
                          leadingWhenEmpty: const Icon(
                            Icons.flag_outlined,
                            size: 15,
                            color: AppColors.inkSoft,
                          ),
                          onChanged: (v) => setState(() => _filterStatus = v),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _pickDate,
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _filterDate != null
                                  ? AppColors.primary
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.ink,
                                width: _filterDate != null ? 1.6 : 1.3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _filterDate != null
                                      ? AppColors.ink
                                      : AppColors.line,
                                  offset: Offset(
                                    0,
                                    _filterDate != null ? 2 : 1.5,
                                  ),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.calendar_today_rounded,
                                  size: 15,
                                  color: _filterDate != null
                                      ? AppColors.ink
                                      : AppColors.inkSoft,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  formatDateRangeLabel(_filterDate),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: _filterDate != null
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: _filterDate != null
                                        ? AppColors.ink
                                        : AppColors.inkSoft,
                                  ),
                                ),
                                if (_filterDate != null) ...[
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () =>
                                        setState(() => _filterDate = null),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(() {
                            _filterType = null;
                            _filterCategory = null;
                            _filterStatus = null;
                            _filterDate = null;
                            _search.clear();
                          }),
                          child: const Text('Clear all'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Results table (full-width fixed columns, zero horizontal scroll)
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
                    final cases = applyFilters(allCases);
                    if (cases.isEmpty) {
                      return const StorybookCard(
                        padding: EdgeInsets.all(AppSpace.xl),
                        child: Center(
                          child: Text(
                            'No cases match the current filters.',
                            style: TextStyle(color: AppColors.inkSoft),
                          ),
                        ),
                      );
                    }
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
                                      SizedBox(
                                        width: 34,
                                        child: Text('ID', style: _headerStyle),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          'USER',
                                          style: _headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'ANIMAL',
                                          style: _headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'CATEGORY',
                                          style: _headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'DATE',
                                          style: _headerStyle,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          'STATUS',
                                          style: _headerStyle,
                                        ),
                                      ),
                                      SizedBox(
                                        width: 146,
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
                                const Divider(height: 1, color: AppColors.ink),
                                Expanded(
                                  child: ListView.separated(
                                    itemCount: cases.length,
                                    separatorBuilder: (_, _) => const Divider(
                                      height: 1,
                                      color: AppColors.line,
                                    ),
                                    itemBuilder: (context, i) =>
                                        _wideRow(context, i, cases[i]),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        // Phone card list.
                        return ListView.separated(
                          itemCount: cases.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, idx) =>
                              _phoneCard(context, cases[idx]),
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

  Widget _kpiCard(
    String label,
    int value,
    IconData icon,
    Color color,
    Color soft,
  ) {
    return StorybookCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          StorybookIconBadge(
            color: soft,
            size: 36,
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideRow(BuildContext context, int index, AnimalCase c) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                color: AppColors.inkSoft,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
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
            width: 146,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CaseDetailScreen(caseId: c.id, allowEdit: false),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    side: const BorderSide(color: AppColors.ink, width: 1.3),
                  ),
                  child: const Text('View', style: TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 6),
                _statusMenu(c),
                const SizedBox(width: 6),
                _deleteButton(c),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _phoneCard(BuildContext context, AnimalCase c) {
    return StorybookCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              StorybookIconBadge(
                size: 46,
                borderRadius: 14,
                child: AnimalFace(animalType: c.animalType, size: 30),
              ),
              const SizedBox(width: 10),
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
              AnimatedStatusPill(status: c.status),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 8),
          Row(
            children: [
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CaseDetailScreen(caseId: c.id, allowEdit: false),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: const BorderSide(color: AppColors.ink, width: 1.3),
                ),
                child: const Text(
                  'View Details',
                  style: TextStyle(fontSize: 12),
                ),
              ),
              const Spacer(),
              _statusMenu(c),
              const SizedBox(width: 8),
              _deleteButton(c),
            ],
          ),
        ],
      ),
    );
  }

  Widget _deleteButton(AnimalCase c) {
    return Tooltip(
      message: 'Delete',
      child: InkWell(
        onTap: () => _delete(c),
        borderRadius: BorderRadius.circular(AppRadius.pill),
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

  PopupMenuButton<String> _statusMenu(AnimalCase c) {
    return PopupMenuButton<String>(
      tooltip: 'Update status',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      onSelected: (s) => _updateStatus(c, s),
      itemBuilder: (_) => [
        for (final s in caseStatuses)
          PopupMenuItem(
            value: s,
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 196, maxWidth: 250),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: c.status == s ? AppColors.primary : AppColors.card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: c.status == s ? AppColors.ink : AppColors.line,
                    width: c.status == s ? 1.5 : 1.1,
                  ),
                  boxShadow: c.status == s
                      ? const [
                          BoxShadow(
                            color: AppColors.ink,
                            offset: Offset(0, 1.5),
                            blurRadius: 0,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    _statusDot(s),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: c.status == s
                              ? FontWeight.w800
                              : FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (c.status == s) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: AppColors.ink,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
      child: const StorybookIconBadge(
        color: AppColors.primarySoft,
        size: 32,
        child: Icon(Icons.edit_outlined, size: 16, color: AppColors.ink),
      ),
    );
  }
}

/// Admin-side case creation (Create in CRUD).
class _AddCaseDialog extends StatefulWidget {
  const _AddCaseDialog();

  @override
  State<_AddCaseDialog> createState() => _AddCaseDialogState();
}

class _AddCaseDialogState extends State<_AddCaseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  String? _type;
  final Set<String> _categories = {};

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add animal case'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _dialogDropdownField(
                  title: 'Animal type',
                  hint: 'Select animal type',
                  value: _type,
                  options: _animalOptions(),
                  onChanged: (v) => setState(() => _type = v),
                ),
                const SizedBox(height: AppSpace.md),
                FormField<Set<String>>(
                  initialValue: _categories,
                  validator: (_) =>
                      _categories.isEmpty ? 'Select at least one category' : null,
                  builder: (field) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Case categories',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 6),
                      StorybookCategoryChips(
                        selected: _categories,
                        onToggle: (cat, sel) {
                          setState(() {
                            if (sel) {
                              _categories.add(cat);
                            } else {
                              _categories.remove(cat);
                            }
                          });
                          field.didChange(Set<String>.from(_categories));
                        },
                      ),
                      if (field.hasError)
                        Padding(
                          padding: const EdgeInsets.only(left: 12, top: 6),
                          child: Text(
                            field.errorText!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.rescue,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        StorybookDialogActions(
          confirmLabel: 'Save',
          onCancel: () => Navigator.pop(context),
          onConfirm: () async {
            if (!_formKey.currentState!.validate()) return;
            await FirestoreService().addCase(
              animalType: _type!,
              category: AnimalCase.joinCategories(
                caseCategories.keys.where(_categories.contains),
              ),
              description: _description.text,
              location: const GeoPoint(2.3115, 102.3218),
              reportedAt: DateTime.now(),
            );
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }

  Widget _dialogDropdownField({
    required String title,
    required String hint,
    required String? value,
    required List<StorybookDropdownOption<String>> options,
    required ValueChanged<String?> onChanged,
  }) {
    return FormField<String>(
      initialValue: value,
      validator: (v) => v == null ? 'Required' : null,
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 6),
          StorybookDropdown<String>(
            label: hint,
            value: field.value,
            allowReset: false,
            highlightSelected: false,
            expand: true,
            hasError: field.hasError,
            options: options,
            onChanged: (v) {
              onChanged(v);
              field.didChange(v);
            },
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(left: 12, top: 6),
              child: Text(
                field.errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.rescue,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget _statusDot(String status) {
  return Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(
      color: AppColors.status(status),
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.ink, width: 1.3),
    ),
  );
}

List<StorybookDropdownOption<String>> _animalOptions() {
  return [
    for (final t in animalTypes.keys)
      StorybookDropdownOption(
        value: t,
        label: t,
        leading: AnimalFace(animalType: t, size: 20),
      ),
  ];
}

List<StorybookDropdownOption<String>> _categoryOptions() {
  return [
    for (final e in caseCategories.entries)
      StorybookDropdownOption(
        value: e.key,
        label: e.key,
        leading: Text(e.value.$1, style: const TextStyle(fontSize: 15)),
      ),
  ];
}

List<StorybookDropdownOption<String>> _statusOptions() {
  return [
    for (final s in caseStatuses)
      StorybookDropdownOption(value: s, label: s, leading: _statusDot(s)),
  ];
}

/// Returns true if [value] falls inclusively within [range]'s calendar dates.
bool isWithinDateRange(DateTime value, DateTimeRange range) {
  final startDay = DateTime(
    range.start.year,
    range.start.month,
    range.start.day,
  );
  final endExclusive = DateTime(
    range.end.year,
    range.end.month,
    range.end.day + 1,
  );
  return !value.isBefore(startDay) && value.isBefore(endExclusive);
}

/// Formats [range] as `'Any Date'`, a single `dd/MM/yy`, or `'dd/MM/yy – dd/MM/yy'`.
String formatDateRangeLabel(DateTimeRange? range) {
  if (range == null) return 'Any Date';
  final fmt = DateFormat('dd/MM/yy');
  final start = fmt.format(range.start);
  final end = fmt.format(range.end);
  return start == end ? start : '$start – $end';
}
