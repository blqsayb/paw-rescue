import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Short device/platform string stored with each report so the admin panel
/// can display "user-agent" information next to the report.
String userAgentString() {
  if (kIsWeb) {
    return 'Web · ${defaultTargetPlatform.name}';
  }
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.macOS => 'macOS',
    TargetPlatform.windows => 'Windows',
    TargetPlatform.linux => 'Linux',
    _ => defaultTargetPlatform.name,
  };
}
