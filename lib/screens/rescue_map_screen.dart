import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawrescue/location_service.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/rescue_map.dart';
import 'package:pawrescue/screens/case_detail_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

/// Full-screen map of all animal cases, with quick animal chips and a
/// category/status filter sheet.
class RescueMapScreen extends StatefulWidget {
  const RescueMapScreen({super.key});

  @override
  State<RescueMapScreen> createState() => _RescueMapScreenState();
}

class _RescueMapScreenState extends State<RescueMapScreen> {
  final FirestoreService _db = FirestoreService();
  final LocationService _location = LocationService();
  final MapController _mapController = MapController();
  late final Stream<List<AnimalCase>> _casesStream = _db.casesStream();

  String? _filterType;
  String? _filterStatus;
  CurrentLocation? _me;

  @override
  void initState() {
    super.initState();
    _location.detectCurrent().then((res) {
      if (!mounted) return;
      setState(() => _me = res.location);
      try {
        _mapController.move(
          LatLng(res.location.latitude, res.location.longitude),
          13,
        );
      } catch (_) {}
    });
  }

  Future<void> _refreshLocation() async {
    final res = await _location.detectCurrent();
    if (!mounted) return;
    setState(() => _me = res.location);
    try {
      _mapController.move(
        LatLng(res.location.latitude, res.location.longitude),
        14,
      );
    } catch (_) {}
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

  @override
  Widget build(BuildContext context) {
    final me = _me ?? LocationService.mock;
    final hasFilter = _filterType != null || _filterStatus != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rescue Map'),
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.filter_list),
                if (hasFilter)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: AppColors.rescue,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.ink, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Filter',
            onPressed: _openFilterSheet,
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Detect current location',
            onPressed: _refreshLocation,
          ),
        ],
      ),
      body: StreamBuilder<List<AnimalCase>>(
        stream: _casesStream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text(
                'Could not load cases.\nCheck your connection.',
                textAlign: TextAlign.center,
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          var cases = snap.data!;
          if (_filterType != null) {
            final target = _filterType!.trim().toLowerCase();
            cases = cases
                .where((c) => c.animalType.trim().toLowerCase() == target)
                .toList();
          }
          if (_filterStatus != null) {
            final target = _filterStatus!.trim().toLowerCase();
            cases = cases
                .where((c) => c.status.trim().toLowerCase() == target)
                .toList();
          }
          return Column(
            children: [
              // Quick animal & status filter pills directly above the map.
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.md,
                    vertical: 6,
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('All'),
                        selected: !hasFilter,
                        onSelected: (_) => setState(() {
                          _filterType = null;
                          _filterStatus = null;
                        }),
                      ),
                    ),
                    if (_filterStatus != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InputChip(
                          label: Text(_filterStatus!),
                          selected: true,
                          onDeleted: () => setState(() => _filterStatus = null),
                          deleteIconColor: AppColors.ink,
                        ),
                      ),
                    for (final t in animalTypes.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimalFace(animalType: t.key, size: 20),
                              const SizedBox(width: 6),
                              Text(t.value.$2),
                            ],
                          ),
                          selected: _filterType == t.key,
                          onSelected: (sel) => setState(
                            () => _filterType = sel ? t.key : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.md,
                    4,
                    AppSpace.md,
                    AppSpace.sm,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.ink, width: 1.6),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RescueMap(
                      controller: _mapController,
                      center: LatLng(me.latitude, me.longitude),
                      zoom: 13,
                      cases: cases,
                      extraMarkers: [
                        RescueMap.youMarker(LatLng(me.latitude, me.longitude)),
                      ],
                      onCaseTap: (c) => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => CaseDetailScreen(caseId: c.id),
                        ),
                      ),
                      height: double.infinity,
                    ),
                  ),
                ),
              ),
              // Legend — distinguishes categories + status (rubric 3).
              Container(
                decoration: const BoxDecoration(
                  color: AppColors.card,
                  border: Border(
                    top: BorderSide(color: AppColors.ink, width: 1.4),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 12,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final e in animalTypes.entries)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpace.md),
                          child: Row(
                            children: [
                              AnimalFace(animalType: e.key, size: 22),
                              const SizedBox(width: 4),
                              Text(
                                e.value.$2,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      Container(width: 1, height: 18, color: AppColors.line),
                      for (final s in caseStatuses)
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpace.md),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: AppColors.status(s),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.ink,
                                    width: 1.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                s,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openFilterSheet() {
    var tempType = _filterType;
    var tempStatus = _filterStatus;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (context, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filter cases',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final t in animalTypes.keys)
                      FilterChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimalFace(animalType: t, size: 22),
                            const SizedBox(width: 6),
                            Text(t),
                          ],
                        ),
                        selected: tempType == t,
                        onSelected: (sel) =>
                            setSheet(() => tempType = sel ? t : null),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    for (final s in caseStatuses)
                      FilterChip(
                        label: Text(s),
                        selected: tempStatus == s,
                        onSelected: (sel) =>
                            setSheet(() => tempStatus = sel ? s : null),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                StorybookDialogActions(
                  cancelLabel: 'Clear All',
                  confirmLabel: 'Apply',
                  onCancel: () {
                    setState(() {
                      _filterType = null;
                      _filterStatus = null;
                    });
                    Navigator.pop(sheet);
                  },
                  onConfirm: () {
                    setState(() {
                      _filterType = tempType;
                      _filterStatus = tempStatus;
                    });
                    Navigator.pop(sheet);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
