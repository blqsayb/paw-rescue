import 'dart:convert' show base64Decode;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawrescue/location_service.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/rescue_map.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/pressable.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Case details — everything the brief's "Animal case details" screen asks
/// for, plus live status updates from the admin side.
class CaseDetailScreen extends StatefulWidget {
  final String caseId;
  final bool allowEdit;
  const CaseDetailScreen({
    super.key,
    required this.caseId,
    this.allowEdit = true,
  });

  @override
  State<CaseDetailScreen> createState() => _CaseDetailScreenState();
}

class _CaseDetailScreenState extends State<CaseDetailScreen> {
  final FirestoreService _db = FirestoreService();
  final LocationService _location = LocationService();

  String? _resolvedAddress;
  String? _lastLookupKey;
  bool _resolvingAddress = false;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final user = await AuthService().fetchUser(uid);
      if (mounted && user != null && user.isAdmin) {
        setState(() => _isAdmin = true);
      }
    } catch (_) {}
  }

  Future<void> _openEditDialog(AnimalCase c, String? effectiveAddress) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) =>
          _EditCaseDialog(animalCase: c, initialAddress: effectiveAddress),
    );
    if (saved == true && mounted) {
      setState(() {
        _resolvedAddress = null;
        _lastLookupKey = null;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Case details updated')));
    }
  }

  void _ensureAddress(AnimalCase c) {
    if (c.address != null && c.address!.trim().isNotEmpty) return;
    final lat = c.location.latitude;
    final lon = c.location.longitude;
    if (lat == 0 && lon == 0) return;
    final key = '${lat.toStringAsFixed(4)},${lon.toStringAsFixed(4)}';
    if (_lastLookupKey == key) return;
    _lastLookupKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      setState(() => _resolvingAddress = true);
      final addr = await _location.addressFrom(lat, lon);
      if (!mounted) return;
      setState(() {
        _resolvedAddress = addr;
        _resolvingAddress = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Case Details')),
      body: Stack(
        children: [
          const PawWatermarkLayer(),
          StreamBuilder<DocumentSnapshot>(
            stream: _db.caseDoc(widget.caseId),
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(
                  child: Text(
                    'Could not load this case.',
                    textAlign: TextAlign.center,
                  ),
                );
              }
              if (!snap.hasData || !snap.data!.exists) {
                return const Center(child: CircularProgressIndicator());
              }
              final c = AnimalCase.fromDoc(snap.data!);
              _ensureAddress(c);
              String? currentUid;
              try {
                currentUid = FirebaseAuth.instance.currentUser?.uid;
              } catch (_) {}
              final canEdit =
                  widget.allowEdit &&
                  !_isAdmin &&
                  currentUid != null &&
                  currentUid == c.userId;
              final effectiveAddress =
                  (c.address != null && c.address!.trim().isNotEmpty)
                  ? c.address!.trim()
                  : _resolvedAddress;
              final coords =
                  '${c.location.latitude.toStringAsFixed(4)}, ${c.location.longitude.toStringAsFixed(4)}';

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 840;
                      return SingleChildScrollView(
                        padding: EdgeInsets.all(
                          isWide ? AppSpace.lg : AppSpace.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Card 1: Unified Hero Card (Photo + Details)
                            StorybookCard(
                              child: isWide
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          flex: 5,
                                          child: _photoPanel(
                                            c,
                                            height: 340,
                                            isWide: true,
                                          ),
                                        ),
                                        Expanded(
                                          flex: 6,
                                          child: _detailsPanel(
                                            c,
                                            canEdit: canEdit,
                                            effectiveAddress: effectiveAddress,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _photoPanel(
                                          c,
                                          height: 240,
                                          isWide: false,
                                        ),
                                        _detailsPanel(
                                          c,
                                          canEdit: canEdit,
                                          effectiveAddress: effectiveAddress,
                                        ),
                                      ],
                                    ),
                            ),
                            const SizedBox(height: AppSpace.md),

                            // Card 2: Dedicated Location & Map Card
                            _locationCard(
                              c,
                              effectiveAddress: effectiveAddress,
                              coords: coords,
                              resolving: _resolvingAddress,
                              mapHeight: isWide ? 240 : 190,
                            ),
                            const SizedBox(height: AppSpace.lg),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openPhotoLightbox(ImageProvider photo) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                color: Colors.black,
                constraints: const BoxConstraints(
                  maxWidth: 960,
                  maxHeight: 720,
                ),
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: Image(image: photo, fit: BoxFit.contain),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: CircleAvatar(
                backgroundColor: AppColors.primary,
                radius: 20,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.ink),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoPanel(
    AnimalCase c, {
    required double height,
    required bool isWide,
  }) {
    ImageProvider? photo;
    if (c.photoBase64 != null && c.photoBase64!.isNotEmpty) {
      try {
        photo = MemoryImage(base64Decode(c.photoBase64!));
      } catch (_) {
        photo = null;
      }
    }

    final border = isWide
        ? const Border(right: BorderSide(color: AppColors.line, width: 1.2))
        : const Border(bottom: BorderSide(color: AppColors.line, width: 1.2));

    if (photo == null) {
      return Container(
        height: height,
        decoration: BoxDecoration(color: AppColors.paper, border: border),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimalFace(animalType: c.animalType, size: 64),
              const SizedBox(height: AppSpace.sm),
              const Text(
                'No photo attached',
                style: TextStyle(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final validPhoto = photo;
    return GestureDetector(
      onTap: () => _openPhotoLightbox(validPhoto),
      child: Container(
        height: height,
        decoration: BoxDecoration(color: AppColors.paper, border: border),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Image(
                  image: validPhoto,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimalFace(animalType: c.animalType, size: 56),
                        const SizedBox(height: AppSpace.sm),
                        const Text(
                          'Photo unavailable',
                          style: TextStyle(
                            color: AppColors.inkSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              bottom: 12,
              child: Tooltip(
                message: 'View full photo',
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.94),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColors.ink,
                        offset: Offset(0, 1.5),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.open_in_full_rounded,
                    size: 16,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailsPanel(
    AnimalCase c, {
    required bool canEdit,
    required String? effectiveAddress,
  }) {
    final cats = c.categories;
    return Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Animal badge + Title + Status + optional Edit pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              StorybookIconBadge(
                color: AppColors.primary,
                size: 48,
                borderRadius: 14,
                child: AnimalFace(animalType: c.animalType, size: 34),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  c.animalType,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
              ),
              AnimatedStatusPill(status: c.status),
              if (canEdit) ...[
                const SizedBox(width: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => _openEditDialog(c, effectiveAddress),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(color: AppColors.ink, width: 1.4),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.ink,
                          offset: Offset(0, 1.5),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: AppColors.ink,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Edit',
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
            ],
          ),
          const SizedBox(height: 14),

          // Categories (single or multi-choice)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final cat in cats)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    border: Border.all(
                      color: AppColors.fieldBorder,
                      width: 1.2,
                    ),
                  ),
                  child: Text(
                    caseCategories.containsKey(cat)
                        ? '${caseCategories[cat]!.$1} $cat'
                        : cat,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // Description soft note panel
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.paper,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line, width: 1.2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DESCRIPTION',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 0.7,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  c.description,
                  style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.5,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.line),
          const SizedBox(height: 14),

          // Clean 2-column metadata footer
          Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REPORTED BY',
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 16,
                        color: AppColors.inkSoft,
                      ),
                      const SizedBox(width: 5),
                      ReporterNameText(
                        userId: c.userId,
                        fallback: c.username.isEmpty ? '—' : c.username,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'REPORTED AT',
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: AppColors.inkSoft,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        DateFormat('dd/MM/yyyy · HH:mm')
                            .format(c.reportedAt.toDate()),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'USER AGENT',
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.devices_rounded,
                        size: 16,
                        color: AppColors.inkSoft,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        c.userAgent.isEmpty ? '—' : c.userAgent,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _locationCard(
    AnimalCase c, {
    required String? effectiveAddress,
    required String coords,
    required bool resolving,
    required double mapHeight,
  }) => StorybookCard(
    padding: const EdgeInsets.all(AppSpace.md),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(
                Icons.location_on_rounded,
                size: 18,
                color: AppColors.rescue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LOCATION',
                    style: TextStyle(
                      fontSize: 10.5,
                      letterSpacing: 0.7,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    effectiveAddress ??
                        (resolving ? 'Detecting address…' : coords),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      fontStyle: effectiveAddress == null && resolving
                          ? FontStyle.italic
                          : FontStyle.normal,
                      color: effectiveAddress == null && resolving
                          ? AppColors.inkSoft
                          : AppColors.ink,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.paper,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.line, width: 1.2),
              ),
              child: Text(
                coords,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line, width: 1.4),
          ),
          clipBehavior: Clip.antiAlias,
          child: RescueMap(
            center: LatLng(c.location.latitude, c.location.longitude),
            zoom: 15,
            interactive: false,
            height: mapHeight,
            cases: [c],
          ),
        ),
      ],
    ),
  );
}

class _EditCaseDialog extends StatefulWidget {
  final AnimalCase animalCase;
  final String? initialAddress;

  const _EditCaseDialog({required this.animalCase, this.initialAddress});

  @override
  State<_EditCaseDialog> createState() => _EditCaseDialogState();
}

class _EditCaseDialogState extends State<_EditCaseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _storage = StorageService();
  late final TextEditingController _description;
  late final TextEditingController _address;

  late String _type;
  late final Set<String> _categories;
  String? _photoBase64;
  bool _photoDirty = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _type = animalTypes.containsKey(widget.animalCase.animalType)
        ? widget.animalCase.animalType
        : animalTypes.keys.first;
    _categories = widget.animalCase.categories
        .where(caseCategories.containsKey)
        .toSet();
    if (_categories.isEmpty) {
      _categories.add(caseCategories.keys.first);
    }
    _description = TextEditingController(text: widget.animalCase.description);
    _address = TextEditingController(text: widget.initialAddress ?? '');
    _photoBase64 = widget.animalCase.photoBase64;
  }

  @override
  void dispose() {
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final b64 = _storage.compressBytesToBase64(bytes);
      if (!mounted) return;
      if (b64 != null) {
        setState(() {
          _photoBase64 = b64;
          _photoDirty = true;
          _error = null;
        });
      } else {
        setState(() {
          _error = 'Selected photo is too large or unsupported. Please try a smaller JPG/PNG photo.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load selected photo.');
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categories.isEmpty) {
      setState(() => _error = 'Choose at least one case category.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final cleanAddr = _address.text.trim();
      final fields = <String, dynamic>{
        'animalType': _type,
        'category': AnimalCase.joinCategories(
          caseCategories.keys.where(_categories.contains),
        ),
        'description': _description.text.trim(),
        'address': cleanAddr.isEmpty ? null : cleanAddr,
      };
      if (_photoDirty) {
        fields['photoBase64'] = _photoBase64;
      }
      await FirestoreService().updateCase(widget.animalCase.id, fields);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save changes. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ImageProvider? preview;
    if (_photoBase64 != null && _photoBase64!.isNotEmpty) {
      try {
        preview = MemoryImage(base64Decode(_photoBase64!));
      } catch (_) {}
    }

    return AlertDialog(
      title: const Text('Edit case details'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Animal type',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                StorybookDropdown<String>(
                  label: 'Select animal type',
                  value: _type,
                  allowReset: false,
                  highlightSelected: false,
                  expand: true,
                  options: [
                    for (final t in animalTypes.keys)
                      StorybookDropdownOption(
                        value: t,
                        label: t,
                        leading: AnimalFace(animalType: t, size: 20),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
                const SizedBox(height: AppSpace.md),
                const Text(
                  'Case categories (select one or more)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                StorybookCategoryChips(
                  selected: _categories,
                  onToggle: (cat, sel) => setState(() {
                    if (sel) {
                      _categories.add(cat);
                    } else {
                      _categories.remove(cat);
                    }
                  }),
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Description'),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: AppSpace.md),
                TextFormField(
                  controller: _address,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Location / Address (optional)',
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                const Text(
                  'Photo',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 6),
                if (preview != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image(
                      image: preview,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                if (preview != null) const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: _saving ? null : _pickPhoto,
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: Text(
                        preview == null ? 'Add photo' : 'Change photo',
                      ),
                    ),
                    if (preview != null)
                      TextButton.icon(
                        onPressed: _saving
                            ? null
                            : () => setState(() {
                                _photoBase64 = null;
                                _photoDirty = true;
                              }),
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: AppColors.rescueDark,
                        ),
                        label: const Text(
                          'Remove',
                          style: TextStyle(color: AppColors.rescueDark),
                        ),
                      ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpace.sm),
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
          confirmLabel: 'Save',
          busy: _saving,
          onCancel: () => Navigator.pop(context, false),
          onConfirm: _save,
        ),
      ],
    );
  }
}
