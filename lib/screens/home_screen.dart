import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:pawrescue/location_service.dart';
import 'package:pawrescue/models.dart';
import 'package:pawrescue/rescue_map.dart';
import 'package:pawrescue/screens/case_detail_screen.dart';
import 'package:pawrescue/screens/report_screen.dart';
import 'package:pawrescue/services.dart';
import 'package:pawrescue/theme.dart';
import 'package:pawrescue/ui/animal_face.dart';
import 'package:pawrescue/ui/pressable.dart';
import 'package:pawrescue/ui/storybook_widgets.dart';

class HomeScreen extends StatefulWidget {
  final AppUser user;
  final VoidCallback? onReportTap;
  const HomeScreen({super.key, required this.user, this.onReportTap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LocationService _location = LocationService();
  final FirestoreService _db = FirestoreService();
  final MapController _mapController = MapController();
  CurrentLocation? _current;
  String? _address;
  bool _locating = true;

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
      _current = res.location;
      _locating = false;
    });
    try {
      _mapController.move(
        LatLng(res.location.latitude, res.location.longitude),
        15,
      );
    } catch (_) {
      // MapController may not be attached on first frame.
    }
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

  void _openReport() {
    if (widget.onReportTap != null) {
      widget.onReportTap!();
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _current ?? LocationService.mock;
    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          const PawWatermarkLayer(),
          RefreshIndicator(
            onRefresh: () => _detectLocation(userInitiated: true),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.md,
                AppSpace.md,
                AppSpace.md,
                96,
              ),
              children: [
                // Cozy storybook header with mascot & user greeting.
                Row(
                  children: [
                    StorybookIconBadge(
                      color: AppColors.primary,
                      size: 40,
                      child: Image.asset(
                        'assets/auth/paw_logo.png',
                        width: 28,
                        height: 28,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hi, ${widget.user.name}!',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                              height: 1.1,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Let's help strays nearby",
                            style: TextStyle(
                              color: AppColors.inkSoft,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StorybookIconBadge(
                      color: AppColors.primary,
                      size: 44,
                      child: Text(
                        widget.user.name.isNotEmpty
                            ? widget.user.name.characters.first.toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),

                // Sunny-yellow hero rescue banner with our pixel-art rescue trio.
                StorybookCard(
                  color: AppColors.primary,
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Spot a stray\nin need?',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Pin its location & alert rescuers fast.',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _openReport,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.ink,
                                    width: 1.6,
                                  ),
                                ),
                                child: const Text(
                                  'Report Now →',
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
                      ),
                      const SizedBox(width: 8),
                      Image.asset(
                        'assets/auth/hero_pets.png',
                        width: 126,
                        height: 96,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),

                // Current location card + framed map preview (rubric 3).
                StorybookCard(
                  padding: const EdgeInsets.all(AppSpace.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Tooltip(
                            message: 'Detect current location',
                            child: InkWell(
                              onTap: _locating
                                  ? null
                                  : () => _detectLocation(userInitiated: true),
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                              child: StorybookIconBadge(
                                color: AppColors.primary,
                                size: 36,
                                child: _locating
                                    ? const SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.ink,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.my_location,
                                        color: AppColors.ink,
                                        size: 17,
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Your Location',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  _address ?? 'Tap icon to detect GPS',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.inkSoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (!_locating)
                            GestureDetector(
                              onTap: () => _detectLocation(userInitiated: true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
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
                                  '${cur.latitude.toStringAsFixed(4)}, ${cur.longitude.toStringAsFixed(4)}',
                                  style: const TextStyle(
                                    color: AppColors.inkSoft,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (_locating)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: LinearProgressIndicator(),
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
                          center: LatLng(cur.latitude, cur.longitude),
                          height: 195,
                          extraMarkers: [
                            RescueMap.youMarker(
                              LatLng(cur.latitude, cur.longitude),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.lg),

                // Nearby animal cases header + live quick stats + illustrated list.
                const Row(
                  children: [
                    AnimalFace(animalType: 'Other', size: 22),
                    SizedBox(width: AppSpace.sm),
                    Text(
                      'Animal Cases Nearby',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                StreamBuilder<List<AnimalCase>>(
                  stream: _db.casesStream(),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return _errorCard(
                        'Could not load cases. Check your connection.',
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    final cases = snap.data!;
                    final newCount =
                        cases.where((c) => c.status == 'New').length;
                    final progCount = cases
                        .where((c) => c.status == 'Rescue in Progress')
                        .length;
                    final rescuedCount =
                        cases.where((c) => c.status == 'Rescued').length;

                    return Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _quickStatPill(
                                'New',
                                newCount,
                                AppColors.rescueSoft,
                                AppColors.rescueDark,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _quickStatPill(
                                'In Progress',
                                progCount,
                                AppColors.amberSoft,
                                AppColors.ink,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _quickStatPill(
                                'Rescued',
                                rescuedCount,
                                AppColors.successSoft,
                                AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpace.md),
                        if (cases.isEmpty)
                          _emptyCard('No cases reported yet.')
                        else
                          ...cases.take(10).map((c) => _caseTile(context, c)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickStatPill(String label, int count, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.ink, width: 1.3),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
        ],
      ),
    );
  }

  Widget _caseTile(BuildContext context, AnimalCase c) {
    return PressableCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => CaseDetailScreen(caseId: c.id)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                  ReporterNameText(
                    userId: c.userId,
                    fallback: c.username,
                    prefix: 'By ',
                    suffix: ' · ${_shortDate(c.reportedAt.toDate())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
  }

  String _shortDate(DateTime d) =>
      '${d.day}/${d.month}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Widget _emptyCard(String msg) => StorybookCard(
    padding: const EdgeInsets.all(AppSpace.xl),
    child: Column(
      children: [
        const AnimalFace(animalType: 'Other', size: 48),
        const SizedBox(height: AppSpace.sm),
        Text(
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.inkSoft),
        ),
        const SizedBox(height: AppSpace.md),
        FilledButton.icon(
          onPressed: _openReport,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('REPORT A CASE'),
        ),
      ],
    ),
  );

  Widget _errorCard(String msg) => StorybookCard(
    padding: const EdgeInsets.all(AppSpace.xl),
    child: Column(
      children: [
        const Icon(Icons.cloud_off, color: AppColors.rescue, size: 36),
        const SizedBox(height: AppSpace.sm),
        Text(
          msg,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.inkSoft),
        ),
      ],
    ),
  );
}
