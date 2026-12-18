import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawrescue/location_service.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/rescue_map.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Report an animal case — auto-captures GPS, date and time; optional
/// photo as supporting evidence.
class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _scrollController = ScrollController();
  final LocationService _location = LocationService();
  final FirestoreService _db = FirestoreService();
  final StorageService _storage = StorageService();
  final MapController _mapController = MapController();

  String? _animalType;
  final Set<String> _categories = {};
  CurrentLocation? _gps;
  String? _address;
  bool _locating = false;
  bool _submitting = false;
  Uint8List? _photoBytes;
  String? _error;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  Future<void> _detectLocation({bool userInitiated = false}) async {
    if (mounted) setState(() => _locating = true);
    final res = await _location.detectCurrent();
    if (!mounted) return;
    setState(() {
      _gps = res.location;
      _locating = false;
    });
    try {
      _mapController.move(
        LatLng(res.location.latitude, res.location.longitude),
        15,
      );
    } catch (_) {}
    if (userInitiated) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              res.isRealFix
                  ? 'Location updated!'
                  : (res.message ?? 'Using default location.'),
            ),
            backgroundColor: res.isRealFix
                ? AppColors.success
                : AppColors.amber,
          ),
        );
    }
    final addr = await _location.addressFrom(
      res.location.latitude,
      res.location.longitude,
    );
    if (mounted && addr != null) setState(() => _address = addr);
  }

  @override
  void dispose() {
    _description.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selected image appears empty.')),
        );
        return;
      }
      setState(() {
        _photoBytes = bytes;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the image picker.')),
        );
      }
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _description.clear();
    setState(() {
      _animalType = null;
      _categories.clear();
      _photoBytes = null;
      _error = null;
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_animalType == null || _categories.isEmpty) {
      setState(
        () => _error = 'Choose the animal type and at least one category.',
      );
      return;
    }
    String? photoB64;
    if (_photoBytes != null) {
      photoB64 = _storage.compressBytesToBase64(_photoBytes!);
      if (photoB64 == null) {
        setState(
          () => _error =
              'Selected photo is too large or unsupported. Please try a smaller JPG/PNG photo.',
        );
        return;
      }
    }
    final gps = _gps ?? LocationService.mock;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final addr =
          _address ??
          await _location
              .addressFrom(gps.latitude, gps.longitude)
              .timeout(const Duration(seconds: 3), onTimeout: () => null);
      await _db.addCase(
        animalType: _animalType!,
        category: AnimalCase.joinCategories(
          caseCategories.keys.where(_categories.contains),
        ),
        description: _description.text,
        location: GeoPoint(gps.latitude, gps.longitude),
        reportedAt: DateTime.now(),
        photoBase64: photoB64,
        address: addr,
      );
      if (mounted) {
        _resetForm();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted. Thank you for helping!'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.maybePop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error =
              'Could not submit the report. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gps = _gps ?? LocationService.mock;
    final now = DateTime.now();
    final dateStr = DateFormat('dd/MM/yyyy').format(now);
    final timeStr = DateFormat('HH:mm').format(now);

    return Scaffold(
      appBar: AppBar(title: const Text('Report Animal')),
      body: Stack(
        children: [
          const PawWatermarkLayer(),
          Form(
            key: _formKey,
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.sm,
                AppSpace.md,
                AppSpace.xl,
              ),
              children: [
                // Section 1: 3-column visual animal grid.
                StorybookCard(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('1. Who needs help?'),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 1.05,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (final t in animalTypes.entries)
                            _animalChoiceTile(
                              type: t.key,
                              label: t.value.$2,
                              selected: _animalType == t.key,
                              onTap: () => setState(() => _animalType = t.key),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),

                // Section 2: Case category + description.
                StorybookCard(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('2. What happened?'),
                      const SizedBox(height: 2),
                      const Text(
                        'Select one or more that apply',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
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
                        decoration: const InputDecoration(
                          labelText: 'Situation details',
                          hintText:
                              'e.g. Stray dog with injured leg near the market entrance.',
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Describe the situation'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),

                // Section 3: Photo + GPS Location.
                StorybookCard(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('3. Photo & GPS Location'),
                      const SizedBox(height: 12),
                      if (_photoBytes != null)
                        Stack(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppColors.ink,
                                  width: 1.6,
                                ),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.memory(
                                _photoBytes!,
                                height: 170,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const SizedBox(
                                      height: 170,
                                      child: Center(
                                        child: Text('Photo selected (preview unavailable)'),
                                      ),
                                    ),
                              ),
                            ),
                            Positioned(
                              right: AppSpace.sm,
                              top: AppSpace.sm,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.ink,
                                    width: 1.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.rescue,
                                  child: IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    onPressed: () =>
                                        setState(() => _photoBytes = null),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        InkWell(
                          onTap: _pickPhoto,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 18,
                              horizontal: 14,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.paper,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.fieldBorder,
                                width: 1.6,
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                StorybookIconBadge(
                                  size: 36,
                                  child: Icon(
                                    Icons.photo_camera_outlined,
                                    size: 18,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    'Tap to add supporting photo',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpace.md),
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.ink, width: 1.6),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: RescueMap(
                          controller: _mapController,
                          center: LatLng(gps.latitude, gps.longitude),
                          height: 150,
                          zoom: 15,
                          interactive: false,
                          extraMarkers: [
                            RescueMap.youMarker(
                              LatLng(gps.latitude, gps.longitude),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_address != null || _locating) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.location_on_rounded,
                                size: 16,
                                color: AppColors.rescue,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _address ?? 'Resolving street address…',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _address != null
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontStyle: _address != null
                                      ? FontStyle.normal
                                      : FontStyle.italic,
                                  color: _address != null
                                      ? AppColors.ink
                                      : AppColors.inkSoft,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          GestureDetector(
                            onTap: _locating
                                ? null
                                : () => _detectLocation(userInitiated: true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                                border: Border.all(
                                  color: AppColors.ink,
                                  width: 1.3,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _locating
                                      ? const SizedBox(
                                          width: 13,
                                          height: 13,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.ink,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.my_location,
                                          size: 14,
                                          color: AppColors.ink,
                                        ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${gps.latitude.toStringAsFixed(4)}, ${gps.longitude.toStringAsFixed(4)} · Detect',
                                    style: const TextStyle(
                                      color: AppColors.ink,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _infoPill(Icons.event, dateStr),
                          _infoPill(Icons.schedule, timeStr),
                        ],
                      ),
                    ],
                  ),
                ),

                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.md),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.rescueSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.rescue.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.rescueDark,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpace.lg),
                PeekPillButton(
                  label: 'Submit Report',
                  busy: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _animalChoiceTile({
    required String type,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.fieldBorder,
            width: selected ? 1.8 : 1.4,
          ),
          boxShadow: selected
              ? const [BoxShadow(color: AppColors.ink, offset: Offset(0, 3))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimalFace(animalType: type, size: 38),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.paper,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.fieldBorder, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.ink),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w900,
      color: AppColors.ink,
    ),
  );
}
