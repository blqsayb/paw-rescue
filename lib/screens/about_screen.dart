import 'package:flutter/material.dart';
import 'package:pawrescue/theme.dart';
import 'package:url_launcher/url_launcher.dart';

/// About page — rubric 5: app details, developer info, copyright
/// statement and a clickable app website URL.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String appWebsite = 'https://github.com/blqsayb/paw-rescue'; // TODO: replace with your GitHub repo URL

  static const List<(String name, String matric, String role)> developers = [
    ('NUR BALQIS BINTI MD AYUB', '2025228256', 'Mobile App Developer'),
    ('NUR AZILA BALQIS BINTI MOHAMAD YASIN', '2025432714', 'Web Admin Developer'),
    ('NUR IZZAH FATIN BINTI FADZLAH', '2025429904', 'Backend & Data Lead'),
    ('IZZAT IZZANI BIN MOHD NASIR', '2025219938', 'ui/ux Designer'),
  ];

  Future<void> _openUrl() async {
    final uri = Uri.parse(appWebsite);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // fall back to copying
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.lg),
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.ink, width: 1.8),
                    ),
                    child: Image.asset(
                      'assets/auth/paw_logo.png',
                      width: 58,
                      height: 58,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                  const SizedBox(height: AppSpace.md),
                  const Text(
                    'Paw Rescue',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Version 1.0.0',
                    style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                  ),
                  const SizedBox(height: AppSpace.md),
                  const Text(
                    'A crowdsourced stray animal reporting and rescue '
                    'monitoring system. Report injured strays, abandoned '
                    'pets, trapped animals, lost pets, suspected cruelty or '
                    'wildlife in distress and help rescuers reach them '
                    'faster.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.inkSoft, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DEVELOPERS',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  for (final d in developers)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.ink, width: 1.2),
                        ),
                        child: Text(
                          d.$1.isNotEmpty ? d.$1.characters.first : '?',
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      title: Text(
                        d.$1,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        '${d.$2} · ${d.$3}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'WEBSITE',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  InkWell(
                    onTap: _openUrl,
                    borderRadius: BorderRadius.circular(AppRadius.field),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpace.md),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.field),
                        border: Border.all(color: AppColors.ink, width: 1.4),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.open_in_new,
                            color: AppColors.ink,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpace.sm),
                          Expanded(
                            child: Text(
                              appWebsite,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationColor: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'OPEN SOURCE & DATA',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.inkSoft,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: AppSpace.sm),
                  const Text(
                    'Map data © OpenStreetMap contributors (ODbL). '
                    'Backend services by Firebase.',
                    style: TextStyle(color: AppColors.inkSoft, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.xl),
          const Center(
            child: Text(
              '© 2026 Paw Rescue Team · ICT602 Group Project',
              style: TextStyle(color: AppColors.inkSoft, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
